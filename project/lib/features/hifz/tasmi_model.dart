// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// The speech model the tasmi microphone needs, downloaded once on first use.
///
/// Nothing here is bundled in the APK: the three files total about 160 MB, so
/// the app stays small and the rest of it works without them. The model is
/// tarteel-ai/whisper-base-ar-quran (Apache-2.0), converted to the sherpa-onnx
/// int8 format and hosted on this project's own GitHub release.
library;

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

class TasmiModelFile {
  const TasmiModelFile(this.name, this.bytes);

  final String name;
  final int bytes;
}

/// Files of the release, with their exact sizes so a broken download is
/// caught before the recogniser tries to load it.
const List<TasmiModelFile> kTasmiModelFiles = [
  TasmiModelFile('whisper-base-ar-quran-encoder.int8.onnx', 29104806),
  TasmiModelFile('whisper-base-ar-quran-decoder.int8.onnx', 130659024),
  TasmiModelFile('whisper-base-ar-quran-tokens.txt', 816730),
];

/// Where the files live. The release is published, so this is stable.
const String kTasmiModelBaseUrl =
    'https://github.com/mahmoued12h/thakkirni/releases/download/'
    'models-whisper-ar-quran-v1/';

int get kTasmiModelBytes =>
    kTasmiModelFiles.fold(0, (sum, f) => sum + f.bytes);

String get kTasmiModelSizeLabel =>
    '${(kTasmiModelBytes / 1000000).toStringAsFixed(1)} م.ب';

class TasmiModelPaths {
  const TasmiModelPaths(this.encoder, this.decoder, this.tokens);

  final String encoder;
  final String decoder;
  final String tokens;
}

class TasmiModel {
  TasmiModel._();

  static final TasmiModel instance = TasmiModel._();

  Directory? _dir;

  Future<Directory> _modelDir() async {
    final cached = _dir;
    if (cached != null) return cached;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/whisper_ar_quran');
    if (!await dir.exists()) await dir.create(recursive: true);
    _dir = dir;
    return dir;
  }

  /// True when all three files are present at their exact sizes.
  Future<bool> isReady() async {
    final dir = await _modelDir();
    for (final f in kTasmiModelFiles) {
      final file = File('${dir.path}/${f.name}');
      if (!await file.exists()) return false;
      if (await file.length() != f.bytes) return false;
    }
    return true;
  }

  Future<TasmiModelPaths> paths() async {
    final dir = await _modelDir();
    return TasmiModelPaths(
      '${dir.path}/${kTasmiModelFiles[0].name}',
      '${dir.path}/${kTasmiModelFiles[1].name}',
      '${dir.path}/${kTasmiModelFiles[2].name}',
    );
  }

  /// Downloads whatever is missing or the wrong size. [onProgress] receives
  /// 0..1 over the whole set. Resumes nothing: a partial file is replaced.
  Future<void> download({
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final dir = await _modelDir();
    final dio = Dio();
    var done = 0;
    for (final f in kTasmiModelFiles) {
      final target = File('${dir.path}/${f.name}');
      if (await target.exists() && await target.length() == f.bytes) {
        done += f.bytes;
        onProgress?.call(done / kTasmiModelBytes);
        continue;
      }
      final part = File('${dir.path}/${f.name}.part');
      if (await part.exists()) await part.delete();
      await dio.download(
        '$kTasmiModelBaseUrl${f.name}',
        part.path,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          final shown = total > 0 ? received : 0;
          onProgress?.call((done + shown) / kTasmiModelBytes);
        },
      );
      final size = await part.length();
      if (size != f.bytes) {
        await part.delete();
        throw Exception('حجم الملف غير مطابق: ${f.name}');
      }
      await part.rename(target.path);
      done += f.bytes;
      onProgress?.call(done / kTasmiModelBytes);
    }
  }

  /// Frees the space again. The next tasmi run downloads the model afresh.
  Future<void> delete() async {
    final dir = await _modelDir();
    if (await dir.exists()) await dir.delete(recursive: true);
    _dir = null;
  }
}
