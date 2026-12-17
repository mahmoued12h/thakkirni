// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/backup/backup_screen.dart';

void main() {
  test('every supported type survives the round trip through JSON', () {
    final raw = <String, Object?>{
      'mode': 'merged',
      'count': 7,
      'speed': 1.25,
      'on': true,
      'list': <String>['a', 'ب'],
      'unsupported': null,
    };
    final encoded = encodePrefs(raw);
    final decoded = jsonDecode(jsonEncode(encoded)) as Map<String, dynamic>;
    final back = <String, Object?>{};
    decoded.forEach((k, v) {
      final m = v as Map<String, dynamic>;
      back[k] = decodePref(m['t'] as String, m['v']);
    });
    expect(back['mode'], 'merged');
    expect(back['count'], 7);
    expect(back['speed'], 1.25);
    expect(back['on'], true);
    expect(back['list'], ['a', 'ب']);
    expect(back.containsKey('unsupported'), isFalse);
  });

  test('an unknown tag is ignored instead of crashing the restore', () {
    expect(decodePref('weird', 3), isNull);
  });
}
