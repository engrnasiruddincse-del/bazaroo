/// Where a selected location came from.
enum LocationSource { gps, manual }

/// A user or product location. Coordinates are only "real" when
/// [source] is [LocationSource.gps]; manual selections carry approximate
/// district-centre coordinates flagged by [isApproximate].
class LocationInfo {
  const LocationInfo({
    required this.source,
    this.division,
    this.district,
    this.upazila,
    this.union,
    this.area,
    this.latitude,
    this.longitude,
    this.isApproximate = false,
    this.updatedAt,
  });

  final LocationSource source;
  final String? division;
  final String? district;
  final String? upazila;
  final String? union;
  final String? area;
  final double? latitude;
  final double? longitude;
  final bool isApproximate;
  final DateTime? updatedAt;

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get isGps => source == LocationSource.gps;

  static bool _ok(String? s) => s != null && s.trim().isNotEmpty;

  /// e.g. "মিরপুর, ঢাকা"
  String get shortLabel {
    final first = [area, union, upazila].firstWhere(_ok, orElse: () => null);
    final parts = [first, district].where(_ok).toSet().toList();
    if (parts.isEmpty) {
      return isGps ? 'বর্তমান অবস্থান' : (division ?? 'এলাকা নির্বাচন করুন');
    }
    return parts.join(', ');
  }

  String get fullLabel {
    final parts =
        [area, union, upazila, district, division].where(_ok).toList();
    return parts.isEmpty ? shortLabel : parts.join(', ');
  }

  LocationInfo copyWith({
    LocationSource? source,
    String? division,
    String? district,
    String? upazila,
    String? union,
    String? area,
    double? latitude,
    double? longitude,
    bool? isApproximate,
    DateTime? updatedAt,
  }) =>
      LocationInfo(
        source: source ?? this.source,
        division: division ?? this.division,
        district: district ?? this.district,
        upazila: upazila ?? this.upazila,
        union: union ?? this.union,
        area: area ?? this.area,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        isApproximate: isApproximate ?? this.isApproximate,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'source': source.name,
        'division': division,
        'district': district,
        'upazila': upazila,
        'union': union,
        'area': area,
        'latitude': latitude,
        'longitude': longitude,
        'isApproximate': isApproximate,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory LocationInfo.fromJson(Map<String, dynamic> j) => LocationInfo(
        source: LocationSource.values.firstWhere(
          (e) => e.name == j['source'],
          orElse: () => LocationSource.manual,
        ),
        division: j['division'] as String?,
        district: j['district'] as String?,
        upazila: j['upazila'] as String?,
        union: j['union'] as String?,
        area: j['area'] as String?,
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        isApproximate: j['isApproximate'] as bool? ?? false,
        updatedAt: j['updatedAt'] == null
            ? null
            : DateTime.tryParse(j['updatedAt'] as String),
      );
}
