import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/incident_provider.dart';

class IncidentDetailScreen extends StatefulWidget {
  final Map<String, dynamic> incident;
  const IncidentDetailScreen({super.key, required this.incident});

  @override
  State<IncidentDetailScreen> createState() => _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends State<IncidentDetailScreen> {
  String? _selectedVehicleId;
  bool _assigning = false;
  late Map<String, dynamic> _incident;

  @override
  void initState() {
    super.initState();
    _incident = Map.from(widget.incident);
  }

  Color get _statusColor {
    switch (_incident['status']) {
      case 'NEW': return const Color(0xFFE53935);
      case 'ASSIGNED': return const Color(0xFFFFB300);
      case 'ON_THE_WAY': return const Color(0xFF29B6F6);
      case 'REACHED': return const Color(0xFFAB47BC);
      case 'RESOLVED': return const Color(0xFF66BB6A);
      default: return Colors.white38;
    }
  }

  Future<void> _assignVehicle() async {
    if (_selectedVehicleId == null) return;
    setState(() => _assigning = true);
    final provider = context.read<IncidentProvider>();
    final success = await provider.assignVehicle(_incident['_id'], _selectedVehicleId!);
    if (mounted) {
      if (success) {
        setState(() {
          _incident = {..._incident, 'status': 'ASSIGNED'};
          _assigning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vehicle assigned successfully!'),
            backgroundColor: Color(0xFF66BB6A),
          ),
        );
      } else {
        setState(() => _assigning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to assign vehicle'),
            backgroundColor: Color(0xFFE53935),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncidentProvider>();
    final availableVehicles =
        provider.vehicles.where((v) => v['status'] == 'AVAILABLE').toList();
    final status = _incident['status'] ?? 'NEW';
    final canAssign = status == 'NEW';

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        backgroundColor: const Color(0xFF13131A),
        foregroundColor: Colors.white,
        title: const Text('Incident Details',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _statusColor.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, color: _statusColor, size: 10),
                  const SizedBox(width: 8),
                  Text(status,
                      style: TextStyle(
                          color: _statusColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _infoSection('Location', [
              _infoRow(Icons.location_on, 'Latitude',
                  (_incident['latitude'] as num?)?.toStringAsFixed(6) ?? '-'),
              _infoRow(Icons.location_on_outlined, 'Longitude',
                  (_incident['longitude'] as num?)?.toStringAsFixed(6) ?? '-'),
            ]),
            const SizedBox(height: 16),

            _infoSection('Incident Info', [
              _infoRow(Icons.tag, 'Incident ID',
                  '${(_incident['_id'] ?? '').toString().substring(0, 8)}...'),
              _infoRow(Icons.person, 'Reported by', _incident['userId'] ?? '-'),
              _infoRow(Icons.access_time, 'Time', _incident['createdAt'] ?? '-'),
            ]),
            const SizedBox(height: 16),

            // Assign vehicle section
            if (canAssign) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A22),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Assign Vehicle',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    if (availableVehicles.isEmpty)
                      const Text('No vehicles available',
                          style: TextStyle(color: Colors.white38, fontSize: 14))
                    else ...[
                      DropdownButtonFormField<String>(
                        initialValue: _selectedVehicleId,
                        dropdownColor: const Color(0xFF1E1E2A),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                          hintText: 'Select a vehicle',
                          hintStyle: const TextStyle(color: Colors.white38),
                        ),
                        items: availableVehicles.map<DropdownMenuItem<String>>((v) {
                          return DropdownMenuItem(
                            value: v['_id'],
                            child: Text(
                                '${v['vehicleNumber']} — ${v['driverName']}'),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setState(() => _selectedVehicleId = val),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed:
                              (_selectedVehicleId == null || _assigning) ? null : _assignVehicle,
                          icon: _assigning
                              ? const SizedBox(
                                  width: 18, height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.send),
                          label: Text(_assigning ? 'Assigning...' : 'Assign Vehicle'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A22),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Assigned Vehicle',
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 10),
                    if (_incident['assignedVehicleId'] != null) ...[
                      _infoRow(Icons.directions_car, 'Vehicle',
                          _incident['assignedVehicleId']['vehicleNumber'] ?? '-'),
                      _infoRow(Icons.person, 'Driver',
                          _incident['assignedVehicleId']['driverName'] ?? '-'),
                    ] else
                      const Text('Vehicle info not available',
                          style: TextStyle(color: Colors.white38)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoSection(String title, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...rows,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: Colors.white38, size: 16),
          const SizedBox(width: 10),
          Text('$label: ', style: const TextStyle(color: Colors.white38, fontSize: 13)),
          Expanded(
              child: Text(value,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
