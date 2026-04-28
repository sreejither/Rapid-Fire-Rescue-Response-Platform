import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/incident_provider.dart';
import '../services/socket_service.dart';
import '../widgets/incident_card.dart';
import '../widgets/map_view.dart';
import 'incident_detail_screen.dart';
import 'manage_vehicles_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab = 0;
  String _stationName = 'Station';
  double _stationLat = 0.0;
  double _stationLng = 0.0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _loadLocationFromPrefs(prefs);

    await SocketService.connect();
    if (mounted) {
      context.read<IncidentProvider>().initialize();
    }
  }

  void _loadLocationFromPrefs(SharedPreferences prefs) {
    setState(() {
      _stationName = prefs.getString('station_name') ?? 'Station';
      _stationLat = prefs.getDouble('station_lat') ?? 0.0;
      _stationLng = prefs.getDouble('station_lng') ?? 0.0;
    });
  }

  Future<void> _refreshLocation() async {
    final prefs = await SharedPreferences.getInstance();
    _loadLocationFromPrefs(prefs);
  }

  Future<void> _signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('station_token');
    await prefs.remove('station_id');
    await prefs.remove('station_name');
    SocketService.disconnect();
    if (mounted) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 720;
        return Scaffold(
          backgroundColor: const Color(0xFF0F0F13),
          body: SafeArea(
            child: isWide
                ? _buildWideLayout(context)
                : _buildNarrowLayout(context),
          ),
        );
      },
    );
  }

  // ── WIDE (Laptop/Tablet) — Side panel + main area ──────────────────────────
  Widget _buildWideLayout(BuildContext context) {
    return Row(
      children: [
        // Side nav
        Container(
          width: 240,
          color: const Color(0xFF13131A),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  const Icon(Icons.fire_truck, color: Color(0xFFE53935), size: 26),
                  const SizedBox(width: 10),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Fire Station',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w800)),
                    Text(_stationName,
                        style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  ]),
                ]),
              ),
              const Divider(color: Colors.white12, height: 1),
              const SizedBox(height: 12),
              _navItem(Icons.dashboard, 'Dashboard', 0),
              _navItem(Icons.history, 'History', 1),
              _navItem(Icons.directions_car, 'Vehicles', 2),
              _navItem(Icons.settings, 'Settings', 3),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout, color: Colors.white38, size: 18),
                  label: const Text('Sign Out',
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _buildMainContent(isWide: true),
        ),
      ],
    );
  }

  Widget _buildMainContent({required bool isWide}) {
    switch (_selectedTab) {
      case 1:
        return const HistoryScreen();
      case 2:
        return const ManageVehiclesScreen();
      case 3:
        return SettingsScreen(
          initialLat: _stationLat,
          initialLng: _stationLng,
          onLocationUpdated: _refreshLocation,
        );
      case 0:
      default:
        if (!isWide) return _buildIncidentPanel(context, isWide: false);
        return Row(
          children: [
            // Left: Incident List
            SizedBox(
              width: 400,
              child: _buildIncidentPanel(context, isWide: true),
            ),
            const VerticalDivider(color: Colors.white10, width: 1),
            // Right: Map View
            Expanded(
              child: Consumer<IncidentProvider>(
                builder: (context, provider, _) => MapView(
                  // Filter out RESOLVED incidents from the live map
                  incidents: provider.incidents.where((i) => i['status'] != 'RESOLVED').toList(),
                  stationLat: _stationLat,
                  stationLng: _stationLng,
                  onIncidentTap: (incident) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: context.read<IncidentProvider>(),
                          child: IncidentDetailScreen(incident: incident),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
    }
  }

  // ── NARROW (Mobile) — Bottom tab navigation ─────────────────────────────────
  Widget _buildNarrowLayout(BuildContext context) {
    return Column(
      children: [
        // App bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: const Color(0xFF13131A),
          child: Row(
            children: [
              const Icon(Icons.fire_truck, color: Color(0xFFE53935), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_stationName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
              ),
              IconButton(
                  onPressed: _signOut,
                  icon: Icon(Icons.logout, color: Colors.white.withOpacity(0.4), size: 20)),
            ],
          ),
        ),
        Expanded(
          child: _buildMainContent(isWide: false),
        ),
        // Bottom nav
        Container(
          color: const Color(0xFF13131A),
          child: Row(
            children: [
              _bottomNavItem(Icons.dashboard, 'Live', 0),
              _bottomNavItem(Icons.history, 'History', 1),
              _bottomNavItem(Icons.directions_car, 'Vehicles', 2),
              _bottomNavItem(Icons.settings, 'Settings', 3),
            ],
          ),
        ),
      ],
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE53935).withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? const Color(0xFFE53935) : Colors.white38, size: 20),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: selected ? Colors.white : Colors.white38,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavItem(IconData icon, String label, int index) {
    final selected = _selectedTab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  color: selected ? const Color(0xFFE53935) : Colors.white38, size: 22),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: selected ? const Color(0xFFE53935) : Colors.white38,
                      fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncidentPanel(BuildContext context, {required bool isWide}) {
    return Consumer<IncidentProvider>(
      builder: (context, provider, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  _statChip('NEW', provider.newCount, const Color(0xFFE53935)),
                  const SizedBox(width: 10),
                  _statChip('ACTIVE', provider.activeCount, const Color(0xFFFFB300)),
                  const SizedBox(width: 10),
                  _statChip('TOTAL', provider.incidents.length, Colors.white54),
                  const Spacer(),
                  IconButton(
                    onPressed: provider.fetchIncidents,
                    icon: const Icon(Icons.refresh, color: Colors.white54, size: 20),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 1),

            // Incident list
            Expanded(
              child: provider.loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
                  : provider.incidents.where((i) => i['status'] != 'RESOLVED').isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_outline,
                                  color: Colors.white.withOpacity(0.15), size: 60),
                              const SizedBox(height: 12),
                              Text('No active incidents',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.3), fontSize: 16)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: provider.fetchIncidents,
                          color: const Color(0xFFE53935),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: provider.incidents.where((i) => i['status'] != 'RESOLVED').length,
                            itemBuilder: (context, index) {
                              final activeIncidents = provider.incidents.where((i) => i['status'] != 'RESOLVED').toList();
                              final incident = activeIncidents[index];
                              return IncidentCard(
                                incident: incident,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChangeNotifierProvider.value(
                                        value: context.read<IncidentProvider>(),
                                        child: IncidentDetailScreen(incident: incident),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _statChip(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count',
              style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color.withOpacity(0.7), fontSize: 11)),
        ],
      ),
    );
  }
}
