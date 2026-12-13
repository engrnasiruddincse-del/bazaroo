import '../../core/services/location_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/utils/distance_utils.dart';
import '../mock_data/bd_locations.dart';
import '../models/bd_location.dart';
import '../models/location_info.dart';

/// Location data access: device GPS (via [LocationService]), the saved
/// selection, and the Bangladesh administrative dataset.
class LocationRepository {
  LocationRepository(this._service, this._storage);

  final LocationService _service;
  final LocalStorage _storage;

  LocationService get service => _service;

  // ---- persistence -------------------------------------------------------
  LocationInfo? loadSaved() {
    final raw = _storage.getJson(LocalStorage.kSelectedLocation);
    if (raw is! Map) return null;
    return LocationInfo.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> save(LocationInfo info) =>
      _storage.setJson(LocalStorage.kSelectedLocation, info.toJson());

  bool get promptSeen => _storage.getBool(LocalStorage.kLocationPromptSeen);
  Future<void> markPromptSeen() =>
      _storage.setBool(LocalStorage.kLocationPromptSeen, true);

  // ---- GPS ---------------------------------------------------------------
  /// Returns real device coordinates (or a failure status). The place name
  /// comes from the platform geocoder, else the nearest district centre.
  Future<(GpsStatus, LocationInfo?)> detectCurrentLocation() async {
    final result = await _service.getCurrentPosition();
    final pos = result.position;
    if (result.status != GpsStatus.success || pos == null) {
      return (result.status, null);
    }
    final place = await _service.reverseGeocode(pos.latitude, pos.longitude);
    final nearest = nearestDistrict(pos.latitude, pos.longitude);
    final info = LocationInfo(
      source: LocationSource.gps,
      latitude: pos.latitude,
      longitude: pos.longitude,
      area: place?.area,
      upazila: place?.upazila,
      district: place?.district ?? nearest.$2.name,
      division: place?.division ?? nearest.$1.name,
      updatedAt: DateTime.now(),
    );
    return (GpsStatus.success, info);
  }

  // ---- dataset -----------------------------------------------------------
  List<BdDivision> get divisions => bdDivisions;

  List<BdDistrict> districtsOf(String? division) => division == null
      ? const []
      : bdDivisions
          .firstWhere((d) => d.name == division,
              orElse: () => const BdDivision('', 0, 0, []))
          .districts;

  List<String> get allDistricts =>
      [for (final d in bdDivisions) for (final z in d.districts) z.name];

  BdDistrict? findDistrict(String? name) {
    if (name == null) return null;
    for (final d in bdDivisions) {
      for (final z in d.districts) {
        if (z.name == name) return z;
      }
    }
    return null;
  }

  /// Districts without sample data expose a single "সদর" upazila.
  List<BdUpazila> upazilasOf(String? district) {
    final d = findDistrict(district);
    if (d == null) return const [];
    if (d.upazilas.isEmpty) return [BdUpazila('${d.name} সদর')];
    return d.upazilas;
  }

  List<String> unionsOf(String? district, String? upazila) {
    if (upazila == null) return const [];
    return upazilasOf(district)
        .firstWhere((u) => u.name == upazila,
            orElse: () => const BdUpazila(''))
        .unions;
  }

  /// Builds a manual selection with APPROXIMATE district-centre coordinates.
  LocationInfo manualLocation({
    required String division,
    String? district,
    String? upazila,
    String? union,
    String? area,
  }) {
    final d = findDistrict(district);
    final div = bdDivisions.firstWhere((x) => x.name == division,
        orElse: () => bdDivisions.first);
    return LocationInfo(
      source: LocationSource.manual,
      division: division,
      district: district,
      upazila: upazila,
      union: union,
      area: area,
      latitude: d?.lat ?? div.lat,
      longitude: d?.lng ?? div.lng,
      isApproximate: true,
      updatedAt: DateTime.now(),
    );
  }

  (BdDivision, BdDistrict) nearestDistrict(double lat, double lng) {
    BdDivision bestDiv = bdDivisions.first;
    BdDistrict best = bestDiv.districts.first;
    var bestKm = double.infinity;
    for (final div in bdDivisions) {
      for (final d in div.districts) {
        final km = DistanceUtils.haversineKm(lat, lng, d.lat, d.lng);
        if (km < bestKm) {
          bestKm = km;
          best = d;
          bestDiv = div;
        }
      }
    }
    return (bestDiv, best);
  }
}
