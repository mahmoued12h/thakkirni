// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_palettes.dart';

const backdropPreferenceKey = 'app_backdrop_v1';
const backdropIntensityKey = 'app_backdrop_intensity_v1';

/// Code-drawn app backgrounds. No image files, so nothing is added to the
/// download size. Drawn once per size and never animated.
const backdropStyles = <(String, String, String)>[
  ('khatam', 'نجمة ثمانية', 'Eight-point star'),
  ('rosettes', 'زخارف وردية', 'Soft rosettes'),
  ('waves', 'موجات هادئة', 'Calm waves'),
  ('dots', 'نقاط ناعمة', 'Soft dots'),
  ('none', 'بدون خلفية', 'Plain'),
];

/// How strong the pattern is. Off keeps the chosen style but draws nothing.
const backdropIntensities = <(String, String, String)>[
  ('off', 'إيقاف', 'Off'),
  ('light', 'خفيف', 'Light'),
  ('medium', 'متوسط', 'Medium'),
];

final backdropProvider = StateNotifierProvider<BackdropController, String>((ref) => BackdropController()..load());

class BackdropController extends StateNotifier<String> {
  BackdropController() : super('khatam');

  Future<void> load() async {
    try {
      final v = (await SharedPreferences.getInstance()).getString(backdropPreferenceKey);
      if (v != null && backdropStyles.any((s) => s.$1 == v) && mounted) state = v;
    } catch (_) {}
  }

  Future<void> select(String id) async {
    state = id;
    try {
      await (await SharedPreferences.getInstance()).setString(backdropPreferenceKey, id);
    } catch (_) {}
  }
}

final backdropIntensityProvider =
    StateNotifierProvider<BackdropIntensityController, String>((ref) => BackdropIntensityController()..load());

class BackdropIntensityController extends StateNotifier<String> {
  BackdropIntensityController() : super('light');

  Future<void> load() async {
    try {
      final v = (await SharedPreferences.getInstance()).getString(backdropIntensityKey);
      if (v != null && backdropIntensities.any((s) => s.$1 == v) && mounted) state = v;
    } catch (_) {}
  }

  Future<void> select(String id) async {
    state = id;
    try {
      await (await SharedPreferences.getInstance()).setString(backdropIntensityKey, id);
    } catch (_) {}
  }
}

class AppBackdrop extends ConsumerWidget {
  const AppBackdrop({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = ref.watch(backdropProvider);
    final intensity = ref.watch(backdropIntensityProvider);
    if (style == 'none' || intensity == 'off') return const SizedBox.shrink();
    final factor = intensity == 'medium' ? 1.0 : 0.5;
    final pal = context.pal;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _BackdropPainter(
            style,
            pal.accent.withValues(alpha: (pal.isDark ? .10 : .12) * factor),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.style, this.color);
  final String style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final fill = Paint()..color = color;
    switch (style) {
      case 'khatam':
        // Eight-point stars (two squares, one turned 45°) on a lattice, with
        // the star tips joined to their neighbours.
        const cell = 86.0;
        const stepY = cell * .9;
        final star = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        final link = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7;
        const r = 17.0;
        for (var row = 0; row * stepY < size.height + stepY; row++) {
          for (var col = 0; col * cell < size.width + cell; col++) {
            final c = Offset(col * cell + (row.isOdd ? cell / 2 : 0), row * stepY);
            for (final turn in const [0.0, math.pi / 4]) {
              final path = Path();
              for (var i = 0; i < 4; i++) {
                final a = turn + i * math.pi / 2;
                final p = c + Offset(math.cos(a), math.sin(a)) * r;
                if (i == 0) {
                  path.moveTo(p.dx, p.dy);
                } else {
                  path.lineTo(p.dx, p.dy);
                }
              }
              path.close();
              canvas.drawPath(path, star);
            }
            // Diamond lattice: each star joins the two stars on the row below
            // and its neighbour on the same row.
            for (final dx in const [-cell / 2, cell / 2]) {
              canvas.drawLine(c, Offset(c.dx + dx, c.dy + stepY), link);
            }
            canvas.drawLine(Offset(c.dx + r, c.dy), Offset(c.dx + cell / 2 - r, c.dy), link);
          }
        }
        break;
      case 'waves':
        for (var y = 30.0; y < size.height; y += 34) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x <= size.width; x += 8) {
            path.lineTo(x, y + math.sin(x / 38 + y / 60) * 7);
          }
          canvas.drawPath(path, line);
        }
        break;
      case 'dots':
        for (var y = 18.0; y < size.height; y += 28) {
          for (var x = ((y / 28).floor().isEven ? 18.0 : 32.0); x < size.width; x += 28) {
            canvas.drawCircle(Offset(x, y), 1.8, fill);
          }
        }
        break;
      default:
        // Lobed rosettes: six overlapping circles around a centre, never a star.
        const cell = 92.0;
        for (var cy = 0; cy * cell < size.height + cell; cy++) {
          for (var cx = 0; cx * cell < size.width + cell; cx++) {
            final c = Offset(cx * cell + (cy.isOdd ? cell / 2 : 0), cy * cell * .86);
            const r = 10.0;
            for (var i = 0; i < 6; i++) {
              final a = i * math.pi / 3;
              canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, r, line);
            }
            canvas.drawCircle(c, 3, fill);
          }
        }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.style != style || old.color != color;
}
