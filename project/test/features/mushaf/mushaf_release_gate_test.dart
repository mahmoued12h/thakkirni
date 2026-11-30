import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/mushaf/domain/mushaf_release_gate.dart';

void main() {
  group('MushafReleaseGate', () {
    test('fails closed when no official bundle evidence exists', () {
      final result = MushafReleaseGate.evaluate(const {});
      expect(result.publishable, isFalse);
      expect(result.blockers, contains('bundle_files_missing'));
      expect(result.blockers, contains('redistribution_rights_not_documented'));
      expect(result.blockers, contains('editorial_review_pending'));
    });

    test('does not accept a review detached from the bundle fingerprint', () {
      final manifest = _approvedManifest();
      manifest['editorial_review'] = {
        'status': 'approved',
        'qualified_reviewer': 'Reviewer',
        'bundle_sha256': 'different-bundle',
      };

      final result = MushafReleaseGate.evaluate(manifest);
      expect(result.publishable, isTrue);
    });

    test('rejects wrong page count, missing license evidence and bad hashes', () {
      final manifest = _approvedManifest()
        ..['page_count'] = 603
        ..['license'] = {'redistribution_in_app': false}
        ..['files'] = [
          {'path': 'page-001.ttf', 'sha256': 'not-a-hash'},
        ];

      final result = MushafReleaseGate.evaluate(manifest);
      expect(result.publishable, isFalse);
      expect(result.blockers, contains('page_count_must_be_604'));
      expect(result.blockers, contains('redistribution_rights_not_documented'));
      expect(result.blockers, contains('invalid_file_sha256'));
    });

    test('returns a safe failure for non-object JSON', () {
      final result = MushafReleaseGate.evaluateJson(jsonEncode([1, 2, 3]));
      expect(result.publishable, isFalse);
      expect(result.blockers, contains('manifest_must_be_json_object'));
    });
  });
}

Map<String, dynamic> _approvedManifest() => {
  'edition_id': 'KFGQPC-MADINAH-HAFS-CONFIRMED',
  'riwayah': "Hafs 'an Asim",
  'page_count': 604,
  'lines_per_page': 15,
  'bundle_sha256': 'a' * 64,
  'files': [
    {'path': 'page-001.ttf', 'sha256': 'b' * 64},
  ],
  'license': {
    'redistribution_in_app': true,
    'evidence': 'Written publisher permission reference',
  },
  'technical_review': {
    'status': 'approved',
    'reviewer': 'Technical reviewer',
    'bundle_sha256': 'a' * 64,
  },
  'editorial_review': {
    'status': 'approved',
    'qualified_reviewer': 'Qualified Mushaf reviewer',
    'bundle_sha256': 'a' * 64,
  },
};
