import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/map_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_image.dart';

/// Map pictures plus the credit OpenStreetMap asks for.
List<Widget> mapLayers(List<Widget> above) => [
      if (AppImage.networkEnabled)
        TileLayer(
          urlTemplate: MapService.tileUrl,
          userAgentPackageName: MapService.clientName,
          maxNativeZoom: 19,
        ),
      ...above,
      const Align(
        alignment: Alignment.bottomLeft,
        child: ColoredBox(
          color: Color(0xCCFFFFFF),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            child: Text('© OpenStreetMap contributors',
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontSize: 10, color: AppColors.text)),
          ),
        ),
      ),
    ];

/// Still picture of a route: start, end and the road between them.
class RouteMap extends StatelessWidget {
  const RouteMap(
      {super.key, this.from, this.to, this.line = const [], this.height = 200});
  final LatLng? from;
  final LatLng? to;
  final List<LatLng> line;
  final double height;

  static const _dhaka = LatLng(23.7806, 90.4070);

  @override
  Widget build(BuildContext context) {
    final points = [?from, ?to, ...line];
    final spread = points.toSet().length > 1;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.lg),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          // The camera is only placed once, so start over for a new route.
          key: ValueKey((from, to, line.length)),
          options: MapOptions(
            backgroundColor: AppColors.surfaceMuted,
            initialCenter: points.firstOrNull ?? _dhaka,
            initialZoom: points.isEmpty ? 10 : 15,
            initialCameraFit: spread
                ? CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.fromLTRB(36, 48, 36, 28),
                    maxZoom: 16)
                : null,
            interactionOptions:
                const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: mapLayers([
            if (line.length > 1)
              PolylineLayer(polylines: [
                Polyline(
                    points: line, strokeWidth: 5, color: AppColors.primary),
              ]),
            MarkerLayer(markers: [
              if (from != null)
                Marker(
                    point: from!,
                    width: 26,
                    height: 26,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: Icon(Icons.trip_origin_rounded,
                          size: 24, color: AppColors.primaryDark),
                    )),
              if (to != null)
                Marker(
                    point: to!,
                    width: 42,
                    height: 42,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.location_on_rounded,
                        size: 42, color: AppColors.error)),
            ]),
          ]),
        ),
      ),
    );
  }
}
