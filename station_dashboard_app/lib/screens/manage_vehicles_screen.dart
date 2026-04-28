import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/incident_provider.dart';
import '../services/api_service.dart';

class ManageVehiclesScreen extends StatefulWidget {
  const ManageVehiclesScreen({super.key});

  @override
  State<ManageVehiclesScreen> createState() => _ManageVehiclesScreenState();
}

class _ManageVehiclesScreenState extends State<ManageVehiclesScreen> {
  void _showAddVehicleDialog(BuildContext context) {
    final regNoCtrl = TextEditingController();
    final driverCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Add New Vehicle',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(regNoCtrl, 'Vehicle Reg No (e.g. KL-01-FR-001)'),
              const SizedBox(height: 12),
              _buildTextField(driverCtrl, 'Driver Name'),
              const SizedBox(height: 12),
              _buildTextField(passCtrl, 'Login Password', obscureText: true),
              const SizedBox(height: 12),
              const Text('Note: The Vehicle Reg No will be used as the Login Username.', style: TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            onPressed: () async {
              if (regNoCtrl.text.isEmpty || driverCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All fields are required')));
                return;
              }
              Navigator.pop(ctx);
              
              final String vehicleNumber = regNoCtrl.text.trim();
              final String username = vehicleNumber.toLowerCase(); // Use reg no as username
              
              final result = await ApiService.createVehicle(vehicleNumber, driverCtrl.text.trim(), username, passCtrl.text.trim());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(result['success'] == true ? '✅ Vehicle created' : '❌ ${result['message']}'),
                  backgroundColor: result['success'] == true ? const Color(0xFF66BB6A) : const Color(0xFFE53935),
                ));
                context.read<IncidentProvider>().fetchVehicles();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Create', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, String vehicleId, String vehicleNumber, String currentDriver) {
    final driverCtrl = TextEditingController(text: currentDriver);
    final passCtrl = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Edit Vehicle\n$vehicleNumber',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Update driver name or reset password.', style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 16),
            _buildTextField(driverCtrl, 'Driver Name'),
            const SizedBox(height: 12),
            _buildTextField(passCtrl, 'New Password (Optional)', obscureText: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel', style: TextStyle(color: Colors.white38))),
          ElevatedButton(
            onPressed: () async {
              final newDriver = driverCtrl.text.trim();
              final newPass = passCtrl.text.trim();
              if (newDriver.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Driver Name cannot be empty')));
                return;
              }
              Navigator.pop(ctx);
              final result = await ApiService.updateVehicle(vehicleId, driverName: newDriver, password: newPass);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(result['success'] == true ? '✅ Vehicle updated' : '❌ Failed to update vehicle'),
                  backgroundColor: result['success'] == true ? const Color(0xFF66BB6A) : const Color(0xFFE53935),
                ));
                context.read<IncidentProvider>().fetchVehicles();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            child: const Text('Update', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String hint, {bool obscureText = false}) {
    return TextField(
      controller: ctrl,
      obscureText: obscureText,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<IncidentProvider>(
      builder: (context, provider, _) {
        final vehicles = provider.vehicles;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Text('Manage Vehicles',
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _showAddVehicleDialog(context),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Vehicle'),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFF66BB6A)),
                  ),
                  TextButton.icon(
                    onPressed: provider.fetchVehicles,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    style: TextButton.styleFrom(foregroundColor: Colors.white54),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10, height: 1),
            Expanded(
              child: vehicles.isEmpty
                  ? const Center(child: Text('No vehicles found', style: TextStyle(color: Colors.white38, fontSize: 15)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      itemCount: vehicles.length,
                      itemBuilder: (context, index) {
                        final v = vehicles[index];
                        final isBusy = v['status'] == 'BUSY';
                        final statusColor = isBusy ? const Color(0xFFE53935) : const Color(0xFF66BB6A);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white.withOpacity(0.07)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                                child: Icon(Icons.directions_car, color: statusColor, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(v['vehicleNumber'] ?? '-',
                                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 3),
                                    Text('Driver: ${v['driverName'] ?? '-'}',
                                        style: const TextStyle(color: Colors.white54, fontSize: 13)),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
                                      child: Text(isBusy ? 'BUSY' : 'AVAILABLE',
                                          style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => _showEditDialog(context, v['_id'], v['vehicleNumber'] ?? 'Vehicle', v['driverName'] ?? ''),
                                icon: const Icon(Icons.edit, color: Colors.white38, size: 20),
                                tooltip: 'Edit Vehicle',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
