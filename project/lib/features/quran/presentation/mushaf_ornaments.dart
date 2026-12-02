// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Code-drawn page ornaments for the Mushaf reader. Everything here is vector
/// drawing: scalloped (lobed) rosettes and leaf curls, no images and no
/// third-party artwork.

/// A circle-like outline made of [lobes] outward-bulging arcs.
Path lobedPath(Offset c, double radius, int lobes, double arcRadius) {
  final path = Path();
  Offset pt(int i) {
    final a = 2 * math.pi * i / lobes;
    return Offset(c.dx + radius * math.cos(a), c.dy + radius * math.sin(a));
  }

  path.moveTo(pt(0).dx, pt(0).dy);
  for (var i = 1; i <= lobes; i++) {
    final p = pt(i);
    path.arcToPoint(p, radius: Radius.circular(arcRadius), clockwise: true);
  }
  path.close();
  return path;
}

/// A leaf (pointed oval) from [from] along [angle], [length] long.
Path leafPath(Offset from, double angle, double length, double width) {
  final dir = Offset(math.cos(angle), math.sin(angle));
  final nrm = Offset(-dir.dy, dir.dx);
  final tip = from + dir * length;
  final mid = from + dir * (length * 0.5);
  final p = Path()..moveTo(from.dx, from.dy);
  p.quadraticBezierTo(
    mid.dx + nrm.dx * width,
    mid.dy + nrm.dy * width,
    tip.dx,
    tip.dy,
  );
  p.quadraticBezierTo(
    mid.dx - nrm.dx * width,
    mid.dy - nrm.dy * width,
    from.dx,
    from.dy,
  );
  return p;
}

class _RosettePainter extends CustomPainter {
  _RosettePainter(this.color, this.bg);
  final Color color;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = size.center(Offset.zero);
    final u = s / 40;
    canvas.drawPath(
      lobedPath(c, 15 * u, 8, 6.2 * u),
      Paint()
        ..color = color.withAlpha(46)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      lobedPath(c, 15 * u, 8, 6.2 * u),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * u
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(c, 10.5 * u, Paint()..color = bg);
    canvas.drawCircle(
      c,
      10.5 * u,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * u,
    );
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.color != color || old.bg != bg;
}

/// Ayah-end marker: lobed rosette with the ayah number inside.
class AyahRosette extends StatelessWidget {
  const AyahRosette({
    super.key,
    required this.number,
    required this.size,
    required this.color,
    required this.bg,
  });

  final String number;
  final double size;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RosettePainter(color, bg),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(size * 0.24),
            child: FittedBox(
              child: Text(
                number,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  _MedallionPainter(this.color, this.bg, this.mirror);
  final Color color;
  final Color bg;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 70x60 grid, scaled to fit, mirrored for the other side.
    final k = math.min(size.width / 70, size.height / 60);
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.translate((size.width - 70 * k) / 2, (size.height - 60 * k) / 2);
    canvas.scale(k);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final fill = Paint()..color = color.withAlpha(36);
    const c = Offset(30, 30);
    final outer = lobedPath(c, 24, 12, 6.4);
    canvas.drawPath(outer, fill);
    canvas.drawPath(outer, line);
    canvas.drawCircle(c, 17, line);
    final petal = Paint()..color = color.withAlpha(80);
    for (var i = 0; i < 8; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(2 * math.pi * i / 8);
      final r = Rect.fromCenter(
        center: const Offset(0, -9),
        width: 7.2,
        height: 14,
      );
      canvas.drawOval(r, petal);
      canvas.drawOval(r, line..strokeWidth = 1);
      canvas.restore();
    }
    line.strokeWidth = 1.5;
    canvas.drawCircle(c, 4, Paint()..color = bg);
    canvas.drawCircle(c, 4, line);
    // Leaf tendrils towards the banner text.
    final tendril = Path()
      ..moveTo(54, 30)
      ..cubicTo(58, 24, 62, 22, 69, 24)
      ..moveTo(54, 30)
      ..cubicTo(58, 36, 62, 38, 69, 36);
    canvas.drawPath(tendril, line..strokeWidth = 1.6);
    final leaf = Paint()..color = color.withAlpha(130);
    canvas.drawPath(leafPath(const Offset(57, 29), -0.5, 10, 2.4), leaf);
    canvas.drawPath(leafPath(const Offset(57, 31), 0.5, 10, 2.4), leaf);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MedallionPainter old) =>
      old.color != color || old.bg != bg;
}

/// Wide surah banner: a lobed medallion on each side of a framed text box
/// holding the title and the "verses / revealed after" line.
class SurahBanner extends StatelessWidget {
  const SurahBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.fontFamily,
    required this.color,
    required this.lineColor,
    required this.bg,
  });

  final String title;
  final String subtitle;
  final String fontFamily;
  final Color color;
  final Color lineColor;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        final side = math.min(h * 1.05, 62.0);
        return Row(
          textDirection: TextDirection.ltr,
          children: [
            SizedBox(
              width: side,
              height: h,
              child: CustomPaint(painter: _MedallionPainter(color, bg, false)),
            ),
            Expanded(
              child: Container(
                margin: EdgeInsets.symmetric(vertical: h * 0.08),
                padding: EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: h * 0.06,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: color, width: 1.5),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [lineColor.withAlpha(120), bg],
                  ),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: 20,
                              height: 1.25,
                              color: color,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontFamily: fontFamily,
                              fontSize: 11,
                              height: 1.25,
                              color: color.withAlpha(225),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: side,
              height: h,
              child: CustomPaint(painter: _MedallionPainter(color, bg, true)),
            ),
          ],
        );
      },
    );
  }
}

/// Double-line page frame with a hatched band and curl corners.
class MushafFramePainter extends CustomPainter {
  MushafFramePainter({
    required this.accent,
    required this.line,
    required this.bg,
  });
  final Color accent;
  final Color line;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    const band = 9.0;
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    ).deflate(1);
    final inner = outer.deflate(band + 2);
    canvas.drawRRect(outer, Paint()..color = bg);
    // Hatched band between the outer and the inner line.
    canvas.save();
    canvas.clipPath(
      Path()
        ..addRRect(outer)
        ..addRRect(inner)
        ..fillType = PathFillType.evenOdd,
    );
    final hatch = Paint()
      ..color = accent
      ..strokeWidth = 1.2;
    for (double d = -size.height; d < size.width + size.height; d += 5) {
      canvas.drawLine(
        Offset(d, 0),
        Offset(d + size.height, size.height),
        hatch,
      );
      canvas.drawLine(
        Offset(d + size.height, 0),
        Offset(d, size.height),
        hatch,
      );
    }
    canvas.restore();
    canvas.drawRRect(
      outer,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRRect(inner, Paint()..color = bg);
    canvas.drawRRect(
      inner,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawRRect(
      inner.deflate(4),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    for (final corner in [
      [0.0, 0.0, 1.0, 1.0],
      [size.width, 0.0, -1.0, 1.0],
      [0.0, size.height, 1.0, -1.0],
      [size.width, size.height, -1.0, -1.0],
    ]) {
      _corner(canvas, Offset(corner[0], corner[1]), corner[2], corner[3]);
    }
  }

  void _corner(Canvas canvas, Offset at, double sx, double sy) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(sx, sy);
    final k = 34 / 34;
    canvas.scale(k);
    final p = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final back = Paint()..color = bg;
    canvas.drawCircle(const Offset(14, 14), 13, back);
    final path = Path()
      ..moveTo(3, 31)
      ..lineTo(3, 12)
      ..arcToPoint(const Offset(12, 3), radius: const Radius.circular(9))
      ..lineTo(31, 3);
    canvas.drawPath(path, p);
    final curl = Path()
      ..moveTo(12, 12)
      ..cubicTo(12, 7, 18, 6, 20, 10)
      ..cubicTo(22, 14, 18, 17, 15, 16)
      ..cubicTo(13, 15.5, 13, 12, 15, 12);
    canvas.drawPath(curl, p..strokeWidth = 1.5);
    final fill = Paint()..color = accent.withAlpha(215);
    canvas.drawPath(leafPath(const Offset(21, 21), 0.9, 11, 2.8), fill);
    canvas.drawPath(leafPath(const Offset(21, 21), 2.2, 11, 2.8), fill);
    canvas.drawCircle(const Offset(26, 9), 2, fill);
    canvas.drawCircle(const Offset(9, 26), 2, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MushafFramePainter old) =>
      old.accent != accent || old.line != line || old.bg != bg;
}

class _PillPainter extends CustomPainter {
  _PillPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r).deflate(1),
      p,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r).deflate(4.5),
      p
        ..strokeWidth = 1
        ..color = color.withAlpha(180),
    );
  }

  @override
  bool shouldRepaint(_PillPainter old) => old.color != color;
}

/// Page number in a rounded double-line box.
class PageNumberPill extends StatelessWidget {
  const PageNumberPill({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 30,
      child: CustomPaint(
        painter: _PillPainter(color),
        child: Center(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 15,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small box at the top edge of the page: juz and surah name.
class PageTopStrip extends StatelessWidget {
  const PageTopStrip({
    super.key,
    required this.text,
    required this.fontFamily,
    required this.color,
    required this.bg,
  });
  final String text;
  final String fontFamily;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          dot(),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 15,
              color: color,
              height: 1.2,
            ),
          ),
          const SizedBox(width: 6),
          dot(),
        ],
      ),
    );
  }
}
