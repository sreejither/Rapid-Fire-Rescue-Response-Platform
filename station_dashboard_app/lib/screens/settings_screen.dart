import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  final VoidCallback onLocationUpdated;

  const SettingsScreen({
    super.key,
    required this.initialLat,
    required this.initialLng,
    required this.onLocationUpdated,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late LatLng _selectedLocation;
  final MapController _mapController = MapController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedLocation = LatLng(widget.initialLat, widget.initialLng);
  }

  Future<void> _saveLocation() async {
    setState(() => _isLoading = true);
    final result = await ApiService.updateStationLocation(
      _selectedLocation.latitude,
      _selectedLocation.longitude,
    );
    setState(() => _isLoading = false);

    if (mounted) {
      if (result['success'] == true) {
        // Update local preferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setDouble('station_lat', _selectedLocation.latitude);
        await prefs.setDouble('station_lng', _selectedLocation.longitude);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Station location updated successfully!'),
            backgroundColor: Color(0xFF66BB6A),
          ),
        );
        widget.onLocationUpdated(); // Trigger refresh in parent
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to update location: ${result['message']}'),
            backgroundColor: const Color(0xFFE53935),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              const Text('Station Settings',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _saveLocation,
                icon: _isLoading
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save, size: 16),
                label: const Text('Save Location'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE53935),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Tap anywhere on the map to pinpoint your exact station location. This ensures SOS alerts are routed to you accurately.',
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withOpacity(0.1)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _selectedLocation,
                  initialZoom: 15,
                  onTap: (tapPosition, point) {
                    setState(() {
                      _selectedLocation = point;
                    });
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.fireincident.station_dashboard',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation,
                        width: 50,
                        height: 50,
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.location_on, color: Color(0xFFE53935), size: 40),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
