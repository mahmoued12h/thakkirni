// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/core/config/build_flavour.dart';

void main() {
  test('the default (GitHub) build keeps every library entry', () {
    // kFdroidFlavour is false unless --dart-define=FDROID_FLAVOUR=true is passed.
    expect(kFdroidFlavour, isFalse);
    for (final id in <String>[
      'nawawi40',
      'qudsi40',
      'riyadussalihin',
      'takhwif',
      'hisn',
      'hisn_en',
      'adhkar_nawawi',
      'hadi_arwah',
    ]) {
      expect(libraryEntryAvailable(id), isTrue, reason: id);
    }
  });

  test('the excluded list is exactly the hadith, al-Adhkar and al-Takhwif set',
      () {
    expect(kFdroidExcludedLibraryIds, <String>{
      'nawawi40',
      'qudsi40',
      'riyadussalihin',
      'takhwif',
      'hisn',
      'hisn_en',
      'adhkar_nawawi',
    });
    // حادي الأرواح is Wikisource under CC BY-SA, so it stays in both builds.
    expect(kFdroidExcludedLibraryIds.contains('hadi_arwah'), isFalse);
  });

  test('the strip script lists the same ids as the build flag', () {
    final script = File('tools/fdroid_flavour.py').readAsStringSync();
    final block =
        RegExp(r'^IDS = \[(.*?)\]', multiLine: true, dotAll: true)
            .firstMatch(script);
    expect(block, isNotNull, reason: 'IDS list not found in the strip script');
    final ids = RegExp(r'"([a-z0-9_]+)"')
        .allMatches(block!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();
    expect(ids, kFdroidExcludedLibraryIds);
  });

  test('every excluded id has a file in assets/library today', () {
    for (final id in kFdroidExcludedLibraryIds) {
      final file = File('assets/library/$id.json');
      expect(file.existsSync(), isTrue, reason: 'assets/library/$id.json');
    }
    expect(File('assets/library/hadi_arwah.json').existsSync(), isTrue);
  });

  test('the strip script lists the same data files as the build flag', () {
    final script = File('tools/fdroid_flavour.py').readAsStringSync();
    final block =
        RegExp(r'DATA_IDS = \[(.*?)\]', dotAll: true).firstMatch(script);
    expect(block, isNotNull, reason: 'DATA_IDS not found in the strip script');
    final ids = RegExp(r'"([A-Za-z0-9_.]+)"')
        .allMatches(block!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();
    expect(ids, kFdroidExcludedDataFiles);
  });

  test('every excluded data file exists in assets/data today', () {
    for (final name in kFdroidExcludedDataFiles) {
      expect(File('assets/data/$name').existsSync(), isTrue,
          reason: 'assets/data/$name');
    }
  });
}
