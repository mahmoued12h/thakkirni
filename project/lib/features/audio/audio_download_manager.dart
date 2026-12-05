// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'reciter_registry.dart';

/// Downloads per-surah recitations into the app's own folder, one folder per
/// reciter. Nothing runs unless the user starts a download, and every download
/// can be cancelled or deleted.
class AudioDownloadManager {
  AudioDownloadManager({Dio? dio}) : _dio = dio ?? Dio();
  final Dio _dio;

  Future<Directory> _reciterDir(Reciter r) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'recitations', r.id));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> ayahFile(Reciter r, int surah, int ayah) async =>
      File(p.join((await _reciterDir(r)).path, ayahFileName(surah, ayah)));

  /// True when every ayah file of the surah is present.
  Future<bool> isSurahDownloaded(Reciter r, int surah) async {
    for (var a = 1; a <= kAyahCounts[surah - 1]; a++) {
      final f = await ayahFile(r, surah, a);
      if (!await f.exists() || await f.length() == 0) return false;
    }
    return true;
  }

  Future<Set<int>> downloadedSurahs(Reciter r) async {
    final dir = await _reciterDir(r);
    final names = <String>{};
    await for (final e in dir.list()) {
      if (e is File) names.add(p.basename(e.path));
    }
    final out = <int>{};
    for (var s = 1; s <= 114; s++) {
      var ok = true;
      for (var a = 1; a <= kAyahCounts[s - 1]; a++) {
        if (!names.contains(ayahFileName(s, a))) {
          ok = false;
          break;
        }
      }
      if (ok) out.add(s);
    }
    return out;
  }

  /// Downloads a surah. [onProgress] gets (done, total) ayah files. Files are
  /// written to a temporary name and renamed, so a cancelled download never
  /// leaves a half file that looks complete.
  Future<void> downloadSurah(
    Reciter r,
    int surah, {
    void Function(int done, int total)? onProgress,
    CancelToken? cancel,
  }) async {
    final total = kAyahCounts[surah - 1];
    var done = 0;
    final pending = <int>[];
    for (var a = 1; a <= total; a++) {
      final f = await ayahFile(r, surah, a);
      if (await f.exists() && await f.length() > 0) {
        done++;
      } else {
        pending.add(a);
      }
    }
    onProgress?.call(done, total);
    Object? failure;
    Future<void> worker() async {
      while (pending.isNotEmpty && failure == null) {
        final a = pending.removeAt(0);
        final f = await ayahFile(r, surah, a);
        final tmp = File('${f.path}.part');
        try {
          await _dio.download(r.urlFor(surah, a), tmp.path, cancelToken: cancel);
          await tmp.rename(f.path);
          done++;
          onProgress?.call(done, total);
        } catch (e) {
          failure = e;
          if (await tmp.exists()) await tmp.delete();
        }
      }
    }

    await Future.wait([worker(), worker(), worker()]);
    if (failure != null) throw failure!;
  }

  Future<void> deleteSurah(Reciter r, int surah) async {
    for (var a = 1; a <= kAyahCounts[surah - 1]; a++) {
      final f = await ayahFile(r, surah, a);
      if (await f.exists()) await f.delete();
    }
  }

  /// Removes everything of one reciter, leaving the others untouched.
  Future<void> deleteReciter(Reciter r) async {
    final dir = await _reciterDir(r);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<int> reciterBytes(Reciter r) async {
    final dir = await _reciterDir(r);
    var sum = 0;
    await for (final e in dir.list()) {
      if (e is File) sum += await e.length();
    }
    return sum;
  }
}
