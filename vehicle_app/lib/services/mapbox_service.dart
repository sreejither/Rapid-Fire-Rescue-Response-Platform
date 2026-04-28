import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MapboxService {
  // Using public OSRM (Open Source Routing Machine) API
  static const String _directionsBase =
      'https://router.project-osrm.org/route/v1/driving';

  /// Fetch driving route between source and destination using OSRM.
  /// Returns: { coordinates: List<[lng,lat]>, distanceKm: double, durationMin: double }
  static Future<Map<String, dynamic>?> getRoute({
    required double srcLat,
    required double srcLng,
    required double dstLat,
    required double dstLng,
  }) async {
    try {
      final url = Uri.parse(
        '$_directionsBase/$srcLng,$srcLat;$dstLng,$dstLat'
        '?geometries=geojson&overview=full',
      );

      final response = await http.get(url);
      if (response.statusCode != 200) {
        debugPrint('OSRM error: ${response.statusCode} ${response.body}');
        return null;
      }

      final data = jsonDecode(response.body);
      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) return null;

      final route = routes[0];
      final geometry = route['geometry'];
      final coordinates = (geometry['coordinates'] as List)
          .map((c) => [c[0] as double, c[1] as double])
          .toList();

      final distanceM = (route['distance'] as num).toDouble();
      final durationS = (route['duration'] as num).toDouble();

      return {
        'coordinates': coordinates,
        'distanceKm': distanceM / 1000,
        'durationMin': durationS / 60,
      };
    } catch (e) {
      debugPrint('OSRM directions error: $e');
      return null;
    }
  }

  /// Format distance nicely
  static String formatDistance(double km) {
    if (km < 1) return '${(km * 1000).toStringAsFixed(0)} m';
    return '${km.toStringAsFixed(1)} km';
  }

  /// Format ETA nicely
  static String formatEta(double minutes) {
    if (minutes < 60) return '~${minutes.toStringAsFixed(0)} min';
    final h = (minutes / 60).floor();
    final m = (minutes % 60).toStringAsFixed(0);
    return '~${h}h ${m}min';
  }
}
