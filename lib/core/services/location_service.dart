import 'dart:convert';
import 'dart:io';

import 'package:geolocator/geolocator.dart';

import 'settings_service.dart';

class LocationResult {
  final bool success;
  final double? latitude;
  final double? longitude;
  final String? methodKey;
  final String? cityNameAr;
  final String messageAr;

  const LocationResult({
    required this.success,
    this.latitude,
    this.longitude,
    this.methodKey,
    this.cityNameAr,
    required this.messageAr,
  });
}

/// GPS helper for accurate local Prayer Times & Qibla calculation,
/// resolving a human-readable Arabic city/place name.
class LocationService {
  const LocationService._();

  static Future<LocationResult> detectCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          success: false,
          messageAr:
              'خدمة الموقع (GPS) مغلقة — يمكنك تفعيلها أو اختيار مدينتك يدوياً.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const LocationResult(
          success: false,
          messageAr: 'لم يتم منح إذن الموقع — يمكنك اختيار مدينتك من القائمة.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );

      final method = _inferMethod(pos.latitude, pos.longitude);
      final placeName = await _resolveArabicPlaceName(
        pos.latitude,
        pos.longitude,
      );

      return LocationResult(
        success: true,
        latitude: pos.latitude,
        longitude: pos.longitude,
        methodKey: method,
        cityNameAr: placeName,
        messageAr: 'تم تحديد موقعك: $placeName ✓',
      );
    } catch (_) {
      return const LocationResult(
        success: false,
        messageAr: 'تعذر تحديد الموقع حالياً — يمكنك اختيار مدينتك من القائمة.',
      );
    }
  }

  static Future<String> _resolveArabicPlaceName(double lat, double lon) async {
    // 1. Try reverse-geocoding for exact Arabic city/area name when online
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lon&format=json&accept-language=ar',
        );
        final req = await client.getUrl(uri);
        req.headers.set('User-Agent', 'TarteelApp/1.0');
        final res = await req.close().timeout(const Duration(seconds: 3));
        if (res.statusCode == 200) {
          final body = await res.transform(utf8.decoder).join();
          final jsonMap = jsonDecode(body) as Map<String, dynamic>;
          final addr = jsonMap['address'] as Map<String, dynamic>?;
          if (addr != null) {
            final city = (addr['city'] ??
                    addr['town'] ??
                    addr['village'] ??
                    addr['state'] ??
                    addr['county'] ??
                    '')
                .toString()
                .trim();
            final area = (addr['suburb'] ?? addr['neighbourhood'] ?? '')
                .toString()
                .trim();
            if (city.isNotEmpty && area.isNotEmpty && area != city) {
              return '$area، $city';
            }
            if (city.isNotEmpty) return city;
          }
        }
      } finally {
        client.close(force: true);
      }
    } catch (_) {}

    // 2. Offline fallback: match nearest preset city within 80 km
    CityPreset? nearest;
    var minDist = double.infinity;
    for (final c in kPresetCities) {
      final d = Geolocator.distanceBetween(lat, lon, c.latitude, c.longitude);
      if (d < minDist) {
        minDist = d;
        nearest = c;
      }
    }
    if (nearest != null && minDist <= 80000) {
      return nearest.nameAr;
    }

    return 'موقعي الحالي (GPS)';
  }

  static String _inferMethod(double lat, double lon) {
    // Egypt
    if (lat >= 22.0 && lat <= 31.8 && lon >= 24.7 && lon <= 36.9) {
      return 'egyptian';
    }
    // Saudi Arabia
    if (lat >= 16.0 && lat <= 32.2 && lon >= 34.5 && lon <= 55.7) {
      return 'umm_al_qura';
    }
    // UAE
    if (lat >= 22.6 && lat <= 26.2 && lon >= 51.5 && lon <= 56.4) {
      return 'dubai';
    }
    // Qatar
    if (lat >= 24.4 && lat <= 26.3 && lon >= 50.7 && lon <= 51.7) {
      return 'qatar';
    }
    // Kuwait
    if (lat >= 28.5 && lat <= 30.2 && lon >= 46.5 && lon <= 48.5) {
      return 'kuwait';
    }
    return 'muslim_world_league';
  }
}
