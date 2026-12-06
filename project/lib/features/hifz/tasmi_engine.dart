// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Runs the on-device recogniser in its own isolate.
///
/// The recogniser is whisper-base fine-tuned on Quranic Arabic, through
/// sherpa-onnx. It runs on the phone, on the audio we hold in memory; nothing
/// is uploaded and no recording is written to disk.
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import 'tasmi_model.dart';

class TasmiEngine {
  TasmiEngine._(this._send, this._replies, this._isolate);

  final SendPort _send;
  final ReceivePort _replies;
  final Isolate _isolate;
  int _nextId = 0;
  final Map<int, Completer<String>> _pending = {};

  static Future<TasmiEngine> create(TasmiModelPaths paths) async {
    final replies = ReceivePort();
    final ready = Completer<SendPort>();
    final isolate = await Isolate.spawn(_worker, replies.sendPort);
    final engine = TasmiEngine._(
      await () async {
        final first = await replies.first;
        final send = first as SendPort;
        ready.complete(send);
        return send;
      }(),
      replies,
      isolate,
    );
    engine._replies.listen((msg) {
      if (msg is! Map) return;
      final id = msg['id'];
      if (id is int) {
        final c = engine._pending.remove(id);
        if (c != null) c.complete((msg['text'] as String?) ?? '');
      }
    });
    final init = Completer<String>();
    final id = engine._nextId++;
    engine._pending[id] = init;
    engine._send.send({
      'cmd': 'init',
      'id': id,
      'encoder': paths.encoder,
      'decoder': paths.decoder,
      'tokens': paths.tokens,
    });
    await init.future;
    return engine;
  }

  /// Recognises [samples] (16 kHz mono, up to 30 s) and returns the text.
  Future<String> decode(Float32List samples) {
    final id = _nextId++;
    final c = Completer<String>();
    _pending[id] = c;
    _send.send({'cmd': 'decode', 'id': id, 'samples': samples});
    return c.future;
  }

  void dispose() {
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete('');
    }
    _pending.clear();
    _replies.close();
    _isolate.kill(priority: Isolate.immediate);
  }
}

void _worker(SendPort out) {
  final inbox = ReceivePort();
  out.send(inbox.sendPort);
  so.OfflineRecognizer? recognizer;
  inbox.listen((msg) {
    if (msg is! Map) return;
    final id = msg['id'];
    if (msg['cmd'] == 'init') {
      try {
        so.initBindings();
        final config = so.OfflineRecognizerConfig(
          model: so.OfflineModelConfig(
            whisper: so.OfflineWhisperModelConfig(
              encoder: msg['encoder'] as String,
              decoder: msg['decoder'] as String,
              language: 'ar',
              task: 'transcribe',
              tailPaddings: 1000,
            ),
            tokens: msg['tokens'] as String,
            modelType: 'whisper',
            numThreads: 2,
          ),
        );
        recognizer = so.OfflineRecognizer(config);
        out.send({'id': id, 'text': 'ready'});
      } catch (e) {
        out.send({'id': id, 'text': 'error: $e'});
      }
      return;
    }
    if (msg['cmd'] == 'decode') {
      final rec = recognizer;
      if (rec == null) {
        out.send({'id': id, 'text': ''});
        return;
      }
      try {
        final stream = rec.createStream();
        stream.acceptWaveform(
          samples: msg['samples'] as Float32List,
          sampleRate: 16000,
        );
        rec.decode(stream);
        final text = rec.getResult(stream).text;
        stream.free();
        out.send({'id': id, 'text': text});
      } catch (e) {
        out.send({'id': id, 'text': ''});
      }
    }
  });
}
