import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// An OpenStreetMap widget that displays a list of incident markers
/// with color-coded icons (🔴 NEW | 🟡 ASSIGNED/ACTIVE | 🟢 RESOLVED)
class MapView extends StatefulWidget {
  final List<Map<String, dynamic>> incidents;
  final double stationLat;
  final double stationLng;
  final void Function(Map<String, dynamic> incident)? onIncidentTap;

  const MapView({
    super.key,
    required this.incidents,
    required this.stationLat,
    required this.stationLng,
    this.onIncidentTap,
  });

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(widget.stationLat, widget.stationLng),
        initialZoom: 13,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.fireincident.station_dashboard',
        ),
        MarkerLayer(
          markers: [
            // Station marker
            Marker(
              point: LatLng(widget.stationLat, widget.stationLng),
              width: 50,
              height: 50,
              alignment: Alignment.center,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF29B6F6).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF29B6F6), width: 2),
                ),
                child: const Icon(Icons.home_filled, color: Colors.white, size: 28),
              ),
            ),
            // Incident markers
            for (var incident in widget.incidents)
              if (_isValid(incident))
                Marker(
                  point: LatLng(
                    (incident['latitude'] as num).toDouble(),
                    (incident['longitude'] as num).toDouble(),
                  ),
                  width: 50,
                  height: 50,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => widget.onIncidentTap?.call(incident),
                    child: _buildMarkerIcon(incident['status']),
                  ),
                ),
          ],
        ),
      ],
    );
  }

  bool _isValid(Map<String, dynamic> incident) {
    final lat = (incident['latitude'] as num?)?.toDouble() ?? 0.0;
    final lng = (incident['longitude'] as num?)?.toDouble() ?? 0.0;
    return lat != 0.0 && lng != 0.0;
  }

  Widget _buildMarkerIcon(String? status) {
    final color = _colorForStatus(status);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: const Icon(
            Icons.local_fire_department,
            color: Colors.white,
            size: 20,
          ),
        ),
        Container(
          width: 2,
          height: 10,
          color: color,
        ),
      ],
    );
  }

  Color _colorForStatus(String? status) {
    return switch (status) {
      'NEW'       => const Color(0xFFE53935),
      'ASSIGNED'  => const Color(0xFFFFB300),
      'ON_THE_WAY'=> const Color(0xFF29B6F6),
      'REACHED'   => const Color(0xFFAB47BC),
      'RESOLVED'  => const Color(0xFF66BB6A),
      _           => Colors.white,
    };
  }
}
