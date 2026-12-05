// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_palettes.dart';

/// The in-app logo. The artwork is the app icon's SVG, tinted from the active
/// theme palette (hero colours for the tile, on-hero colour for the lines and
/// text, so contrast is the same as every other hero surface). The launcher
/// icon outside the app is a separate fixed asset and is not touched.
class ThakkirniLogo extends StatefulWidget {
  const ThakkirniLogo({super.key, this.size = 72});
  final double size;

  static Future<String>? _source;
  static Future<String> _load() =>
      _source ??= rootBundle.loadString('assets/svg/thakkirni_logo.svg');

  @override
  State<ThakkirniLogo> createState() => _ThakkirniLogoState();
}

class _ThakkirniLogoState extends State<ThakkirniLogo> {
  String? _raw;
  String? _tinted;
  Color? _tintedFor;

  @override
  void initState() {
    super.initState();
    ThakkirniLogo._load().then((value) {
      if (mounted) setState(() => _raw = value);
    });
  }

  static String _hex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0')}';
  }

  String _tint(String raw, ThakkirniPalette pal, bool withTagline) {
    var s = raw;
    final onHero = _hex(pal.onHero);
    for (final gold in ['#FAE9A6', '#D4AF37', '#A97920', '#E5C158', '#FFFFFF', '#F8F4E8', '#FAF7F0']) {
      s = s.replaceAll(gold, onHero).replaceAll(gold.toLowerCase(), onHero);
    }
    s = s
        .replaceAll('#0F4C5C', _hex(pal.heroA))
        .replaceAll('#0B1F3B', _hex(pal.heroB))
        .replaceAll('#071629', _hex(pal.heroB));
    if (!withTagline) {
      s = s.replaceAll(RegExp(r'<text x="256" y="340"[^>]*>.*?</text>', dotAll: true), '');
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final raw = _raw;
    if (raw == null) return SizedBox(width: widget.size, height: widget.size);
    final pal = context.pal;
    final withTagline = widget.size >= 110;
    final key = '${pal.id.name}$withTagline';
    if (_tinted == null || _tintedFor != pal.heroA || _lastKey != key) {
      _tinted = _tint(raw, pal, withTagline);
      _tintedFor = pal.heroA;
      _lastKey = key;
    }
    return SvgPicture.string(
      _tinted!,
      width: widget.size,
      height: widget.size,
      semanticsLabel: 'شعار ذَكِّرْنِي',
    );
  }

  String? _lastKey;
}
