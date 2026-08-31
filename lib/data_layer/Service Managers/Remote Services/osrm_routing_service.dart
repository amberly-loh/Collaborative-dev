/// OSRM Routing Service for Trip Route Planning
/// Provides route calculation, distance, duration, and polyline encoding
/// Open Source Routing Machine (OSRM) backend for navigation
/// 
/// Required dependencies in pubspec.yaml:
/// - http: ^1.1.0
/// - polyline_do: ^0.0.16
library;

import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../Models/collaborative_models.dart';

class OSRMRoutingService {
  /// Base URL for OSRM API
  static const String _osrmBaseUrl = 'https://router.project-osrm.org/route/v1';

  /// Default timeout for HTTP requests
  static const Duration _timeout = Duration(seconds: 30);

  /// Route profile options
  static const List<String> supportedProfiles = <String>[
    'car',     // Driving
    'bike',    // Cycling
    'foot',    // Walking
  ];

  /// Calculate route between two or more waypoints
  /// Returns detailed route information including distance, duration, and polyline
  /// 
  /// [waypoints] - List of (latitude, longitude) tuples
  /// [profile] - Routing profile: 'car', 'bike', or 'foot'
  /// [steps] - If true, include turn-by-turn directions (false for performance)
  /// [geometries] - Format for route geometry: 'geojson' or 'polyline'
  Future<RouteData?> calculateRoute({
    required List<RouteWaypoint> waypoints,
    String profile = 'car',
    bool steps = false,
    String geometries = 'polyline',
  }) async {
    try {
      if (waypoints.length < 2) {
        debugPrint('Need at least 2 waypoints for routing');
        return null;
      }

      if (!supportedProfiles.contains(profile)) {
        debugPrint('Unsupported profile: $profile');
        return null;
      }

      // Build coordinate string for OSRM
      final String coordinatesStr = waypoints
          .map((wp) => '${wp.longitude},${wp.latitude}')
          .join(';');

      final String url = '$_osrmBaseUrl/$profile/$coordinatesStr'
          '?steps=$steps'
          '&geometries=$geometries'
          '&overview=full'
          '&continue_straight=default';

      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'User-Agent': 'FindIt-My-App/1.0 (flutter)',
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return RouteData.fromJson(data);
        }
      } else {
        debugPrint('OSRM routing error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error calculating route: $e');
    }
    return null;
  }

  /// Calculate travel time and distance between multiple locations
  /// Optimized for quick lookup without turn-by-turn details
  /// 
  /// [coordinates] - List of (lat, lon) tuples
  /// [profile] - Routing profile
  Future<Map<String, dynamic>?> calculateTravelMetrics({
    required List<RouteWaypoint> coordinates,
    String profile = 'car',
  }) async {
    try {
      if (coordinates.length < 2) {
        return null;
      }

      final String coordStr = coordinates
          .map((c) => '${c.longitude},${c.latitude}')
          .join(';');

      final String url =
          '$_osrmBaseUrl/$profile/$coordStr?overview=false';

      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'User-Agent': 'FindIt-My-App/1.0 (flutter)',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('Error calculating travel metrics: $e');
    }
    return null;
  }

  /// Optimize route order for multiple waypoints (Traveling Salesman Problem)
  /// Useful for planning day routes with multiple stops
  /// 
  /// [waypoints] - List of locations to visit
  /// [startIndex] - Which waypoint is the start (default: 0)
  /// [endIndex] - Which waypoint is the end (default: null = same as start)
  /// [profile] - Routing profile
  Future<List<int>?> optimizeRouteOrder({
    required List<RouteWaypoint> waypoints,
    int startIndex = 0,
    int? endIndex,
    String profile = 'car',
  }) async {
    try {
      if (waypoints.length < 2) {
        return null;
      }

      final String coordStr = waypoints
          .map((w) => '${w.longitude},${w.latitude}')
          .join(';');

      final String sourceStr = startIndex.toString();
      final String destinationStr = (endIndex ?? startIndex).toString();

      final String url = '$_osrmBaseUrl/trip/$profile/$coordStr'
          '?roundtrip=false'
          '&source=$sourceStr'
          '&destination=$destinationStr'
          '&overview=false';

      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'User-Agent': 'FindIt-My-App/1.0 (flutter)',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final waypoints = data['waypoints'] as List<dynamic>?;
          if (waypoints != null) {
            return waypoints
                .map((wp) => (wp as Map<String, dynamic>)['waypoint_index'] as int)
                .toList();
          }
        }
      }
    } catch (e) {
      debugPrint('Error optimizing route: $e');
    }
    return null;
  }

  /// Match GPS coordinates to road network
  /// Useful for snapping user's location to nearest road
  /// 
  /// [coordinates] - List of GPS coordinates to snap
  /// [profile] - Routing profile
  /// [radiusMeters] - Search radius for snapping (default: 5 meters)
  Future<List<Map<String, dynamic>>?> snapToRoad({
    required List<RouteWaypoint> coordinates,
    String profile = 'car',
    int radiusMeters = 5,
  }) async {
    try {
      if (coordinates.isEmpty) {
        return null;
      }

      final String coordStr = coordinates
          .map((c) => '${c.longitude},${c.latitude}')
          .join(';');

      // Build radius parameter for each coordinate
      final String radiusStr = List<String>.filled(
        coordinates.length,
        radiusMeters.toString(),
      ).join(';');

      final String url = '$_osrmBaseUrl/match/$profile/$coordStr'
          '?radiuses=$radiusStr'
          '&overview=false'
          '&steps=false';

      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'User-Agent': 'FindIt-My-App/1.0 (flutter)',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final matchings = data['matchings'] as List<dynamic>?;
          return matchings?.cast<Map<String, dynamic>>();
        }
      }
    } catch (e) {
      debugPrint('Error snapping to road: $e');
    }
    return null;
  }

  /// Decode polyline from OSRM response
  /// Converts encoded polyline string to list of coordinates
  static List<RouteWaypoint> decodePolyline(String polyline) {
    try {
      // Basic polyline decoding (simplified version)
      // In production, use the polyline_do package
      final List<RouteWaypoint> points = <RouteWaypoint>[];

      int index = 0, lat = 0, lng = 0;

      while (index < polyline.length) {
        int result = 0;
        int shift = 0;
        int chunk;

        do {
          chunk = polyline.codeUnitAt(index++) - 63;
          result |= (chunk & 0x1f) << shift;
          shift += 5;
        } while (chunk >= 0x20);

        final dlat = (result & 1) != 0 ? ~(result >> 1) : result >> 1;
        lat += dlat;

        result = 0;
        shift = 0;

        do {
          chunk = polyline.codeUnitAt(index++) - 63;
          result |= (chunk & 0x1f) << shift;
          shift += 5;
        } while (chunk >= 0x20);

        final dlng = (result & 1) != 0 ? ~(result >> 1) : result >> 1;
        lng += dlng;

        points.add(RouteWaypoint(
          name: 'Point ${points.length}',
          latitude: lat / 1e5,
          longitude: lng / 1e5,
        ));
      }

      return points;
    } catch (e) {
      debugPrint('Error decoding polyline: $e');
      return <RouteWaypoint>[];
    }
  }

  /// Calculate straight-line distance between two points
  /// Useful for quick distance estimates
  static double haversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371;

    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) *
            cos(_toRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Convert degrees to radians
  static double _toRad(double degrees) {
    return degrees * (3.14159265359 / 180);
  }

  /// Validate waypoints before sending to OSRM
  static bool validateWaypoints(List<RouteWaypoint> waypoints) {
    if (waypoints.length < 2) return false;

    for (final wp in waypoints) {
      if (wp.latitude < -90 || wp.latitude > 90) return false;
      if (wp.longitude < -180 || wp.longitude > 180) return false;
    }

    return true;
  }

  /// Get estimated travel time in user-friendly format
  static String formatDuration(double seconds) {
    final int hours = (seconds ~/ 3600).toInt();
    final int minutes = ((seconds % 3600) ~/ 60).toInt();

    if (hours > 0) {
      return '$hours h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Get estimated distance in user-friendly format
  static String formatDistance(double meters) {
    if (meters >= 1000) {
      final double km = meters / 1000;
      return '${km.toStringAsFixed(1)} km';
    }
    return '${meters.toStringAsFixed(0)} m';
  }
}
