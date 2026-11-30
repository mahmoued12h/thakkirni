import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

/// A page bundle is readable only after its publisher, edition and
/// redistribution permission have been explicitly recorded in its manifest.
class MushafPage {
  const MushafPage({
    required this.number,
    required this.asset,
    required this.sha256,
    required this.firstAyah,
    required this.lastAyah,
  });

  final int number;
  final String asset;
  final String sha256;
  final String firstAyah;
  final String lastAyah;

  factory MushafPage.fromJson(Map<String, dynamic> json) => MushafPage(
        number: json['number'] as int,
        asset: json['asset'] as String,
        sha256: (json['sha256'] as String).toLowerCase(),
        firstAyah: json['first_ayah'] as String,
        lastAyah: json['last_ayah'] as String,
      );
}

class MushafPageBundle {
  const MushafPageBundle({
    required this.edition,
    required this.publisher,
    required this.riwayah,
    required this.pages,
    required this.bundleId,
  });

  static const manifestAsset = 'assets/mushaf_madinah/manifest.json';
  static const expectedPageCount = 604;

  final String edition;
  final String publisher;
  final String riwayah;
  final List<MushafPage> pages;
  final String bundleId;

  static Future<MushafPageBundle> load({AssetBundle? assetBundle}) async {
    final assets = assetBundle ?? rootBundle;
    final raw = await assets.loadString(manifestAsset);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('ملف تعريف صفحات المصحف غير صالح.');
    }

    final rights = decoded['rights'];
    if (decoded['status'] != 'approved_for_release' ||
        rights is! Map<String, dynamic> ||
        rights['redistribution_allowed'] != true ||
        (rights['evidence'] as String? ?? '').trim().isEmpty) {
      throw const MushafBundleNotApprovedException();
    }

    final bundleId = (decoded['bundle_id'] as String? ?? '').trim();
    final publisher = (decoded['publisher'] as String? ?? '').trim();
    final edition = (decoded['edition'] as String? ?? '').trim();
    final riwayah = (decoded['riwayah'] as String? ?? '').trim();
    if (bundleId.isEmpty || publisher.isEmpty || edition.isEmpty || riwayah != 'Hafs an Asim') {
      throw const FormatException('بيانات الناشر أو الطبعة أو الرواية غير مكتملة.');
    }

    final rawPages = decoded['pages'];
    if (rawPages is! List || rawPages.length != expectedPageCount) {
      throw const FormatException('يجب أن تحتوي الحزمة على 604 صفحة بالضبط.');
    }
    final pages = <MushafPage>[];
    for (var index = 0; index < rawPages.length; index++) {
      final row = rawPages[index];
      if (row is! Map<String, dynamic>) {
        throw FormatException('بيانات الصفحة ${index + 1} غير صالحة.');
      }
      final page = MushafPage.fromJson(row);
      if (page.number != index + 1 ||
          !page.asset.startsWith('assets/mushaf_madinah/pages/') ||
          page.asset.contains('..') ||
          page.asset.contains(String.fromCharCode(92)) ||
          !RegExp(r'^[a-f0-9]{64}$').hasMatch(page.sha256) ||
          page.firstAyah.isEmpty ||
          page.lastAyah.isEmpty) {
        throw FormatException('بيانات الصفحة ${index + 1} لا تجتاز التحقق.');
      }
      pages.add(page);
    }

    return MushafPageBundle(
      edition: edition,
      publisher: publisher,
      riwayah: riwayah,
      pages: List.unmodifiable(pages),
      bundleId: bundleId,
    );
  }

  Future<Uint8List> loadVerifiedPage(
    int pageNumber, {
    AssetBundle? assetBundle,
  }) async {
    if (pageNumber < 1 || pageNumber > pages.length) {
      throw RangeError.range(pageNumber, 1, pages.length, 'pageNumber');
    }
    final page = pages[pageNumber - 1];
    final assets = assetBundle ?? rootBundle;
    final data = await assets.load(page.asset);
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    final actual = sha256.convert(bytes).toString();
    if (actual != page.sha256) {
      throw FormatException('بصمة الصفحة $pageNumber لا تطابق ملف الناشر.');
    }
    return bytes;
  }
}

class MushafBundleNotApprovedException implements Exception {
  const MushafBundleNotApprovedException();

  @override
  String toString() =>
      'لم يتم اعتماد مصدر صفحات المصحف أو إثبات إذن إعادة الاستخدام.';
}
