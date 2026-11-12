import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/localization/app_strings.dart';
import '../data/qibla_bearing.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _subscription;
  double? _heading, _bearing;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _listen();
    _loadLocation();
  }

  void _listen() {
    _subscription?.cancel();
    _subscription = FlutterCompass.events?.listen((event) {
      if (mounted) setState(() => _heading = event.heading);
    }, onError: (_) {
      if (mounted) setState(() => _error = appText(context,
          'تعذّرت قراءة مستشعر البوصلة.', 'Could not read the compass sensor.'));
    });
  }

  Future<void> _loadLocation() async {
    setState(() { _loading = true; _error = null; _bearing = null; });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError(appText(context, 'فعّل خدمة الموقع لحساب اتجاه القبلة.',
            'Turn on location services to calculate Qibla.'));
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError(appText(context, 'اسمح للتطبيق باستخدام الموقع لحساب القبلة.',
            'Allow location access to calculate Qibla.'));
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
      if (!mounted) return;
      setState(() {
        _bearing = qiblaBearing(latitude: p.latitude, longitude: p.longitude);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is StateError ? e.message.toString() : appText(context,
            'تعذّر تحديد موقعك. راجع الإذن وحاول مرة أخرى.',
            'Could not determine your location. Check permission and retry.');
        _loading = false;
      });
    }
  }

  Future<void> _showGuide() async {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    await showModalBottomSheet<void>(
      context: context, showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ar ? 'خلّي البوصلة أدق' : 'Improve compass accuracy',
              style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 16),
          _step(ar ? '١' : '1', ar ? 'ابعد الهاتف عن المعادن والسماعات والمغناطيس.' : 'Move away from metal, speakers, and magnets.'),
          _step(ar ? '٢' : '2', ar ? 'حرّك الهاتف في الهواء على شكل رقم ٨ عدة مرات.' : 'Move the phone in a figure-eight motion a few times.'),
          _step(ar ? '٣' : '3', ar ? 'امسك الهاتف أفقيًا ولفّه ببطء حتى يستقر السهم.' : 'Hold the phone flat and turn slowly until the arrow settles.'),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ar ? 'تمام' : 'Got it')),
        ]),
      ),
    );
  }

  Widget _step(String n, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [CircleAvatar(radius: 14, child: Text(n)),
      const SizedBox(width: 12), Expanded(child: Text(text))]),
  );

  @override
  void dispose() { _subscription?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final b = _bearing, h = _heading;
    final delta = b != null && h != null ? headingDifference(h, b) : null;
    final off = delta?.abs();
    final aligned = off != null && off <= 5;
    final close = off != null && off <= 15;
    final color = aligned ? Colors.green : close
        ? Theme.of(context).colorScheme.tertiary : Theme.of(context).colorScheme.primary;
    final status = aligned ? appText(context, 'ممتاز! أنت تواجه القبلة', 'Great! You are facing Qibla')
        : close ? appText(context, 'قريب جدًا… حركة بسيطة', 'Almost there… a little adjustment')
        : appText(context, 'لفّ الهاتف باتجاه السهم', 'Turn your phone toward the arrow');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(children: [
        Text(appText(context, 'بوصلة القبلة', 'Qibla compass'),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(appText(context, 'اتبع السهم حتى يتجه هاتفك نحو الكعبة المشرفة.',
            'Follow the arrow until your phone points toward the Kaaba.'), textAlign: TextAlign.center),
        const SizedBox(height: 22),
        if (_loading) const Padding(padding: EdgeInsets.all(36), child: CircularProgressIndicator())
        else if (_error != null || h == null || b == null) ...[
          Icon(Icons.explore_off_rounded, size: 58, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(height: 12),
          Text(_error ?? appText(context, 'مستشعر البوصلة غير متاح أو لم تصل قراءة بعد.',
              'Compass sensor is unavailable or has not sent a reading yet.'), textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Wrap(spacing: 10, children: [
            FilledButton.icon(onPressed: () { _listen(); _loadLocation(); },
                icon: const Icon(Icons.refresh), label: Text(appText(context, 'إعادة المحاولة', 'Try again'))),
            OutlinedButton.icon(onPressed: _showGuide,
                icon: const Icon(Icons.help_outline), label: Text(appText(context, 'المعايرة', 'Calibration help'))),
          ]),
        ] else ...[
          AnimatedContainer(duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(24), border: Border.all(color: color.withValues(alpha: .45))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(aligned ? Icons.check_circle : Icons.explore, color: color),
              const SizedBox(width: 8), Flexible(child: Text(status, textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700))),
            ])),
          const SizedBox(height: 18),
          SizedBox(width: 280, height: 280, child: Container(
            decoration: BoxDecoration(shape: BoxShape.circle,
              gradient: RadialGradient(colors: [Theme.of(context).colorScheme.surfaceContainerHighest,
                Theme.of(context).colorScheme.surface]),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant, width: 2),
              boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.shadow.withValues(alpha: .10), blurRadius: 18)]),
            child: Transform.rotate(angle: -h * math.pi / 180,
              child: Stack(alignment: Alignment.center, children: [
                Positioned(top: 14, child: Text('N', style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w900))),
                Positioned(bottom: 14, child: const Text('S', style: TextStyle(fontWeight: FontWeight.w900))),
                Positioned(left: 16, child: const Text('W', style: TextStyle(fontWeight: FontWeight.w900))),
                Positioned(right: 16, child: const Text('E', style: TextStyle(fontWeight: FontWeight.w900))),
                Transform.rotate(angle: delta! * math.pi / 180,
                  child: Icon(Icons.navigation_rounded, size: 132, color: aligned ? Colors.green : Theme.of(context).colorScheme.primary)),
              ])),
          )),
          const SizedBox(height: 18),
          Text(appText(context, 'اتجاه القبلة من الشمال', 'Qibla bearing from north')),
          Text('${b.toStringAsFixed(0)}°', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.screen_rotation_alt_rounded, size: 18), const SizedBox(width: 6),
            Text(appText(context, 'باقي ${off!.toStringAsFixed(0)}°', '${off.toStringAsFixed(0)}° to align')),
          ]),
          const SizedBox(height: 10),
          ClipRRect(borderRadius: BorderRadius.circular(12), child: LinearProgressIndicator(
            value: (1 - off! / 180).clamp(0.0, 1.0), minHeight: 8,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest, color: color)),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _showGuide, icon: const Icon(Icons.tune_rounded),
              label: Text(appText(context, 'معايرة البوصلة', 'Calibrate compass'))),
        ],
        const SizedBox(height: 14),
        Text(appText(context, 'قد تتأثر القراءة بالمعادن والمغناطيس. استخدم المعايرة إذا تحرك السهم بشكل غير ثابت.',
            'Metal and magnets can affect readings. Calibrate if the needle behaves erratically.'),
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
}
