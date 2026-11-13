import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/quran_audio_models.dart';
import 'package:thakkirni/features/quran/domain/quran_tafsir_resource.dart';

void main() {
  group('Quran recitation metadata', () {
    test('parses chapter reciter metadata', () {
      final reciter = QuranReciter.fromJson({
        'id': 3,
        'name': 'Abu Bakr al-Shatri',
        'translated_name': {'name': 'أبو بكر الشاطري'},
        'style': {'name': 'Murattal'},
        'qirat': {'name': 'Hafs'},
      });
      expect(reciter.id, 3);
      expect(reciter.name, 'أبو بكر الشاطري');
      expect(reciter.qiraat, 'Hafs');
    });

    test('rejects non-HTTPS audio URL', () {
      expect(
        () => QuranChapterAudio.fromJson(
          {'audio_url': 'http://example.com/audio.mp3'},
          reciterId: 1,
          reciterName: 'Test',
          chapterNumber: 1,
        ),
        throwsFormatException,
      );
    });

    test('accepts HTTPS audio URL and records format', () {
      final audio = QuranChapterAudio.fromJson(
        {'audio_url': 'https://cdn.example.com/001.mp3', 'file_size': 1234, 'format': 'mp3'},
        reciterId: 1,
        reciterName: 'قارئ',
        chapterNumber: 1,
      );
      expect(audio.audioUrl.scheme, 'https');
      expect(audio.fileSizeBytes, 1234);
      expect(audio.format, 'mp3');
    });
  });

  test('parses tafsir resource metadata', () {
    final resource = QuranTafsirResource.fromJson({
      'id': 169,
      'name': 'Tafsir Ibn Kathir',
      'author_name': 'Ibn Kathir',
      'language_name': 'arabic',
      'translated_name': {'name': 'تفسير ابن كثير'},
    });
    expect(resource.id, 169);
    expect(resource.name, 'تفسير ابن كثير');
    expect(resource.authorName, 'Ibn Kathir');
  });
}
