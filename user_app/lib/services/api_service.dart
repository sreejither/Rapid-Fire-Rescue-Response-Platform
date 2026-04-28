import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';

  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_token');
  }

  /// POST /api/send-alert
  static Future<Map<String, dynamic>> sendAlert({
    required double latitude,
    required double longitude,
    String? type,
    String? description,
  }) async {
    final token = await _getToken();
    final response = await http.post(
      Uri.parse('$baseUrl/send-alert'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'latitude': latitude, 
        'longitude': longitude,
        if (type != null) 'type': type,
        if (description != null) 'description': description,
      }),
    );
    return jsonDecode(response.body);
  }

  /// POST /api/auth/verify-token
  static Future<Map<String, dynamic>> verifyFirebaseToken(String idToken) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/verify-token'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'idToken': idToken}),
    );
    return jsonDecode(response.body);
  }
  /// POST /api/auth/dev-login
  static Future<Map<String, dynamic>> devLogin() async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/dev-login'),
      headers: {'Content-Type': 'application/json'},
    );
    return jsonDecode(response.body);
  }
}
