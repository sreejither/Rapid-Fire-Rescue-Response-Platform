import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/socket_service.dart';
import '../services/sound_service.dart';

class IncidentProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _incidents = [];
  List<Map<String, dynamic>> _vehicles = [];
  bool _loading = false;
  String? _error;

  List<Map<String, dynamic>> get incidents => _incidents;
  List<Map<String, dynamic>> get vehicles => _vehicles;
  bool get loading => _loading;
  String? get error => _error;

  int get newCount => _incidents.where((i) => i['status'] == 'NEW').length;
  int get activeCount =>
      _incidents.where((i) => ['ASSIGNED', 'ON_THE_WAY', 'REACHED'].contains(i['status'])).length;

  /// Load all incidents and vehicles, then start socket listener
  Future<void> initialize() async {
    await fetchIncidents();
    await fetchVehicles();
    _listenToSocket();
  }

  Future<void> fetchIncidents() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await ApiService.getIncidents();
      _incidents = data.cast<Map<String, dynamic>>();
    } catch (e) {
      _error = 'Failed to load incidents';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchVehicles() async {
    try {
      final data = await ApiService.getVehicles();
      _vehicles = data.cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load vehicles: $e');
    }
  }

  void _listenToSocket() {
    // New incident from server
    SocketService.on('new-incident', (data) {
      final incident = Map<String, dynamic>.from(data['incident']);
      _incidents.insert(0, incident);
      SoundService.playAlertSound();
      notifyListeners();
    });

    // Status update from vehicle
    SocketService.on('status-updated', (data) {
      final incidentId = data['incidentId'];
      final newStatus = data['status'];
      final index = _incidents.indexWhere((i) => i['_id'] == incidentId);
      if (index != -1) {
        _incidents[index] = {..._incidents[index], 'status': newStatus};
        if (newStatus == 'RESOLVED') {
          fetchVehicles(); // refresh vehicle availability
        }
        notifyListeners();
      }
    });
  }

  Future<bool> assignVehicle(String incidentId, String vehicleId) async {
    try {
      final result = await ApiService.assignVehicle(incidentId, vehicleId);
      if (result['success'] == true) {
        // Update incident locally
        final idx = _incidents.indexWhere((i) => i['_id'] == incidentId);
        if (idx != -1) {
          _incidents[idx] = {..._incidents[idx], 'status': 'ASSIGNED'};
          notifyListeners();
        }
        await fetchVehicles(); // refresh vehicle list
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  @override
  void dispose() {
    SocketService.off('new-incident');
    SocketService.off('status-updated');
    SoundService.dispose();
    super.dispose();
  }
}
