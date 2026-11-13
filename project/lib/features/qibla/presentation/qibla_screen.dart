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
  StreamSubscription<CompassEvent>? _compassSubscription;
  double? _heading;
  double? _bearing;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initialize();
    _compassSubscription = FlutterCompass.events?.listen(
      (event) {
        if (!mounted) return;
        setState(() => _heading = event.heading);
      },
      onError: (_) {
        if (mounted) setState(() => _error = appText(context, 'تعذّر قراءة البوصلة.', 'Unable to read the compass.'));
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
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError(appText(context, 'إذن الموقع مطلوب لحساب اتجاه القبلة.', 'Location permission is required to calculate Qibla.'));
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      final bearing = qiblaBearing(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (!mounted) return;
      setState(() {
        _bearing = bearing;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is StateError
            ? error.message.toString()
            : appText(context, 'تعذّر تحديد موقعك. تحقق من الإذن والمستشعر.', 'Could not determine your location. Check permission and sensor availability.');
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bearing = _bearing;
    final heading = _heading;
    final difference = bearing != null && heading != null
        ? headingDifference(heading, bearing)
        : null;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(appText(context, 'اتجاه القبلة', 'Qibla direction'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            if (_loading)
              const CircularProgressIndicator()
            else if (_error != null)
              Column(children: [
                const Icon(Icons.location_off_outlined, size: 64),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => setState(() { _loading = true; _error = null; _bearing = null; _heading = null; _initialize(); }),
                  icon: const Icon(Icons.refresh),
                  label: Text(appText(context, 'إعادة المحاولة', 'Try again')),
                ),
              ])
            else if (heading == null)
              Text(appText(context, 'لا يوجد مستشعر بوصلة متاح أو لم تصل قراءة بعد.', 'No compass sensor is available or no reading has arrived yet.'), textAlign: TextAlign.center)
            else
              Column(children: [
                SizedBox(
                  width: 250,
                  height: 250,
                  child: DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        border: Border.all(color: Theme.of(context).colorScheme.secondary, width: 3)),
                    child: Transform.rotate(
                      angle: -heading * math.pi / 180,
                      child: Stack(alignment: Alignment.center, children: [
                        const Positioned(top: 12, child: Text('N', style: TextStyle(fontWeight: FontWeight.bold))),
                        Transform.rotate(
                          angle: (bearing ?? 0) * math.pi / 180,
                          child: Icon(Icons.navigation_rounded, size: 150, color: Theme.of(context).colorScheme.primary),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(appText(context, 'اتجاه القبلة \${bearing!.toStringAsFixed(0)}° من الشمال',
                    'Qibla bearing \${bearing!.toStringAsFixed(0)}° from north'),
                    style: Theme.of(context).textTheme.titleMedium),
                if (difference != null)
                  Text(appText(context, 'الفرق عن اتجاه الهاتف: \${difference.abs().toStringAsFixed(0)}°',
                      'Phone-to-Qibla difference: \${difference.abs().toStringAsFixed(0)}°')),
                const SizedBox(height: 8),
                Text(appText(context,
                    'الاتجاه يعتمد على قراءة البوصلة المغناطيسية وقد يتأثر بالمعدن والمجالات المغناطيسية. عاير الهاتف بحركة رقم 8 بعيدًا عن الأجهزة المعدنية.',
                    'This uses the magnetic compass and can be affected by metal and magnetic fields. Calibrate in a figure-eight motion away from metal objects.'),
                    textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              ]),
          ],
        ),
      ),
    );
  }
}
