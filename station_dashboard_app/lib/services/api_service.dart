import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('station_token');
  }

  static Future<String?> _getStationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('station_id');
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// POST /api/auth/station-login
  static Future<Map<String, dynamic>> stationLogin(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/station-login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    return jsonDecode(response.body);
  }

  /// GET /api/incidents/:stationId
  static Future<List<dynamic>> getIncidents({String? status}) async {
    final stationId = await _getStationId();
    final headers = await _authHeaders();
    final uri = Uri.parse(
      '$baseUrl/incidents/$stationId${status != null ? '?status=$status' : ''}',
    );
    final response = await http.get(uri, headers: headers);
    final data = jsonDecode(response.body);
    if (data['success'] == true) return data['data'] as List;
    return [];
  }

  /// GET /api/vehicles/:stationId
  static Future<List<dynamic>> getVehicles() async {
    final stationId = await _getStationId();
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/vehicles/$stationId'),
      headers: headers,
    );
    final data = jsonDecode(response.body);
    if (data['success'] == true) return data['data'] as List;
    return [];
  }

  /// POST /api/assign-vehicle
  static Future<Map<String, dynamic>> assignVehicle(String incidentId, String vehicleId) async {
    final headers = await _authHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/assign-vehicle'),
      headers: headers,
      body: jsonEncode({'incidentId': incidentId, 'vehicleId': vehicleId}),
    );
    return jsonDecode(response.body);
  }

  /// PUT /api/vehicles/:vehicleId
  static Future<Map<String, dynamic>> updateVehicle(
      String vehicleId, {String? driverName, String? password}) async {
    final headers = await _authHeaders();
    final body = <String, dynamic>{};
    if (driverName != null && driverName.isNotEmpty) body['driverName'] = driverName;
    if (password != null && password.isNotEmpty) body['password'] = password;

    final response = await http.put(
      Uri.parse('$baseUrl/vehicles/$vehicleId'),
      headers: headers,
      body: jsonEncode(body),
    );
    return jsonDecode(response.body);
  }

  /// POST /api/vehicles
  static Future<Map<String, dynamic>> createVehicle(
      String vehicleNumber, String driverName, String username, String password) async {
    final headers = await _authHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/vehicles'),
      headers: headers,
      body: jsonEncode({
        'vehicleNumber': vehicleNumber,
        'driverName': driverName,
        'username': username,
        'password': password
      }),
    );
    return jsonDecode(response.body);
  }

  /// PUT /api/auth/station/location
  static Future<Map<String, dynamic>> updateStationLocation(double lat, double lng) async {
    final headers = await _authHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/auth/station/location'),
      headers: headers,
      body: jsonEncode({'latitude': lat, 'longitude': lng}),
    );
    return jsonDecode(response.body);
  }
}
