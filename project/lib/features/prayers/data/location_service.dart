// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'world_cities.dart';

final bool _kFdroid = const bool.fromEnvironment('FDROID');

const _manualLatKey = 'manual_location_lat';
const _manualLonKey = 'manual_location_lon';
const _manualNameKey = 'manual_location_name';
const _manualZoneKey = 'manual_location_zone';
const _manualCountryKey = 'manual_location_country';

class DeviceCoordinates {
  const DeviceCoordinates({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.isMocked = false,
    this.manualName,
    this.timezone,
    this.countryCode,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final bool isMocked;

  /// Non-null when the user picked a city manually instead of using GPS.
  final String? manualName;

  /// IANA zone of the place (manual city, or the phone's zone for a GPS fix).
  final String? timezone;

  /// ISO country code of the chosen city, or of the nearest listed city for GPS.
  final String? countryCode;

  bool get isManual => manualName != null;

  /// Left-to-right label so the numbers do not flip in Arabic layouts.
  String get label {
    final ns = latitude >= 0 ? 'N' : 'S';
    final ew = longitude >= 0 ? 'E' : 'W';
    return '\u200E${latitude.abs().toStringAsFixed(4)}°$ns, ${longitude.abs().toStringAsFixed(4)}°$ew';
  }
}

class LocationService {
  Future<DeviceCoordinates> getCurrentCoordinates() async {
    final manual = await manualLocation();
    if (manual != null) return manual;
    return getGpsCoordinates();
  }

  Future<DeviceCoordinates?> manualLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_manualLatKey);
    final lon = prefs.getDouble(_manualLonKey);
    final name = prefs.getString(_manualNameKey);
    if (lat == null || lon == null || name == null) return null;
    return DeviceCoordinates(
      latitude: lat,
      longitude: lon,
      manualName: name,
      timezone: prefs.getString(_manualZoneKey),
      countryCode: prefs.getString(_manualCountryKey),
    );
  }

  Future<void> setManualLocation(String name, double latitude, double longitude, {String? timezone, String? countryCode}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_manualLatKey, latitude);
    await prefs.setDouble(_manualLonKey, longitude);
    await prefs.setString(_manualNameKey, name);
    if (timezone != null) await prefs.setString(_manualZoneKey, timezone);
    if (countryCode != null) await prefs.setString(_manualCountryKey, countryCode);
  }

  Future<void> clearManualLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_manualLatKey);
    await prefs.remove(_manualLonKey);
    await prefs.remove(_manualNameKey);
    await prefs.remove(_manualZoneKey);
    await prefs.remove(_manualCountryKey);
  }

  Future<DeviceCoordinates> getGpsCoordinates() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException('خدمة الموقع مغلقة. فعّل GPS ثم حاول مرة أخرى.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('لم يتم السماح بالوصول إلى الموقع.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException('إذن الموقع مرفوض نهائيًا. افتح إعدادات التطبيق للسماح به.');
    }

    final position = await Geolocator.getCurrentPosition(
      // F-Droid flavour (--dart-define=FDROID=true): use Android's own
      // LocationManager, never Google Play Services.
      locationSettings: _kFdroid
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: const Duration(seconds: 20),
              forceLocationManager: true,
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 20),
            ),
    );
    String? zone;
    try {
      zone = await FlutterTimezone.getLocalTimezone();
    } catch (_) {
      zone = null;
    }
    String? country;
    try {
      country = (await WorldCities.load()).nearest(position.latitude, position.longitude)?.countryCode;
    } catch (_) {
      country = null;
    }
    return DeviceCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      isMocked: position.isMocked,
      timezone: zone,
      countryCode: country,
    );
  }
}

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}
