import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/localization/app_strings.dart';
import '../data/magnetic_declination.dart';
import '../data/qibla_bearing.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _compassSubscription;
  double? _heading;
  double? _bearing;
  double _declination = 0;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initialize();
    _compassSubscription = FlutterCompass.events?.listen(
      (event) {
        if (!mounted) return;
        final raw = event.heading;
        if (raw == null) return;
        // Sensor heading is magnetic; the Qibla bearing is relative to true north.
        final trueHeading = (raw + _declination + 720) % 360;
        setState(() => _heading = _heading == null ? trueHeading : smoothAngle(_heading!, trueHeading));
      },
      onError: (_) {
        if (mounted) setState(() => _error = appText(context, 'تعذّرت قراءة البوصلة.', 'Unable to read the compass.'));
      },
    );
  }

  Future<void> _initialize() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw StateError(appText(context, 'فعّل خدمة الموقع أولًا.', 'Enable location services first.'));
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw StateError(appText(context, 'إذن الموقع مطلوب لحساب اتجاه القبلة.', 'Location permission is required to calculate Qibla.'));
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final bearing = qiblaBearing(latitude: position.latitude, longitude: position.longitude);
      final declination = magneticDeclination(latitude: position.latitude, longitude: position.longitude);
      if (!mounted) return;
      setState(() {
        _bearing = bearing;
        _declination = declination;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is StateError
            ? error.message.toString()
            : appText(context, 'تعذّر تحديد موقعك. تحقق من إذن الموقع.', 'Could not determine your location. Check location permission.');
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  String _localizedDegrees(double value) {
    final digits = Localizations.localeOf(context).languageCode == 'ar' ? '٠١٢٣٤٥٦٧٨٩' : '0123456789';
    final raw = value.round().toString();
    return raw.split('').map((c) => int.tryParse(c) == null ? c : digits[int.parse(c)]).join();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bearing = _bearing;
    final heading = _heading;
    final difference = bearing != null && heading != null ? headingDifference(bearing, heading) : null;
    final ready = !_loading && _error == null && bearing != null && heading != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 36),
      children: [
        Text(appText(context, 'اتجاه القبلة', 'Qibla direction'),
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(appText(context, 'اتبع المؤشر الهادئ حتى يستقر في اتجاه الكعبة', 'Turn gently until the indicator settles toward the Kaaba'),
          textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
        const SizedBox(height: 28),
        if (_loading)
          const SizedBox(height: 300, child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          _QiblaStatusCard(
            icon: Icons.location_searching_rounded,
            title: _error!,
            subtitle: appText(context, 'نحتاج إلى الموقع لحساب الاتجاه بدقة.', 'Location access is needed to calculate the direction.'),
            action: FilledButton.icon(onPressed: () { setState(() { _loading = true; _error = null; }); _initialize(); },
              icon: const Icon(Icons.refresh_rounded), label: Text(appText(context, 'إعادة المحاولة', 'Try again'))),
          )
        else if (bearing != null && (heading == null || difference == null))
          _QiblaStatusCard(
            icon: Icons.explore_off_rounded,
            title: appText(context, 'البوصلة غير متاحة، لكن اتجاه القبلة محسوب', 'Compass unavailable, but the Qibla bearing is calculated'),
            subtitle: appText(context,
              'القبلة ${_localizedDegrees(bearing)}° من الشمال الحقيقي (${bearingNameAr(bearing)}). استخدم بوصلة أخرى أو حدّد الشمال بالشمس والخرائط، ثم واجه هذه الزاوية. لو الحساس موجود عايره بتحريك الهاتف على شكل رقم ٨.',
              'Qibla is ${_localizedDegrees(bearing)}° from true north. Use another compass or a map to find north, then face that angle. If your phone has a compass sensor, calibrate it with a figure-eight.'),
          )
        else if (heading == null || bearing == null || difference == null)
          _QiblaStatusCard(
            icon: Icons.explore_off_rounded,
            title: appText(context, 'البوصلة غير متاحة', 'Compass unavailable'),
            subtitle: appText(context, 'تأكد من دعم الهاتف للمستشعر، وعايره بتحريك الهاتف على شكل رقم ٨.', 'Check sensor support and calibrate by moving the phone in a figure-eight.'),
          )
        else
          Column(children: [
            SizedBox(
              width: double.infinity,
              child: AspectRatio(
                aspectRatio: 1,
                child: _QiblaDial(
                  relativeBearing: difference,
                  heading: heading,
                  isAligned: difference.abs() < 3,
                ),
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: .62),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colors.outlineVariant.withValues(alpha: .55)),
              ),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(appText(context, 'زاوية القبلة', 'Qibla bearing'), style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text('${_localizedDegrees(bearing)}°', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: colors.primary)),
                ])),
                Container(width: 1, height: 42, color: colors.outlineVariant),
                const SizedBox(width: 18),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(appText(context, 'انحراف الهاتف', 'Phone alignment'), style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text('${_localizedDegrees(difference.abs())}°', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                ])),
              ]),
            ),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(ready && difference.abs() < 3 ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                color: ready && difference.abs() < 3 ? Colors.green : colors.secondary, size: 18),
              const SizedBox(width: 8),
              Text(ready && difference.abs() < 3
                ? appText(context, 'أنت تواجه اتجاه القبلة تقريبًا', 'You are facing the Qibla direction')
                : appText(context, 'حرّك الهاتف ببطء حتى يقترب المؤشر من المنتصف', 'Rotate slowly until the indicator reaches the center'),
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
            ]),
          ]),
        const SizedBox(height: 22),
        _QiblaStatusCard(
          icon: Icons.tips_and_updates_outlined,
          title: appText(context, 'لأفضل دقة', 'For best accuracy'),
          subtitle: appText(context,
            'أبعد الهاتف عن المعادن والمغناطيس ومكبرات الصوت. حرّكه على شكل رقم ٨ لمعايرة البوصلة. قد تختلف القراءة قليلًا حسب مستشعر جهازك.',
            'Keep the phone away from metal, magnets and speakers. Move it in a figure-eight to calibrate the compass. Readings may vary by device sensor.'),
        ),
      ],
    );
  }
}

class _QiblaDial extends StatelessWidget {
  const _QiblaDial({required this.relativeBearing, required this.heading, required this.isAligned});
  final double relativeBearing;
  final double heading;
  final bool isAligned;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: relativeBearing, end: relativeBearing),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, angle, _) => CustomPaint(
        painter: _QiblaDialPainter(angle: angle, colors: colors, isAligned: isAligned),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 104, height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.surface,
              border: Border.all(color: isAligned ? Colors.green.withValues(alpha: .65) : colors.secondary.withValues(alpha: .55), width: 1.5),
              boxShadow: [BoxShadow(color: colors.primary.withValues(alpha: .10), blurRadius: 24, spreadRadius: 4)],
            ),
            child: Icon(Icons.mosque_rounded, size: 46, color: colors.primary),
          ),
        ),
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  const _QiblaDialPainter({required this.angle, required this.colors, required this.isAligned});
  final double angle;
  final ColorScheme colors;
  final bool isAligned;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * .46;
    final outer = Paint()..color = colors.outlineVariant.withValues(alpha: .65)..style = PaintingStyle.stroke..strokeWidth = 1.2;
    final ring = Paint()..shader = SweepGradient(colors: [colors.secondary.withValues(alpha: .16), colors.secondary, colors.primary.withValues(alpha: .45), colors.secondary.withValues(alpha: .16)]).createShader(Rect.fromCircle(center: center, radius: radius))..style = PaintingStyle.stroke..strokeWidth = 5;
    canvas.drawCircle(center, radius, outer);
    canvas.drawCircle(center, radius - 10, ring);

    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 72; i++) {
      final radians = (i * 5 - 90) * math.pi / 180;
      final major = i % 6 == 0;
      tickPaint.color = major ? colors.onSurface.withValues(alpha: .7) : colors.outline.withValues(alpha: .45);
      tickPaint.strokeWidth = major ? 2.4 : 1;
      final inner = radius - (major ? 27 : 21);
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(radians), center.dy + inner * math.sin(radians)),
        Offset(center.dx + (radius - 17) * math.cos(radians), center.dy + (radius - 17) * math.sin(radians)),
        tickPaint,
      );
    }

    final labels = const ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      final radians = (i * math.pi / 2) - math.pi / 2;
      final position = Offset(center.dx + (radius - 49) * math.cos(radians), center.dy + (radius - 49) * math.sin(radians));
      final text = TextPainter(text: TextSpan(text: labels[i], style: TextStyle(color: colors.onSurface.withValues(alpha: .78), fontSize: 12, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
      text.paint(canvas, position - Offset(text.width / 2, text.height / 2));
    }

    final radians = (angle - 90) * math.pi / 180;
    final tip = Offset(center.dx + (radius - 40) * math.cos(radians), center.dy + (radius - 40) * math.sin(radians));
    final base = Offset(center.dx + 118 * math.cos(radians), center.dy + 118 * math.sin(radians));
    final side = Offset(-math.sin(radians), math.cos(radians));
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(center.dx + (radius - 72) * math.cos(radians) + side.dx * 15, center.dy + (radius - 72) * math.sin(radians) + side.dy * 15, base.dx + side.dx * 13, base.dy + side.dy * 13)
      ..quadraticBezierTo(center.dx, center.dy, base.dx - side.dx * 13, base.dy - side.dy * 13)
      ..quadraticBezierTo(center.dx + (radius - 72) * math.cos(radians) - side.dx * 15, center.dy + (radius - 72) * math.sin(radians) - side.dy * 15, tip.dx, tip.dy)
      ..close();
    final needle = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [colors.secondary, colors.primary]).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawShadow(path, colors.primary.withValues(alpha: .22), 10, true);
    canvas.drawPath(path, needle);
    final dot = Paint()..color = isAligned ? Colors.green : colors.secondary;
    canvas.drawCircle(center, 7, dot);
    canvas.drawCircle(center, 3, Paint()..color = colors.surface);
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.colors != colors || oldDelegate.isAligned != isAligned;
}

class _QiblaStatusCard extends StatelessWidget {
  const _QiblaStatusCard({required this.icon, required this.title, required this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: .58),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .6)),
      ),
      child: Column(children: [
        Icon(icon, size: 30, color: colors.secondary),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
        if (action != null) ...[const SizedBox(height: 14), action!],
      ]),
    );
  }
}
