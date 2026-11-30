import 'dart:convert';

/// Fail-closed release gate for a fixed-page Madinah Mushaf bundle.
///
/// This validates release evidence only. It does not prove Quranic correctness,
/// publisher provenance, or editorial approval; those require external evidence
/// and qualified human review tied to the exact bundle hash.
class MushafReleaseGate {
  const MushafReleaseGate._();

  static MushafGateResult evaluate(Map<String, dynamic> manifest) {
    final blockers = <String>[];

    if (manifest['edition_id'] == null ||
        manifest['edition_id'].toString().trim().isEmpty) {
      blockers.add('edition_id_missing');
    }
    if (manifest['riwayah'] != "Hafs 'an Asim") {
      blockers.add('riwayah_not_confirmed');
    }
    if (manifest['page_count'] != 604) {
      blockers.add('page_count_must_be_604');
    }
    if (manifest['lines_per_page'] != 15) {
      blockers.add('line_count_must_be_15');
    }

    final files = manifest['files'];
    if (files is! List || files.isEmpty) {
      blockers.add('bundle_files_missing');
    } else {
      final paths = <String>{};
      for (final item in files) {
        if (item is! Map) {
          blockers.add('invalid_file_entry');
          continue;
        }
        final path = item['path']?.toString() ?? '';
        final digest = item['sha256']?.toString() ?? '';
        if (path.isEmpty || !paths.add(path)) {
          blockers.add('file_path_missing_or_duplicate');
        }
        if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(digest)) {
          blockers.add('invalid_file_sha256');
        }
      }
    }

    final license = manifest['license'];
    if (license is! Map ||
        license['redistribution_in_app'] != true ||
        (license['evidence']?.toString().trim().isNotEmpty != true)) {
      blockers.add('redistribution_rights_not_documented');
    }

    final technical = manifest['technical_review'];
    if (technical is! Map ||
        technical['status'] != 'approved' ||
        (technical['reviewer']?.toString().trim().isNotEmpty != true) ||
        (technical['bundle_sha256']?.toString().trim().isNotEmpty != true)) {
      blockers.add('technical_review_pending');
    }

    final editorial = manifest['editorial_review'];
    if (editorial is! Map ||
        editorial['status'] != 'approved' ||
        (editorial['qualified_reviewer']?.toString().trim().isNotEmpty != true) ||
        (editorial['bundle_sha256']?.toString().trim().isNotEmpty != true)) {
      blockers.add('editorial_review_pending');
    }

    final bundleHash = manifest['bundle_sha256']?.toString() ?? '';
    if (!RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(bundleHash)) {
      blockers.add('bundle_sha256_missing_or_invalid');
    }

    return MushafGateResult(
      publishable: blockers.isEmpty,
      blockers: List.unmodifiable(blockers.toSet()),
    );
  }

  static MushafGateResult evaluateJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      return const MushafGateResult(
        publishable: false,
        blockers: ['manifest_must_be_json_object'],
      );
    }
    return evaluate(decoded);
  }
}

class MushafGateResult {
  const MushafGateResult({
    required this.publishable,
    required this.blockers,
  });

  final bool publishable;
  final List<String> blockers;
}
