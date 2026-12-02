// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../../core/theme/motion_settings.dart';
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
  const BeadString({super.key, required this.onBead, this.enabled = true, this.ring = true, this.window = false, this.amber = false, this.center, this.roundDone = false});

  /// True while a round has just been completed: a fling in progress stops.
  final bool roundDone;

  final VoidCallback onBead;
  final bool enabled;

  /// Ring (loop) layout when true, the arc string when false.
  final bool ring;

  /// A window of five large beads on a cord (wins over [ring]).
  final bool window;

  /// Glossy amber beads instead of theme-coloured ones.
  final bool amber;

  /// Drawn in the middle of the ring (the counter).
  final Widget? center;

  @override
  State<BeadString> createState() => _BeadStringState();
}

class _BeadStringState extends State<BeadString> with SingleTickerProviderStateMixin {
  static const double spacing = 58;
  // Ring: a fixed radius and a whole number of beads, so one bead step on
  // screen is exactly one counted step.
  static const double windowStep = 74;
  static const double ringRadius = 100;
  static const int ringBeads = 11;
  static const double ringStep = 2 * math.pi * ringRadius / ringBeads;
  double _offset = 0;
  late final AnimationController _fling;
  late final AnimationController _settle;
  double _lag = 0;
  double _flingStart = 0;
  double? _hi; // furthest bead boundary already counted (forward only)

  @override
  void initState() {
    super.initState();
    _fling = AnimationController.unbounded(vsync: this)
      ..addListener(() => _moveTo(_flingStart + _fling.value));
    _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
      ..addListener(() => setState(() => _lag *= (1 - _settle.value)));
  }

  double get _step => widget.window ? windowStep : (widget.ring ? ringStep : spacing);

  @override
  void didUpdateWidget(covariant BeadString oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.roundDone && !oldWidget.roundDone) _fling.stop();
    if (oldWidget.window != widget.window || oldWidget.ring != widget.ring) {
      _hi = (_offset / _step).floorToDouble();
    }
  }

  @override
  void dispose() {
    _fling.dispose();
    _settle.dispose();
    super.dispose();
  }

  void _moveTo(double next) {
    if (!widget.enabled) return;
    final idx = (next / _step).floorToDouble();
    final hi = _hi ?? (_offset / _step).floorToDouble();
    // Only forward movement counts; moving back is harmless.
    final n = idx > hi ? (idx - hi).toInt() : 0;
    _hi = idx > hi ? idx : hi;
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
    final reduce = MediaQuery.of(context).disableAnimations || reduceMotionSelected;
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
          // A tap counts one bead and nudges the string one step.
          setState(() {
            _offset += _step;
            _hi = (_offset / _step).floorToDouble();
          });
          widget.onBead();
        },
        child: SizedBox(
          height: widget.window ? 150 : (widget.ring ? 280 : 140),
          width: double.infinity,
          child: CustomPaint(
            painter: _BeadPainter(
              ring: widget.ring,
              window: widget.window,
              amber: widget.amber,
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
    required this.window,
    required this.amber,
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
  final bool window;
  final bool amber;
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

  void _amberBead(Canvas canvas, Offset c, double rx, double ry, double opacity) {
    final rect = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    canvas.saveLayer(rect.inflate(14), Paint()..color = Colors.white.withValues(alpha: opacity));
    canvas.drawOval(rect.shift(const Offset(0, 8)).inflate(-2),
        Paint()..color = Colors.black.withValues(alpha: .28)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
    canvas.drawOval(
        rect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.35, -.4),
            radius: 1.0,
            colors: [Color(0xFFFFD98A), Color(0xFFE48F22), Color(0xFF8C4A0B)],
            stops: [0, .55, 1],
          ).createShader(rect));
    // soft darker marbling
    final mar = Paint()..color = const Color(0xFF6B2E06).withValues(alpha: .22)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawOval(Rect.fromCenter(center: c.translate(rx * .25, ry * .3), width: rx * .7, height: ry * .35), mar);
    canvas.drawOval(Rect.fromCenter(center: c.translate(-rx * .2, ry * .1), width: rx * .4, height: ry * .22), mar);
    // gloss
    canvas.drawOval(Rect.fromCenter(center: c.translate(-rx * .35, -ry * .45), width: rx * .7, height: ry * .38),
        Paint()..color = Colors.white.withValues(alpha: .55));
    canvas.restore();
  }

  void _paintWindow(Canvas canvas, Size size) {
    const step = _BeadStringState.windowStep;
    final cx = size.width / 2;
    final cy = size.height * .46;
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy),
        (Paint()..color = (amber ? const Color(0xFF7A4A22) : string)..strokeWidth = 4));
    final first = ((offset - cx) / step).floor() - 1;
    final last = ((offset + cx) / step).ceil() + 1;
    for (var i = first; i <= last; i++) {
      final rel = i * step - offset; // 0 at the marker
      final steps = rel.abs() / step;
      // Beads further from the middle trail slightly, as if pushed along.
      final x = cx + rel - lag * .05 * steps.clamp(0.0, 3.0);
      if (x < -50 || x > size.width + 50) continue;
      final fade = (1 - ((x - cx).abs() / (size.width / 2 + 20))).clamp(.25, 1.0);
      final knotX = x + step / 2;
      canvas.drawCircle(Offset(knotX, cy), 5, Paint()..color = (amber ? const Color(0xFF5E3414) : outline));
      final c = Offset(x, cy);
      final near = rel.abs() < step / 2;
      final rx = near ? 36.0 : 33.0;
      final ry = near ? 33.0 : 30.0;
      if (amber) {
        _amberBead(canvas, c, rx, ry, fade);
      } else {
        final r = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
        canvas.drawOval(r, Paint()..color = near ? center : fill);
        if (!near) canvas.drawOval(r, Paint()..color = outline..style = PaintingStyle.stroke..strokeWidth = 2);
        canvas.drawOval(Rect.fromCenter(center: c.translate(-rx * .35, -ry * .45), width: rx * .6, height: ry * .3),
            Paint()..color = Colors.white.withValues(alpha: .35));
      }
    }
    final tri = Path()
      ..moveTo(cx - 9, cy + 62)
      ..lineTo(cx + 9, cy + 62)
      ..lineTo(cx, cy + 48)
      ..close();
    canvas.drawPath(tri, Paint()..color = marker);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (window) {
      _paintWindow(canvas, size);
      return;
    }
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
      old.offset != offset || old.ring != ring || old.window != window || old.amber != amber || old.lag != lag || old.fill != fill || old.center != center || old.outline != outline;
}
