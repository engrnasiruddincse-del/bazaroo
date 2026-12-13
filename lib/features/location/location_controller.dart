import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/location_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/distance_utils.dart';
import '../../data/models/location_info.dart';
import '../../data/models/product.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/repositories/repository_providers.dart';

enum LocationStatus {
  idle,
  loading,
  ready,
  serviceDisabled,
  denied,
  deniedForever,
  timeout,
  unavailable,
}

class LocationState {
  const LocationState({this.location, this.status = LocationStatus.idle});

  final LocationInfo? location;
  final LocationStatus status;

  bool get isLoading => status == LocationStatus.loading;
  bool get hasCoordinates => location?.hasCoordinates ?? false;

  /// Bangla explanation for failure states, null when fine.
  String? get errorMessage => switch (status) {
        LocationStatus.serviceDisabled =>
          'আপনার ফোনের লোকেশন (GPS) বন্ধ আছে। চালু করে আবার চেষ্টা করুন।',
        LocationStatus.denied =>
          'লোকেশনের অনুমতি দেওয়া হয়নি। চাইলে এলাকা নিজে নির্বাচন করতে পারেন।',
        LocationStatus.deniedForever =>
          'লোকেশনের অনুমতি স্থায়ীভাবে বন্ধ করা আছে। সেটিংস থেকে অনুমতি দিন অথবা এলাকা নির্বাচন করুন।',
        LocationStatus.timeout =>
          'অবস্থান পেতে অনেক সময় লাগছে। খোলা জায়গায় গিয়ে আবার চেষ্টা করুন।',
        LocationStatus.unavailable =>
          'এই মুহূর্তে আপনার অবস্থান পাওয়া যাচ্ছে না। পরে আবার চেষ্টা করুন।',
        _ => null,
      };

  LocationState copyWith({LocationInfo? location, LocationStatus? status}) =>
      LocationState(
        location: location ?? this.location,
        status: status ?? this.status,
      );
}

class LocationController extends Notifier<LocationState> {
  LocationRepository get _repo => ref.read(locationRepositoryProvider);

  @override
  LocationState build() {
    final saved = _repo.loadSaved();
    return LocationState(
      location: saved,
      status: saved == null ? LocationStatus.idle : LocationStatus.ready,
    );
  }

  /// Requests permission (if needed) and reads the real GPS position.
  /// On failure the previous selection is kept.
  Future<LocationStatus> useCurrentLocation() async {
    state = state.copyWith(status: LocationStatus.loading);
    await _repo.markPromptSeen();
    final (gps, info) = await _repo.detectCurrentLocation();
    final status = switch (gps) {
      GpsStatus.success => LocationStatus.ready,
      GpsStatus.serviceDisabled => LocationStatus.serviceDisabled,
      GpsStatus.denied => LocationStatus.denied,
      GpsStatus.deniedForever => LocationStatus.deniedForever,
      GpsStatus.timeout => LocationStatus.timeout,
      GpsStatus.unavailable => LocationStatus.unavailable,
    };
    if (info != null) {
      await _repo.save(info);
      state = LocationState(location: info, status: status);
    } else {
      state = LocationState(location: state.location, status: status);
    }
    return status;
  }

  Future<void> setManual(LocationInfo info) async {
    await _repo.markPromptSeen();
    await _repo.save(info);
    state = LocationState(location: info, status: LocationStatus.ready);
  }

  Future<void> skipPrompt() => _repo.markPromptSeen();

  Future<void> openAppSettings() => _repo.service.openAppSettings();
  Future<void> openLocationSettings() => _repo.service.openLocationSettings();
}

final locationControllerProvider =
    NotifierProvider<LocationController, LocationState>(LocationController.new);

/// Selected distance filter in km; null = সারা বাংলাদেশ. Persisted.
class DistanceFilterController extends Notifier<double?> {
  LocalStorage get _storage => ref.read(localStorageProvider);

  @override
  double? build() {
    final v = _storage.getDouble(LocalStorage.kDistanceFilter);
    if (v == null) return 10;
    return v < 0 ? null : v;
  }

  Future<void> set(double? km) async {
    state = km;
    await _storage.setDouble(LocalStorage.kDistanceFilter, km ?? -1);
  }
}

final distanceFilterProvider =
    NotifierProvider<DistanceFilterController, double?>(
        DistanceFilterController.new);

/// Distance in km between the selected location and a product, if both
/// have coordinates.
double? distanceToProduct(LocationInfo? from, Product p) {
  if (from == null || !from.hasCoordinates || !p.hasCoordinates) return null;
  return DistanceUtils.haversineKm(
      from.latitude!, from.longitude!, p.latitude!, p.longitude!);
}
