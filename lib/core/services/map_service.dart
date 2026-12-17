import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../data/models/spot.dart';
import '../utils/bn_format.dart';
import '../utils/distance_utils.dart';

/// Place search, place names and road distance from free OpenStreetMap
/// servers (Photon and OSRM). They are shared test servers without any
/// guarantee: before a real launch, change the hosts here to our own or a paid
/// service. Only positions and typed place names are sent.
class MapService {
  MapService([http.Client? client]) : _client = client ?? http.Client();
  final http.Client _client;

  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// How these servers see the app; OpenStreetMap blocks apps without a name.
  /// Put the real app name here before launch.
  static const clientName = 'bd-marketplace-app';

  static const _searchHost = 'photon.komoot.io';
  static const _routeHost = 'router.project-osrm.org';

  /// Roads are longer than the straight line.
  static const _roadFactor = 1.35;

  /// The route server assumes empty roads.
  static const _trafficFactor = 2.2;

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final res = await _client.get(uri, headers: {
      'User-Agent': clientName
    }).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw http.ClientException('HTTP ${res.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Places in Bangladesh matching [query], the ones around [near] first.
  Future<List<Spot>> search(String query, {LatLng? near}) async {
    final json = await _get(Uri.https(_searchHost, '/api/', {
      'q': query,
      'limit': '12',
      'bbox': '88.0,20.5,92.7,26.7',
      if (near != null) ...{
        'lat': near.latitude.toStringAsFixed(2),
        'lon': near.longitude.toStringAsFixed(2),
      },
    }));
    return spotsFrom(json);
  }

  /// What stands at [at]; null when nothing is known there.
  Future<Spot?> nameOf(LatLng at) async {
    try {
      final json = await _get(Uri.https(_searchHost, '/reverse',
          {'lat': '${at.latitude}', 'lon': '${at.longitude}'}));
      final found = spotsFrom(json).firstOrNull;
      // Keep the exact point, not the centre of the building found.
      return found == null
          ? null
          : Spot(name: found.name, detail: found.detail, at: at);
    } catch (_) {
      return null;
    }
  }

  /// Road distance, or a careful guess when the server cannot be reached.
  Future<TripRoute> route(LatLng from, LatLng to) async {
    try {
      final json = await _get(Uri.https(
          _routeHost,
          '/route/v1/driving/${from.longitude},${from.latitude};'
              '${to.longitude},${to.latitude}',
          {'overview': 'simplified', 'geometries': 'geojson'}));
      final r = (json['routes'] as List).first as Map;
      return TripRoute(
        km: (r['distance'] as num) / 1000,
        minutes: math.max(
            1, ((r['duration'] as num) * _trafficFactor / 60).round()),
        points: [
          for (final p in (r['geometry'] as Map)['coordinates'] as List)
            _point(p as List),
        ],
      );
    } catch (_) {
      final km = roadGuessKm(from, to);
      return TripRoute(
          km: km,
          minutes: math.max(1, (km * 3).round()),
          points: [from, to],
          estimated: true);
    }
  }

  static double straightKm(LatLng a, LatLng b) => DistanceUtils.haversineKm(
      a.latitude, a.longitude, b.latitude, b.longitude);

  static double roadGuessKm(LatLng a, LatLng b) =>
      straightKm(a, b) * _roadFactor;

  static LatLng _point(List p) =>
      LatLng((p[1] as num).toDouble(), (p[0] as num).toDouble());

  /// Reads a Photon answer, leaving out other countries and doubles.
  static List<Spot> spotsFrom(Map<String, dynamic> json) {
    final out = <Spot>[];
    for (final f in json['features'] as List? ?? const []) {
      final p = (f as Map)['properties'] as Map;
      if (p['countrycode'] != 'BD') continue;
      String? text(List<String> keys) {
        for (final k in keys) {
          if (p[k] case final String s when s.trim().isNotEmpty) {
            return Bn.normalize(s.trim());
          }
        }
        return null;
      }

      final parts = <String>{
        ?text(const ['name']),
        ?text(const ['street', 'district', 'locality']),
        ?text(const ['city', 'county']),
        ?text(const ['state']),
      }.toList();
      if (parts.isEmpty) continue;
      final spot = Spot(
        name: parts.first,
        detail: parts.skip(1).take(2).join(', '),
        at: _point((f['geometry'] as Map)['coordinates'] as List),
      );
      // One place is often listed several times, a few steps apart.
      if (!out.any((s) =>
          s.name == spot.name &&
          (s.detail == spot.detail || straightKm(s.at, spot.at) < 0.5))) {
        out.add(spot);
      }
    }
    return out;
  }
}

final mapServiceProvider = Provider<MapService>((ref) => MapService());

/// Route between two points, asked once per pair while on screen.
final routeProvider = FutureProvider.autoDispose
    .family<TripRoute, (LatLng, LatLng)>(
        (ref, ends) => ref.watch(mapServiceProvider).route(ends.$1, ends.$2),
        retry: (_, _) => null);
