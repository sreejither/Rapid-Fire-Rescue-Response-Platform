import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/foundation.dart';

class ApiService {
  static const String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('vehicle_token');
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// POST /api/auth/vehicle-login
  static Future<Map<String, dynamic>> vehicleLogin(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/vehicle-login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    return jsonDecode(response.body);
  }

  /// GET /api/vehicle/active-mission
  static Future<Map<String, dynamic>?> getActiveMission() async {
    final headers = await _authHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/vehicle/active-mission'),
      headers: headers,
    );
    final data = jsonDecode(response.body);
    if (data['success'] == true) return data['data'];
    return null;
  }

  /// POST /api/update-status
  static Future<Map<String, dynamic>> updateStatus(String incidentId, String status, {String? resolutionNotes}) async {
    final headers = await _authHeaders();
    final body = {
      'incidentId': incidentId,
      'status': status,
    };
    if (resolutionNotes != null) {
      body['resolutionNotes'] = resolutionNotes;
    }
    final response = await http.post(
      Uri.parse('$baseUrl/update-status'),
      headers: headers,
      body: jsonEncode(body),
    );
    return jsonDecode(response.body);
  }
}
