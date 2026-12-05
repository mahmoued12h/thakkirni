// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
class QuranTafsirResource {
  const QuranTafsirResource({
    required this.id,
    required this.name,
    required this.authorName,
    required this.languageName,
  });

  final int id;
  final String name;
  final String? authorName;
  final String languageName;

  factory QuranTafsirResource.fromJson(Map<String, dynamic> json) {
    final translated = json['translated_name'];
    final id = (json['id'] as num?)?.toInt() ??
        int.tryParse(json['id']?.toString() ?? '');
    if (id == null || id <= 0) throw const FormatException('Invalid tafsir resource ID.');
    return QuranTafsirResource(
      id: id,
      name: (translated is Map ? translated['name'] : null)?.toString() ??
          json['name']?.toString() ?? 'تفسير غير مسمى',
      authorName: json['author_name']?.toString(),
      languageName: json['language_name']?.toString() ?? 'unknown',
    );
  }
}
