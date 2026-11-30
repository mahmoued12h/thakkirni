import 'dart:convert';
import 'dart:io';

/// Lightweight integrity check for the offline religious-library JSON bundles.
/// Run from the Flutter project directory:
///   dart run tool/validate_religious_library.dart
///
/// This checks structure and provenance fields only. It does NOT verify Arabic
/// wording, hadith grading, Quran text, or provide scholarly approval.
Future<void> main() async {
  const files = <String>[
    'assets/data/religious_library/quranic_duas_v1.json',
    'assets/data/religious_library/daily_adhkar_v1.json',
    'assets/data/religious_library/hadith_v1.json',
  ];

  var total = 0;
  for (final path in files) {
    final file = File(path);
    if (!await file.exists()) {
      stderr.writeln('MISSING: $path');
      exitCode = 1;
      continue;
    }

    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Root must be a JSON object');
      }
      final items = decoded['items'];
      if (items is! List || items.isEmpty) {
        throw const FormatException('items must be a non-empty array');
      }
      if (decoded['status'] != 'content_review_pending') {
        throw const FormatException(
          'Unreviewed seed content must remain content_review_pending',
        );
      }

      final ids = <String>{};
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        if (item is! Map<String, dynamic>) {
          throw FormatException('items[$index] must be an object');
        }
        final id = item['id'];
        final text = item['text'];
        if (id is! String || id.trim().isEmpty || !ids.add(id)) {
          throw FormatException('items[$index] has a missing or duplicate id');
        }
        if (text is! String || text.trim().isEmpty) {
          throw FormatException('items[$index] has no Arabic text');
        }

        final library = decoded['library'];
        if (library == 'quranic_duas') {
          final source = item['source'];
          if (source is! Map<String, dynamic> ||
              source['type'] != 'quran' ||
              source['surah'] is! int ||
              source['ayah'] is! int) {
            throw FormatException('items[$index] has an invalid Quran reference');
          }
        } else if (library == 'daily_adhkar') {
          final source = item['source'];
          if (item['count'] is! int ||
              (item['count'] as int) < 1 ||
              source is! Map<String, dynamic> ||
              source['collection'] is! String ||
              source['number'] is! String ||
              source['url'] is! String) {
            throw FormatException('items[$index] has incomplete adhkar metadata');
          }
        } else if (library == 'hadith_collection') {
          if (item['narrator'] is! String ||
              item['collection'] is! String ||
              item['number'] is! String ||
              item['grade'] is! String ||
              item['source_url'] is! String) {
            throw FormatException('items[$index] has incomplete hadith metadata');
          }
        } else {
          throw FormatException('Unknown library type: $library');
        }
      }

      total += items.length;
      stdout.writeln('OK: $path (${items.length} records; editorial review pending)');
    } on FormatException catch (error) {
      stderr.writeln('INVALID: $path — $error');
      exitCode = 1;
    }
  }

  if (exitCode == 0) {
    stdout.writeln('Validated $total records. Structural check only; not scholarly approval.');
  }
}
