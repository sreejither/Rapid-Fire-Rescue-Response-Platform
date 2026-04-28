import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';
import '../services/mapbox_service.dart';
import 'map_nav_screen.dart';
import 'login_screen.dart';

class MissionScreen extends StatefulWidget {
  const MissionScreen({super.key});

  @override
  State<MissionScreen> createState() => _MissionScreenState();
}

class _MissionScreenState extends State<MissionScreen> {
  Map<String, dynamic>? _incident;
  bool _loading = true;
  bool _updatingStatus = false;
  String _driverName = '';
  String _vehicleNumber = '';
  String _stationName = '';
  double? _distanceKm;
  double? _durationMin;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _driverName = prefs.getString('driver_name') ?? 'Driver';
      _vehicleNumber = prefs.getString('vehicle_number') ?? '';
      _stationName = prefs.getString('station_name') ?? '';
    });

    await SocketService.connect();
    _listenSocket();
    await _fetchMission();
  }

  void _listenSocket() {
    // Assigned a new mission
    SocketService.on('vehicle-assigned', (data) async {
      final incident = Map<String, dynamic>.from(data['incident']);
      setState(() { _incident = incident; _loading = false; });
      await _fetchRouteInfo(incident);
    });

    // Password changed — force logout
    SocketService.on('password-changed', (_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('vehicle_token');
      await prefs.remove('vehicle_id');
      SocketService.disconnect();
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A22),
            title: const Text('Password Changed',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            content: const Text(
                'Your password has been reset by the station. Please log in again.',
                style: TextStyle(color: Colors.white60)),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6D00)),
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.pushReplacement(
                      context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                },
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    });
  }

  Future<void> _fetchMission() async {
    setState(() => _loading = true);
    try {
      final mission = await ApiService.getActiveMission();
      setState(() { _incident = mission; _loading = false; });
      if (mission != null) await _fetchRouteInfo(mission);
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchRouteInfo(Map<String, dynamic> incident) async {
    final prefs = await SharedPreferences.getInstance();
    // In a real app, get vehicle's current location here
    // For now using station coords as proxy
    final stationLat = prefs.getDouble('station_lat') ?? incident['latitude'];
    final stationLng = prefs.getDouble('station_lng') ?? incident['longitude'];

    final route = await MapboxService.getRoute(
      srcLat: stationLat,
      srcLng: stationLng,
      dstLat: (incident['latitude'] as num).toDouble(),
      dstLng: (incident['longitude'] as num).toDouble(),
    );

    if (route != null && mounted) {
      setState(() {
        _distanceKm = route['distanceKm'];
        _durationMin = route['durationMin'];
      });
    }
  }

  Future<void> _updateStatus(String status) async {
    if (_incident == null) return;
    setState(() => _updatingStatus = true);

    final result = await ApiService.updateStatus(_incident!['_id'], status);
    if (mounted) {
      if (result['success'] == true) {
        setState(() {
          _incident = {..._incident!, 'status': status};
          _updatingStatus = false;
        });
        if (status == 'RESOLVED') {
          // Mission complete — clear and refresh
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) setState(() { _incident = null; _distanceKm = null; _durationMin = null; });
          });
        }
      } else {
        setState(() => _updatingStatus = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(result['message'] ?? 'Update failed'),
            backgroundColor: const Color(0xFFE53935),
          ));
        }
      }
    }
  }

  Future<void> _signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('vehicle_token');
    await prefs.remove('vehicle_id');
    SocketService.disconnect();
    if (mounted) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: Color(0xFFFF6D00)))
                  : _incident == null
                      ? _buildNoMission()
                      : _buildMissionContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      color: const Color(0xFF13131A),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFF6D00).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.directions_car,
                color: Color(0xFFFF6D00), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_driverName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                Text('$_vehicleNumber · $_stationName',
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            onPressed: _fetchMission,
            icon: const Icon(Icons.refresh, color: Colors.white38, size: 20),
          ),
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.white38, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMission() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFF6D00).withOpacity(0.08),
            ),
            child: const Icon(Icons.check_circle_outline,
                color: Color(0xFFFF6D00), size: 46),
          ),
          const SizedBox(height: 20),
          const Text('No Active Mission',
              style: TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Waiting for assignment from station',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 14)),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF66BB6A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF66BB6A).withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF66BB6A),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('AVAILABLE', 
                    style: TextStyle(color: Color(0xFF66BB6A),
                        fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMissionContent() {
    final incident = _incident!;
    final status = incident['status'] ?? 'ASSIGNED';
    final lat = (incident['latitude'] as num).toDouble();
    final lng = (incident['longitude'] as num).toDouble();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status banner
          _StatusBanner(status: status),
          const SizedBox(height: 16),

          // Distance & ETA card
          if (_distanceKm != null) ...[
            // Distance card only (removed ETA)
            _InfoCard(
              children: [
                _MetricTile(
                  icon: Icons.route,
                  color: const Color(0xFFFF6D00),
                  label: 'Distance',
                  value: MapboxService.formatDistance(_distanceKm!),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Incident type display
            if (incident['type'] != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      incident['type'],
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
          ],

          // Location card
          _InfoCard(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Incident Location',
                        style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text('${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                        style: const TextStyle(color: Colors.white, fontSize: 15,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              // Navigate button
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MapNavScreen(
                      incidentLat: lat,
                      incidentLng: lng,
                      incidentId: incident['_id'],
                      currentStatus: status,
                      onStatusUpdate: _updateStatus,
                    ),
                  ),
                ),
                icon: const Icon(Icons.map, size: 16),
                label: const Text('Navigate'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6D00),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Status action buttons
          const Text('Update Status',
              style: TextStyle(
                  color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _StatusButtonRow(
            currentStatus: status,
            loading: _updatingStatus,
            onStatusChange: _updateStatus,
          ),
        ],
      ),
    );
  }
}

// ── Reusable Widgets ──────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final String status;
  const _StatusBanner({required this.status});

  Color get color {
    switch (status) {
      case 'ASSIGNED': return const Color(0xFFFFB300);
      case 'ON_THE_WAY': return const Color(0xFF29B6F6);
      case 'REACHED': return const Color(0xFFAB47BC);
      case 'RESOLVED': return const Color(0xFF66BB6A);
      default: return const Color(0xFFFF6D00);
    }
  }

  IconData get icon {
    switch (status) {
      case 'ASSIGNED': return Icons.assignment;
      case 'ON_THE_WAY': return Icons.directions_car;
      case 'REACHED': return Icons.location_on;
      case 'RESOLVED': return Icons.check_circle;
      default: return Icons.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Current Status',
              style: TextStyle(color: Colors.white38, fontSize: 11)),
          Text(status, style: TextStyle(
              color: color, fontSize: 17, fontWeight: FontWeight.w800)),
        ]),
      ]),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: children,
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _MetricTile(
      {required this.icon,
      required this.color,
      required this.label,
      required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 11)),
        ],
      ),
    );
  }
}

class _StatusButtonRow extends StatelessWidget {
  final String currentStatus;
  final bool loading;
  final Future<void> Function(String) onStatusChange;

  const _StatusButtonRow({
    required this.currentStatus,
    required this.loading,
    required this.onStatusChange,
  });

  // Returns the next valid status action
  List<Map<String, dynamic>> get _actions {
    switch (currentStatus) {
      case 'ASSIGNED':
        return [
          {'label': 'On The Way', 'status': 'ON_THE_WAY',
           'color': const Color(0xFF29B6F6), 'icon': Icons.directions_car},
        ];
      case 'ON_THE_WAY':
        return [
          {'label': 'Reached', 'status': 'REACHED',
           'color': const Color(0xFFAB47BC), 'icon': Icons.location_on},
        ];
      case 'REACHED':
        return [
          {'label': 'Mark Resolved', 'status': 'RESOLVED',
           'color': const Color(0xFF66BB6A), 'icon': Icons.check_circle},
        ];
      case 'RESOLVED':
        return [];
      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_actions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF66BB6A).withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Color(0xFF66BB6A), size: 20),
            SizedBox(width: 10),
            Text('Mission Completed', 
                style: TextStyle(color: Color(0xFF66BB6A),
                    fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }

    return Column(
      children: _actions.map((action) {
        final color = action['color'] as Color;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton.icon(
              onPressed: loading ? null : () => onStatusChange(action['status']),
              icon: loading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Icon(action['icon'] as IconData, size: 22),
              label: Text(
                loading ? 'Updating...' : action['label'],
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
