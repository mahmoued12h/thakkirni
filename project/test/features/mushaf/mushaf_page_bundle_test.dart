import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/mushaf/data/mushaf_page_bundle.dart';

class _ManifestBundle extends CachingAssetBundle {
  const _ManifestBundle(this.manifest);

  final String manifest;

  @override
  Future<String> loadString(String key, {bool cache = true}) async => manifest;
}

void main() {
  test('does not activate a bundle without explicit release approval and rights', () {
    const bundle = _ManifestBundle('''
      {
        "status": "review_candidate_not_activated",
        "publisher": "King Fahd Complex",
        "edition": "candidate",
        "riwayah": "Hafs an Asim",
        "rights": {
          "redistribution_allowed": false,
          "evidence": ""
        },
        "pages": []
      }
    ''');

    expect(
      MushafPageBundle.load(assetBundle: bundle),
      throwsA(isA<MushafBundleNotApprovedException>()),
    );
  });
}
