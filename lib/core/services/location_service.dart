import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Outcome of a GPS request. Never contains invented coordinates.
enum GpsStatus {
  success,
  serviceDisabled,
  denied,
  deniedForever,
  timeout,
  unavailable,
}

class GpsResult {
  const GpsResult(this.status, {this.position});
  final GpsStatus status;
  final Position? position;
}

class PlaceName {
  const PlaceName({this.area, this.upazila, this.district, this.division});
  final String? area;
  final String? upazila;
  final String? district;
  final String? division;
}

/// Wraps Geolocator: permission flow + one-shot foreground position.
/// Background location is never requested.
class LocationService {
  static const _timeout = Duration(seconds: 15);

  Future<GpsResult> getCurrentPosition() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return const GpsResult(GpsStatus.serviceDisabled);

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const GpsResult(GpsStatus.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const GpsResult(GpsStatus.deniedForever);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _timeout,
        ),
      );
      return GpsResult(GpsStatus.success, position: position);
    } on TimeoutException {
      final last = await _lastKnown();
      if (last != null) return GpsResult(GpsStatus.success, position: last);
      return const GpsResult(GpsStatus.timeout);
    } on LocationServiceDisabledException {
      return const GpsResult(GpsStatus.serviceDisabled);
    } on PermissionDeniedException {
      return const GpsResult(GpsStatus.denied);
    } catch (_) {
      return const GpsResult(GpsStatus.unavailable);
    }
  }

  Future<Position?> _lastKnown() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  /// Best-effort reverse geocoding via the platform geocoder (no API key).
  /// Returns null on failure; callers fall back to the nearest district.
  Future<PlaceName?> reverseGeocode(double lat, double lng) async {
    try {
      final geocoder = Geocoding(locale: const Locale('bn', 'BD'));
      final marks = await geocoder
          .placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 6));
      if (marks.isEmpty) return null;
      final p = marks.first;
      String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s;
      return PlaceName(
        area: clean(p.subLocality) ?? clean(p.thoroughfare),
        upazila: clean(p.locality) ?? clean(p.subAdministrativeArea),
        district: clean(p.subAdministrativeArea) ?? clean(p.locality),
        division: clean(p.administrativeArea),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}
