import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _manualLatKey = 'manual_location_lat';
const _manualLonKey = 'manual_location_lon';
const _manualNameKey = 'manual_location_name';

class DeviceCoordinates {
  const DeviceCoordinates({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.isMocked = false,
    this.manualName,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final bool isMocked;

  /// Non-null when the user picked a city manually instead of using GPS.
  final String? manualName;

  bool get isManual => manualName != null;

  /// Left-to-right label so the numbers do not flip in Arabic layouts.
  String get label =>
      '\u200E${latitude.toStringAsFixed(4)}°N, ${longitude.toStringAsFixed(4)}°E';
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
    return DeviceCoordinates(latitude: lat, longitude: lon, manualName: name);
  }

  Future<void> setManualLocation(String name, double latitude, double longitude) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_manualLatKey, latitude);
    await prefs.setDouble(_manualLonKey, longitude);
    await prefs.setString(_manualNameKey, name);
  }

  Future<void> clearManualLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_manualLatKey);
    await prefs.remove(_manualLonKey);
    await prefs.remove(_manualNameKey);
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
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return DeviceCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      isMocked: position.isMocked,
    );
  }
}

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}
