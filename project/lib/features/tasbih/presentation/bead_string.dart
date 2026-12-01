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
  const BeadString({super.key, required this.onBead, this.enabled = true, this.ring = true, this.center});

  final VoidCallback onBead;
  final bool enabled;

  /// Ring (loop) layout when true, the arc string when false.
  final bool ring;

  /// Drawn in the middle of the ring (the counter).
  final Widget? center;

  @override
  State<BeadString> createState() => _BeadStringState();
}

class _BeadStringState extends State<BeadString> with SingleTickerProviderStateMixin {
  static const double spacing = 58;
  // Ring: a fixed radius and a whole number of beads, so one bead step on
  // screen is exactly one counted step.
  static const double ringRadius = 100;
  static const int ringBeads = 11;
  static const double ringStep = 2 * math.pi * ringRadius / ringBeads;
  double _offset = 0;
  late final AnimationController _fling;
  late final AnimationController _settle;
  double _lag = 0;
  double _flingStart = 0;

  @override
  void initState() {
    super.initState();
    _fling = AnimationController.unbounded(vsync: this)
      ..addListener(() => _moveTo(_flingStart + _fling.value));
    _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
      ..addListener(() => setState(() => _lag *= (1 - _settle.value)));
  }

  @override
  void dispose() {
    _fling.dispose();
    _settle.dispose();
    super.dispose();
  }

  void _moveTo(double next) {
    if (!widget.enabled) return;
    final n = beadCrossings(_offset, next, widget.ring ? ringStep : spacing);
    // Beads further from the touched one trail a little, as if pushed along.
    final push = (next - _offset).clamp(-24.0, 24.0);
    _settle.stop();
    setState(() {
      _lag = push;
      _offset = next;
    });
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
        onHorizontalDragUpdate: (d) => _moveTo(_offset - (widget.ring ? d.delta.dx : d.delta.dx)),
        onHorizontalDragEnd: (d) {
          if (!reduce) _settle.forward(from: 0);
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
          height: widget.ring ? 280 : 140,
          width: double.infinity,
          child: CustomPaint(
            painter: _BeadPainter(
              ring: widget.ring,
              lag: reduce ? 0 : _lag,
              offset: _offset,
              spacing: spacing,
              fill: pal.onHero.withValues(alpha: .22),
              outline: pal.onHero.withValues(alpha: .75),
              center: pal.onHero,
              string: pal.onHero.withValues(alpha: .5),
              marker: pal.onHeroMuted,
            ),
            child: widget.center == null ? null : Center(child: widget.center),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  _BeadPainter({
    required this.ring,
    required this.lag,
    required this.offset,
    required this.spacing,
    required this.fill,
    required this.outline,
    required this.center,
    required this.string,
    required this.marker,
  });

  final bool ring;
  final double lag;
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

  void _paintRing(Canvas canvas, Size size) {
    const radius = _BeadStringState.ringRadius;
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
        c,
        radius,
        Paint()
          ..color = string
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
    const count = _BeadStringState.ringBeads;
    final step = 2 * math.pi / count;
    final fillPaint = Paint()..color = fill;
    final edgePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final centerPaint = Paint()..color = center;
    final shine = Paint()..color = Colors.white.withValues(alpha: .35);
    final base = offset / radius;
    for (var i = 0; i < count; i++) {
      // Distance from the marker in bead steps (0 at the top).
      var rel = ((i * step - base) % (2 * math.pi));
      if (rel < 0) rel += 2 * math.pi;
      final relSigned = rel > math.pi ? rel - 2 * math.pi : rel;
      final steps = relSigned.abs() / step;
      final trail = (lag * .035 * steps.clamp(0.0, 8.0)) / radius * 24;
      final a = -math.pi / 2 + relSigned - trail;
      final p = Offset(c.dx + radius * math.cos(a), c.dy + radius * math.sin(a));
      final near = relSigned.abs() < step / 2;
      final r = near ? 24.0 : 20.0;
      canvas.drawCircle(p, r, near ? centerPaint : fillPaint);
      if (!near) canvas.drawCircle(p, r, edgePaint);
      canvas.drawCircle(p.translate(-r * .3, -r * .35), r * .22, shine);
    }
    final top = Offset(c.dx, c.dy - radius + 34);
    final tri = Path()
      ..moveTo(top.dx - 9, top.dy + 10)
      ..lineTo(top.dx + 9, top.dy + 10)
      ..lineTo(top.dx, top.dy - 2)
      ..close();
    canvas.drawPath(tri, Paint()..color = marker);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (ring) {
      _paintRing(canvas, size);
      return;
    }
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
      final r = near ? 24.0 : 20.0;
      canvas.drawCircle(Offset(x, y), r, near ? centerPaint : fillPaint);
      if (!near) canvas.drawCircle(Offset(x, y), r, edgePaint);
      canvas.drawCircle(Offset(x - r * .3, y - r * .35), r * .22, shine);
    }
    final my = _y(cx, size) + 38;
    final tri = Path()
      ..moveTo(cx - 9, my + 10)
      ..lineTo(cx + 9, my + 10)
      ..lineTo(cx, my - 2)
      ..close();
    canvas.drawPath(tri, Paint()..color = marker);
  }

  @override
  bool shouldRepaint(covariant _BeadPainter old) =>
      old.offset != offset || old.ring != ring || old.lag != lag || old.fill != fill || old.center != center || old.outline != outline;
}
