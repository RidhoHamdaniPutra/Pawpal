import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';

class LocationService {
  static Future<bool> requestLocationPermission() async {
    try {
      final status = await Geolocator.requestPermission();
      return status == LocationPermission.whileInUse ||
          status == LocationPermission.always;
    } catch (e) {
      debugPrint('Error requesting location permission: $e');
      return false;
    }
  }

  static Future<Position?> getCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final granted = await requestLocationPermission();
        if (!granted) return null;
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permission denied forever');
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      debugPrint('Error getting current location: $e');
      return null;
    }
  }

  static Future<String?> getCityNameFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final placemarks = await geo.placemarkFromCoordinates(
        latitude,
        longitude,
        localeIdentifier: 'id_ID', // Indonesian locale
      );

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        // Try to get kabupaten/kota (subAdministrativeArea), fallback to province
        return placemark.subAdministrativeArea ??
            placemark.administrativeArea ??
            'Unknown';
      }
      return null;
    } catch (e) {
      debugPrint('Error getting city name: $e');
      return null;
    }
  }

  static Future<String?> getCityNameFromPosition(Position position) async {
    return getCityNameFromCoordinates(position.latitude, position.longitude);
  }

  static LatLng positionToLatLng(Position position) {
    return LatLng(position.latitude, position.longitude);
  }

  static Future<Position?> getPositionFromLatLng(LatLng latLng) async {
    // This is a simple conversion, returns a Position-like object
    return Position(
      latitude: latLng.latitude,
      longitude: latLng.longitude,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}
