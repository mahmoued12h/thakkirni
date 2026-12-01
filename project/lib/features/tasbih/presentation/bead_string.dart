import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_palettes.dart';

/// Number of whole bead steps crossed when the string moves from [from] to
/// [to] (both in pixels). Every bead that passes the marker counts exactly
/// once, in either direction, however fast the finger moves.
int beadCrossings(double from, double to, double spacing) {
  final a = (from / spacing).floor();
  final b = (to / spacing).floor();
  return (b - a).abs();
}

/// A string of beads. Swiping along it slides the beads; every bead that
/// passes the marker calls [onBead] once. Colors come from the active palette
/// so each theme restyles the beads.
class BeadString extends StatefulWidget {
  const BeadString({super.key, required this.onBead, this.enabled = true});

  final VoidCallback onBead;
  final bool enabled;

  @override
  State<BeadString> createState() => _BeadStringState();
}

class _BeadStringState extends State<BeadString> with SingleTickerProviderStateMixin {
  static const double spacing = 46;
  double _offset = 0;
  late final AnimationController _fling;
  double _flingStart = 0;

  @override
  void initState() {
    super.initState();
    _fling = AnimationController.unbounded(vsync: this)
      ..addListener(() => _moveTo(_flingStart + _fling.value));
  }

  @override
  void dispose() {
    _fling.dispose();
    super.dispose();
  }

  void _moveTo(double next) {
    if (!widget.enabled) return;
    final n = beadCrossings(_offset, next, spacing);
    setState(() => _offset = next);
    // Cap per frame so a glitch can never add a runaway number of counts.
    for (var i = 0; i < math.min(n, 6); i++) {
      widget.onBead();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: 'مسبحة: اسحب الخرز للعد',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _fling.stop(),
        onHorizontalDragUpdate: (d) => _moveTo(_offset - d.delta.dx),
        onHorizontalDragEnd: (d) {
          if (reduce) return;
          final v = -d.velocity.pixelsPerSecond.dx.clamp(-2500.0, 2500.0);
          if (v.abs() < 80) return;
          _flingStart = _offset;
          _fling.animateWith(FrictionSimulation(0.12, 0, v));
        },
        onTap: () {
          if (!widget.enabled) return;
          HapticFeedback.selectionClick();
        },
        child: SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            painter: _BeadPainter(
              offset: _offset,
              spacing: spacing,
              fill: pal.onHero.withValues(alpha: .22),
              outline: pal.onHero.withValues(alpha: .75),
              center: pal.onHero,
              string: pal.onHero.withValues(alpha: .5),
              marker: pal.onHeroMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  _BeadPainter({
    required this.offset,
    required this.spacing,
    required this.fill,
    required this.outline,
    required this.center,
    required this.string,
    required this.marker,
  });

  final double offset;
  final double spacing;
  final Color fill;
  final Color outline;
  final Color center;
  final Color string;
  final Color marker;

  double _y(double x, Size size) {
    final t = (x / size.width).clamp(0.0, 1.0);
    return size.height * .72 - math.sin(t * math.pi) * size.height * .42;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final stringPaint = Paint()
      ..color = string
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(0, _y(0, size));
    for (var x = 4.0; x <= size.width; x += 4) {
      path.lineTo(x, _y(x, size));
    }
    canvas.drawPath(path, stringPaint);

    final fillPaint = Paint()..color = fill;
    final edgePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final centerPaint = Paint()..color = center;
    final shine = Paint()..color = Colors.white.withValues(alpha: .35);

    final first = ((offset - cx) / spacing).floor() - 1;
    final last = ((offset + cx) / spacing).ceil() + 1;
    for (var i = first; i <= last; i++) {
      final x = cx + i * spacing - offset;
      if (x < -20 || x > size.width + 20) continue;
      final y = _y(x, size);
      final near = (x - cx).abs() < spacing / 2;
      final r = near ? 17.0 : 14.0;
      canvas.drawCircle(Offset(x, y), r, near ? centerPaint : fillPaint);
      if (!near) canvas.drawCircle(Offset(x, y), r, edgePaint);
      canvas.drawCircle(Offset(x - r * .3, y - r * .35), r * .22, shine);
    }
    final my = _y(cx, size) + 28;
    final tri = Path()
      ..moveTo(cx - 9, my + 10)
      ..lineTo(cx + 9, my + 10)
      ..lineTo(cx, my - 2)
      ..close();
    canvas.drawPath(tri, Paint()..color = marker);
  }

  @override
  bool shouldRepaint(covariant _BeadPainter old) =>
      old.offset != offset || old.fill != fill || old.center != center || old.outline != outline;
}
