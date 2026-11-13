class QuranReciter {
  const QuranReciter({
    required this.id,
    required this.name,
    this.style,
    this.qiraat,
  });

  final int id;
  final String name;
  final String? style;
  final String? qiraat;

  factory QuranReciter.fromJson(Map<String, dynamic> json) {
    final styleJson = json['style'];
    final qiraatJson = json['qirat'];
    return QuranReciter(
      id: _requiredInt(json['id'], 'reciter.id'),
      name: (json['translated_name'] is Map
              ? (json['translated_name'] as Map)['name']
              : null)?.toString() ??
          json['name']?.toString() ??
          'قارئ غير معروف',
      style: styleJson is Map ? styleJson['name']?.toString() : null,
      qiraat: qiraatJson is Map ? qiraatJson['name']?.toString() : null,
    );
  }
}

class QuranChapterAudio {
  const QuranChapterAudio({
    required this.reciterId,
    required this.reciterName,
    required this.chapterNumber,
    required this.audioUrl,
    this.fileSizeBytes,
    this.format = 'mp3',
  });

  final int reciterId;
  final String reciterName;
  final int chapterNumber;
  final Uri audioUrl;
  final int? fileSizeBytes;
  final String format;

  factory QuranChapterAudio.fromJson(
    Map<String, dynamic> json, {
    required int reciterId,
    required String reciterName,
    required int chapterNumber,
  }) {
    final rawUrl = json['audio_url']?.toString() ?? '';
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('Invalid Quran recitation audio URL.');
    }
    return QuranChapterAudio(
      reciterId: reciterId,
      reciterName: reciterName,
      chapterNumber: chapterNumber,
      audioUrl: uri,
      fileSizeBytes: (json['file_size'] as num?)?.toInt(),
      format: (json['format']?.toString().toLowerCase() == 'm4a' ? 'm4a' : 'mp3'),
    );
  }
}

int _requiredInt(dynamic value, String field) {
  if (value is num) return value.toInt();
  final parsed = int.tryParse(value?.toString() ?? '');
  if (parsed == null) throw FormatException('Missing or invalid $field.');
  return parsed;
}
