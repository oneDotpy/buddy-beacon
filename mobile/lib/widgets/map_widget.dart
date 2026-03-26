import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';

// UofT St. George campus
const kUofTCenter = LatLng(43.6629, -79.3957);

class BBMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final LatLng? userLocation;
  final LatLng? buddyLocation;
  final List<LatLng> extraBuddies;
  final bool showLine;
  final MapController? controller;

  const BBMap({
    super.key,
    this.center = kUofTCenter,
    this.zoom = 16,
    this.userLocation,
    this.buddyLocation,
    this.extraBuddies = const [],
    this.showLine = false,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[];

    if (userLocation != null) {
      markers.add(_userMarker(userLocation!));
    }
    if (buddyLocation != null) {
      markers.add(_buddyMarker(buddyLocation!));
    }
    for (final loc in extraBuddies) {
      markers.add(_buddyMarker(loc));
    }

    final polylines = <Polyline>[];
    if (showLine && userLocation != null && buddyLocation != null) {
      polylines.add(Polyline(
        points: [userLocation!, buddyLocation!],
        color: kNavy,
        strokeWidth: 2,
        pattern: StrokePattern.dashed(segments: const [8, 5]),
      ));
    }

    return ColoredBox(
      color: const Color(0xFFD6D9DE),
      child: FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: userLocation ?? center,
        initialZoom: zoom,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'ca.utoronto.buddybeacon',
        ),
        if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
        if (markers.isNotEmpty) MarkerLayer(markers: markers),
      ],
      ),
    );
  }

  static Marker _userMarker(LatLng point) => Marker(
        point: point,
        width: 52,
        height: 52,
        child: _DotMarker(color: const Color(0xFF3B3FB8), bgOpacity: 0.25),
      );

  static Marker _buddyMarker(LatLng point) => Marker(
        point: point,
        width: 52,
        height: 52,
        child: _DotMarker(color: kYellow, bgOpacity: 0.30),
      );
}

class _DotMarker extends StatelessWidget {
  final Color color;
  final double bgOpacity;
  const _DotMarker({required this.color, required this.bgOpacity});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: color.withOpacity(bgOpacity),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
