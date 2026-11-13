import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:drift/drift.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../domain/quran_audio_models.dart';
import 'quran_content_gateway.dart';

/// Streams Quran Foundation chapter recitations online and imports user-owned
/// audio files into app-private storage for offline playback.
class QuranAudioService {
  QuranAudioService({
    required this.database,
    this.gateway,
    AudioPlayer? player,
  }) : _player = player ?? AudioPlayer();

  final AppDatabase database;
  final QuranContentGateway? gateway;
  bool get canFetchOnline => gateway != null;
  final AudioPlayer _player;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  Future<List<QuranReciter>> getReciters() async {
    final api = gateway;
    if (api == null) throw StateError('Quran online gateway is not configured.');
    final payload = await api.fetchChapterReciters(language: 'ar');
    final rows = payload['reciters'];
    if (rows is! List) throw const FormatException('Invalid reciter catalogue response.');
    return rows
        .whereType<Map>()
        .map((row) => QuranReciter.fromJson(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<QuranChapterAudio> getChapterAudio({
    required QuranReciter reciter,
    required int chapterNumber,
  }) async {
    if (chapterNumber < 1 || chapterNumber > 114) {
      throw RangeError.range(chapterNumber, 1, 114, 'chapterNumber');
    }
    final api = gateway;
    if (api == null) throw StateError('Quran online gateway is not configured.');
    final payload = await api.fetchChapterRecitation(
      reciterId: reciter.id,
      chapterNumber: chapterNumber,
    );
    final audio = payload['audio_file'];
    if (audio is! Map) throw const FormatException('No chapter audio was returned for this reciter.');
    return QuranChapterAudio.fromJson(
      Map<String, dynamic>.from(audio),
      reciterId: reciter.id,
      reciterName: reciter.name,
      chapterNumber: chapterNumber,
    );
  }

  Future<void> play(QuranChapterAudio audio) async {
    await _player.setUrl(audio.audioUrl.toString());
    await _player.play();
  }

  /// Import a user-owned audio file for permanent offline playback. This is
  /// intentionally separate from Quran Foundation API audio: QF API audio is
  /// streamed online here; its recordings are not copied into the app bundle.
  Future<String?> importLocalAudio(int chapterNumber) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: false,
      withData: false,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final sourcePath = picked.path;
    if (sourcePath == null) throw const FormatException('The selected audio file has no readable path.');
    final extension = p.extension(picked.name).toLowerCase();
    if (!{'.mp3', '.wav', '.m4a', '.aac', '.ogg'}.contains(extension)) {
      throw const FormatException('Supported formats: MP3, WAV, M4A, AAC, OGG.');
    }
    final source = File(sourcePath);
    final length = await source.length();
    if (length < 1024) throw const FormatException('The selected audio file is empty or invalid.');
    final prefix = await source.openRead(0, 16).fold<List<int>>(<int>[], (bytes, chunk) => bytes..addAll(chunk));
    final isId3 = prefix.length >= 3 && prefix[0] == 0x49 && prefix[1] == 0x44 && prefix[2] == 0x33;
    final isMpegFrame = prefix.length >= 2 && prefix[0] == 0xFF && (prefix[1] & 0xE0) == 0xE0;
    final isMp4 = prefix.length >= 8 && String.fromCharCodes(prefix.sublist(4, 8)) == 'ftyp';
    final isWav = prefix.length >= 12 && String.fromCharCodes(prefix.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(prefix.sublist(8, 12)) == 'WAVE';
    final isOgg = prefix.length >= 4 && String.fromCharCodes(prefix.sublist(0, 4)) == 'OggS';
    if (!(isId3 || isMpegFrame || isMp4 || isWav || isOgg)) {
      throw const FormatException('The selected file does not have a recognized audio signature.');
    }
    final directory = await getApplicationSupportDirectory();
    final audioDirectory = Directory(p.join(directory.path, 'quran_audio', 'user_imports'));
    if (!await audioDirectory.exists()) await audioDirectory.create(recursive: true);
    final uniqueName = 'surah_${chapterNumber}_${DateTime.now().microsecondsSinceEpoch}$extension';
    final saved = await source.copy(p.join(audioDirectory.path, uniqueName));
    final key = 'local:surah:$chapterNumber:${DateTime.now().microsecondsSinceEpoch}';
    await database.into(database.localQuranAudioFiles).insert(
      LocalQuranAudioFilesCompanion.insert(
        cacheKey: key,
        chapterNumber: chapterNumber,
        fileName: picked.name,
        localPath: saved.path,
        fileSizeBytes: length,
        importedAt: DateTime.now(),
      ),
    );
    return saved.path;
  }

  Future<List<LocalQuranAudioFile>> getOfflineLocalAudio(int chapterNumber) async {
    final rows = await (database.select(database.localQuranAudioFiles)
          ..where((row) => row.chapterNumber.equals(chapterNumber))
          ..orderBy([(row) => OrderingTerm.desc(row.importedAt)]))
        .get();
    final available = <LocalQuranAudioFile>[];
    for (final row in rows) {
      if (await File(row.localPath).exists()) {
        available.add(row);
      } else {
        await (database.delete(database.localQuranAudioFiles)
              ..where((item) => item.cacheKey.equals(row.cacheKey)))
            .go();
      }
    }
    return available;
  }

  Future<void> playLocalAudio(String path) async {
    if (!await File(path).exists()) throw const FormatException('Local audio file is missing.');
    await _player.setFilePath(path);
    await _player.play();
  }

  Future<void> deleteLocalAudio(LocalQuranAudioFile audio) async {
    final file = File(audio.localPath);
    if (await file.exists()) await file.delete();
    await (database.delete(database.localQuranAudioFiles)
          ..where((row) => row.cacheKey.equals(audio.cacheKey)))
        .go();
  }

  Future<void> pause() => _player.pause();
  Future<void> resume() => _player.play();
  Future<void> stop() => _player.stop();
  Future<void> dispose() => _player.dispose();

}
