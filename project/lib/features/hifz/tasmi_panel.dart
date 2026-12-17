// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Tasmi with the microphone: he recites, the app shows the ayah's words as
/// they are recognised, and marks a word it heard differently.
///
/// The recognition runs on the phone (sherpa-onnx + whisper-base fine-tuned on
/// Quranic Arabic). The audio stays in memory, nothing is uploaded, and no
/// recording is written. It compares words only; it does not judge tajweed.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../../core/database/app_database.dart';
import 'tasmi_align.dart';
import 'tasmi_engine.dart';
import 'tasmi_model.dart';

class TasmiPanel extends StatefulWidget {
  const TasmiPanel({
    super.key,
    required this.ayahs,
    required this.initialIndex,
    required this.surahName,
    this.debugModelReady,
    this.debugResult,
  });

  final List<QuranAyah> ayahs;
  final int initialIndex;
  final String surahName;

  /// Test-only overrides so the panel's states can be rendered without the
  /// model files or a microphone.
  final bool? debugModelReady;
  final TasmiResult? debugResult;

  @override
  State<TasmiPanel> createState() => _TasmiPanelState();
}

class _TasmiPanelState extends State<TasmiPanel> {
  final AudioRecorder _recorder = AudioRecorder();
  final BytesBuilder _pcm = BytesBuilder(copy: false);

  late int _index = widget.initialIndex;
  bool _checking = true;
  bool _modelReady = false;
  bool _downloading = false;
  double _downloadProgress = 0;
  bool _recording = false;
  bool _busy = false;
  String? _error;

  TasmiEngine? _engine;
  Timer? _tick;
  TasmiResult? _result;

  QuranAyah get _ayah => widget.ayahs[_index];
  List<String> get _words =>
      _ayah.textUthmani.trim().split(RegExp(r'\s+'));

  @override
  void initState() {
    super.initState();
    _checkModel();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _recorder.dispose();
    _engine?.dispose();
    super.dispose();
  }

  Future<void> _checkModel() async {
    final override = widget.debugModelReady;
    if (override != null) {
      setState(() {
        _checking = false;
        _modelReady = override;
        _result = widget.debugResult;
      });
      return;
    }
    final ready = await TasmiModel.instance.isReady();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _modelReady = ready;
    });
  }

  Future<void> _download() async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
      _error = null;
    });
    try {
      await TasmiModel.instance.download(
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _modelReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'تعذّر التنزيل. تحقّق من الاتصال ثم أعد المحاولة.';
      });
    }
  }

  Future<void> _start() async {
    if (_recording) return;
    setState(() {
      _error = null;
      _result = null;
    });
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        setState(() => _error = 'لم يُسمح باستخدام الميكروفون.');
      }
      return;
    }
    setState(() => _busy = true);
    try {
      _engine ??= await TasmiEngine.create(await TasmiModel.instance.paths());
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'تعذّر تشغيل المحرّك على هذا الجهاز.';
        });
      }
      return;
    }
    _pcm.clear();
    final stream = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      ),
    );
    stream.listen((data) => _pcm.add(data));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _recording = true;
    });
    _tick = Timer.periodic(const Duration(milliseconds: 2500), (_) => _partial());
  }

  Float32List _samples() {
    final bytes = _pcm.toBytes();
    final usable = bytes.length - (bytes.length % 2);
    final out = Float32List(usable ~/ 2);
    final view = ByteData.sublistView(bytes, 0, usable);
    for (var i = 0; i < out.length; i++) {
      out[i] = view.getInt16(i * 2, Endian.little) / 32768.0;
    }
    // Whisper handles at most 30 seconds of audio.
    const maxSamples = 16000 * 30;
    if (out.length <= maxSamples) return out;
    return Float32List.sublistView(out, out.length - maxSamples);
  }

  Future<void> _partial() async {
    final engine = _engine;
    if (engine == null || _busy) return;
    final samples = _samples();
    if (samples.length < 8000) return;
    setState(() => _busy = true);
    final text = await engine.decode(samples);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = alignTasmi(_words, _heardWords(text));
    });
  }

  Future<void> _stop() async {
    _tick?.cancel();
    setState(() => _recording = false);
    await _recorder.stop();
    final engine = _engine;
    if (engine == null) return;
    setState(() => _busy = true);
    final samples = _samples();
    final text = samples.isEmpty ? '' : await engine.decode(samples);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _result = alignTasmi(_words, _heardWords(text));
    });
  }

  List<String> _heardWords(String text) =>
      text.trim().isEmpty ? const [] : text.trim().split(RegExp(r'\s+'));

  void _move(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.ayahs.length) return;
    setState(() {
      _index = next;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('تسميع بالصوت', style: theme.textTheme.titleMedium),
              const Spacer(),
              IconButton(
                onPressed: _index > 0 ? () => _move(-1) : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              Text('${widget.surahName} · ${_ayah.ayahNumber}'),
              IconButton(
                onPressed:
                    _index < widget.ayahs.length - 1 ? () => _move(1) : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_checking)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!_modelReady) ...[
            Text(
              'التسميع يحتاج نموذج تعرّف على الكلام، $kTasmiModelSizeLabel. '
              'يُنزَّل مرة واحدة ويبقى على جهازك، وبقية التطبيق تعمل بدونه.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (_downloading) ...[
              LinearProgressIndicator(value: _downloadProgress),
              const SizedBox(height: 6),
              Text('${(_downloadProgress * 100).round()}٪',
                  style: theme.textTheme.bodySmall),
            ] else
              FilledButton.icon(
                onPressed: _download,
                icon: const Icon(Icons.download_rounded),
                label: Text('تنزيل النموذج ($kTasmiModelSizeLabel)'),
              ),
          ] else ...[
            _AyahWords(
              words: _words,
              result: _result,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _recording ? _stop : _start,
                    icon: Icon(_recording
                        ? Icons.stop_rounded
                        : Icons.mic_none_rounded),
                    label: Text(_recording ? 'أوقف' : 'ابدأ التسميع'),
                  ),
                ),
              ],
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 8),
            if (_result != null)
              // Announced while he recites, so the result is not colour-only.
              Semantics(
                liveRegion: true,
                child: Text(
                  'صحيح ${_result!.matched} · ناقص ${_result!.missed} · '
                  'راجعها ${_result!.wrong}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'الصوت لا يخرج من جهازك. التطبيق يقارن الكلمات التي سمعها '
              'بكلمات الآية، ولا يحكم على التجويد.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
        ],
      ),
    );
  }
}

class _AyahWords extends StatelessWidget {
  const _AyahWords({required this.words, required this.result});

  final List<String> words;
  final TasmiResult? result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statuses = result?.words ?? const <TasmiWord>[];
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < words.length; i++)
            TextSpan(
              text: '${words[i]} ',
              style: _styleFor(theme, i < statuses.length ? statuses[i] : null),
            ),
        ],
      ),
      textDirection: TextDirection.rtl,
      style: theme.textTheme.titleLarge?.copyWith(height: 2.0),
    );
  }

  TextStyle? _styleFor(ThemeData theme, TasmiWord? word) {
    if (word == null) {
      return theme.textTheme.titleLarge?.copyWith(
        height: 2.0,
        color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
      );
    }
    switch (word.status) {
      case TasmiStatus.matched:
        return theme.textTheme.titleLarge?.copyWith(
          height: 2.0,
          color: theme.colorScheme.primary,
        );
      case TasmiStatus.wrong:
        return theme.textTheme.titleLarge?.copyWith(
          height: 2.0,
          color: theme.colorScheme.error,
          fontWeight: FontWeight.w700,
        );
      case TasmiStatus.missed:
        return theme.textTheme.titleLarge?.copyWith(
          height: 2.0,
          color: theme.colorScheme.onSurfaceVariant,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
        );
    }
  }
}
