import 'package:latlong2/latlong.dart';

/// A named point on the map.
class Spot {
  const Spot({required this.name, required this.at, this.detail = ''});
  final String name;

  /// Wider area, e.g. "মিরপুর, ঢাকা".
  final String detail;
  final LatLng at;

  String get label =>
      detail.isEmpty || detail == name ? name : '$name, $detail';

  Map<String, dynamic> toJson() =>
      {'name': name, 'detail': detail, 'at': at.toJson()};

  factory Spot.fromJson(Map<String, dynamic> j) => Spot(
        name: j['name'] as String,
        detail: j['detail'] as String? ?? '',
        at: pointFromJson(j['at'])!,
      );
}

LatLng? pointFromJson(Object? json) =>
    json is Map ? LatLng.fromJson(Map<String, dynamic>.from(json)) : null;

/// The way between two points.
class TripRoute {
  const TripRoute(
      {required this.km,
      required this.minutes,
      required this.points,
      this.estimated = false});
  final double km;
  final int minutes;
  final List<LatLng> points;

  /// True when worked out from the straight line, not from roads.
  final bool estimated;
}
