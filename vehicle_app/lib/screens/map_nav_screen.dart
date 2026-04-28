import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/mapbox_service.dart';

class MapNavScreen extends StatefulWidget {
  final double incidentLat;
  final double incidentLng;
  final String incidentId;
  final String currentStatus;
  final Future<void> Function(String) onStatusUpdate;

  const MapNavScreen({
    super.key,
    required this.incidentLat,
    required this.incidentLng,
    required this.incidentId,
    required this.currentStatus,
    required this.onStatusUpdate,
  });

  @override
  State<MapNavScreen> createState() => _MapNavScreenState();
}

class _MapNavScreenState extends State<MapNavScreen> {
  final MapController _mapController = MapController();
  Position? _vehiclePosition;
  Timer? _locationTimer;
  bool _routeLoaded = false;
  double? _distanceKm;
  double? _durationMin;
  bool _updatingStatus = false;
  late String _currentStatus;
  List<LatLng> _polylinePoints = [];

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.currentStatus;
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _startLocationUpdates() async {
    // Get initial position
    final pos = await LocationPermissionHelper.getPosition();
    if (pos != null) {
      if (mounted) {
        setState(() => _vehiclePosition = pos);
        await _loadRoute(pos);
        _fitBounds();
      }
    }

    // Update every 10 seconds
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      final newPos = await LocationPermissionHelper.getPosition();
      if (newPos != null && mounted) {
        final double dist = _vehiclePosition != null 
            ? Geolocator.distanceBetween(
                _vehiclePosition!.latitude, _vehiclePosition!.longitude,
                newPos.latitude, newPos.longitude,
              )
            : 100.0;
        
        setState(() => _vehiclePosition = newPos);
        
        // Recalculate route if significantly moved (>50m)
        if (dist > 50) {
          await _loadRoute(newPos);
        }
      }
    });
  }

  void _fitBounds() {
    if (_vehiclePosition == null) return;
    final bounds = LatLngBounds.fromPoints([
      LatLng(_vehiclePosition!.latitude, _vehiclePosition!.longitude),
      LatLng(widget.incidentLat, widget.incidentLng),
    ]);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(70),
      ),
    );
  }

  Future<void> _loadRoute(Position from) async {
    final route = await MapboxService.getRoute(
      srcLat: from.latitude,
      srcLng: from.longitude,
      dstLat: widget.incidentLat,
      dstLng: widget.incidentLng,
    );

    if (route != null && mounted) {
      setState(() {
        _distanceKm = route['distanceKm'];
        _durationMin = route['durationMin'];
        _polylinePoints = (route['coordinates'] as List)
            .map((c) => LatLng(c[1] as double, c[0] as double))
            .toList();
        _routeLoaded = true;
      });
    }
  }

  Future<void> _handleStatusUpdate(String status) async {
    setState(() => _updatingStatus = true);
    await widget.onStatusUpdate(status);
    if (mounted) {
      setState(() {
        _currentStatus = status;
        _updatingStatus = false;
      });
      if (status == 'RESOLVED') {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      body: Stack(
        children: [
          // OpenStreetMap Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(widget.incidentLat, widget.incidentLng),
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
                userAgentPackageName: 'com.example.vehicle_app',
              ),
              if (_polylinePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _polylinePoints,
                      color: const Color(0xFF9C27B0),
                      strokeWidth: 5.0,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Incident marker
                  Marker(
                    point: LatLng(widget.incidentLat, widget.incidentLng),
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 40),
                  ),
                  // Vehicle marker
                  if (_vehiclePosition != null)
                    Marker(
                      point: LatLng(_vehiclePosition!.latitude, _vehiclePosition!.longitude),
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.navigation, color: Color(0xFF29B6F6), size: 30),
                    ),
                ],
              ),
            ],
          ),

          // Back button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A22).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
              ),
            ),
          ),

          // Top info overlay — Distance & ETA
          if (_distanceKm != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 70,
              right: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A22).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFFF6D00).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.route, color: Color(0xFFFF6D00), size: 20),
                    const SizedBox(width: 10),
                    Text(
                      MapboxService.formatDistance(_distanceKm!),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.access_time,
                        color: Color(0xFF29B6F6), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      MapboxService.formatEta(_durationMin!),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),

          // Bottom status buttons
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).padding.bottom + 20),
              decoration: BoxDecoration(
                color: const Color(0xFF13131A).withOpacity(0.97),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: _buildStatusButtons(),
            ),
          ),

          // Loading overlay
          if (!_routeLoaded)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: Color(0xFFFF6D00), strokeWidth: 2)),
                      SizedBox(width: 10),
                      Text('Calculating route...',
                          style: TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusButtons() {
    Map<String, dynamic>? nextAction;
    switch (_currentStatus) {
      case 'ASSIGNED':
        nextAction = {
          'label': 'On The Way',
          'status': 'ON_THE_WAY',
          'color': const Color(0xFF29B6F6),
          'icon': Icons.directions_car,
        };
        break;
      case 'ON_THE_WAY':
        nextAction = {
          'label': 'Reached Location',
          'status': 'REACHED',
          'color': const Color(0xFFAB47BC),
          'icon': Icons.location_on,
        };
        break;
      case 'REACHED':
        nextAction = {
          'label': 'Mark Resolved',
          'status': 'RESOLVED',
          'color': const Color(0xFF66BB6A),
          'icon': Icons.check_circle,
        };
        break;
      default:
        break;
    }

    if (nextAction == null) {
      return const Center(
        child: Text('Mission Complete ✓',
            style: TextStyle(
                color: Color(0xFF66BB6A),
                fontSize: 16,
                fontWeight: FontWeight.w700)),
      );
    }

    final color = nextAction['color'] as Color;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: _updatingStatus
            ? null
            : () => _handleStatusUpdate(nextAction!['status']),
        icon: _updatingStatus
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2))
            : Icon(nextAction['icon'] as IconData, size: 22),
        label: Text(
          _updatingStatus ? 'Updating...' : nextAction['label'],
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}

class LocationPermissionHelper {
  static Future<Position?> getPosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
    } catch (_) {
      return null;
    }
  }
}
