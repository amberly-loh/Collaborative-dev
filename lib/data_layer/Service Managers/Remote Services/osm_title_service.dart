/// OSM Nominatim Geocoding Service for Location Search
/// Provides location search and reverse geocoding functionality
/// 
/// Required dependencies in pubspec.yaml:
/// - http: ^1.1.0
/// - uuid: ^4.0.0
library;

import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../Models/collaborative_models.dart';

class OSMGeocodingService {
  /// Base URL for Nominatim API
  static const String _nominatimBaseUrl =
      'https://nominatim.openstreetmap.org';

  /// Default timeout for HTTP requests
  static const Duration _timeout = Duration(seconds: 15);

  /// Search for a location by name
  /// Returns a list of matching location results
  /// 
  /// [query] - The search term (place name, address, etc.)
  /// [limit] - Maximum number of results (default: 10)
  /// [region] - Optional: country code or region to limit search
  Future<List<LocationResult>> searchLocation({
    required String query,
    int limit = 10,
    String? region,
  }) async {
    try {
      if (query.isEmpty) {
        debugPrint('Search query cannot be empty');
        return <LocationResult>[];
      }

      final String url = '$_nominatimBaseUrl/search?'
          'format=json'
          '&q=${Uri.encodeComponent(query)}'
          '&limit=$limit'
          '&addressdetails=1'
          '${region != null ? '&countrycodes=$region' : ''}';

      final response = await http.get(
        Uri.parse(url),
        headers: <String, String>{
          'User-Agent': 'FindIt-My-App/1.0 (flutter)',
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        return data
            .map((item) => LocationResult.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        debugPrint('Nominatim API error: ${response.statusCode}');
        return <LocationResult>[];
      }
    } catch (e) {
      debugPrint('Error searching location: $e');
      return <LocationResult>[];
    }
  }

  /// Reverse geocode coordinates to get address/place name
  /// Useful for finding the name of a location from latitude/longitude
  /// 
  /// [latitude] - Latitude coordinate
  /// [longitude] - Longitude coordinate
  /// [zoom] - Zoom level for reverse geocoding (higher = more detailed)
  Future<LocationResult?> reverseGeocode({
    required double latitude,
    required double longitude,
    int zoom = 18,
  }) async {
    try {
      final String url = '$_nominatimBaseUrl/reverse?'
          'format=json'
          '&lat=$latitude'
          '&lon=$longitude'
          '&zoom=$zoom'
          '&addressdetails=1';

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
          return LocationResult.fromJson(data);
        }
      } else {
        debugPrint('Nominatim reverse geocode error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error reverse geocoding: $e');
    }
    return null;
  }

  /// Search for specific types of places (e.g., restaurants, hotels, heritage sites)
  /// Useful for discovering places of interest
  /// 
  /// [query] - Search term (place name or type)
  /// [placeType] - Optional filter by type (amenity, tourism, historic, etc.)
  /// [latitude] - Optional: center search around this latitude
  /// [longitude] - Optional: center search around this longitude
  /// [radiusKm] - Optional: search radius in kilometers
  Future<List<LocationResult>> searchPlacesByType({
    required String query,
    String? placeType,
    double? latitude,
    double? longitude,
    double? radiusKm,
  }) async {
    try {
      String searchQuery = query;
      if (placeType != null && placeType.isNotEmpty) {
        searchQuery = '$query ($placeType)';
      }

      final results = await searchLocation(
        query: searchQuery,
        limit: 20,
      );

      // Filter results if center coordinates provided
      if (latitude != null && longitude != null && radiusKm != null) {
        return results
            .where((location) {
              final distance = _calculateDistance(
                latitude,
                longitude,
                location.latitude,
                location.longitude,
              );
              return distance <= radiusKm;
            })
            .toList();
      }

      return results;
    } catch (e) {
      debugPrint('Error searching places by type: $e');
      return <LocationResult>[];
    }
  }

  /// Get suggestions/autocomplete as user types
  /// Returns partial matches for location names
  /// 
  /// [partial] - Partial search term
  /// [limit] - Maximum suggestions (default: 5)
  Future<List<String>> getLocationSuggestions({
    required String partial,
    int limit = 5,
  }) async {
    try {
      if (partial.isEmpty) {
        return <String>[];
      }

      final results = await searchLocation(
        query: partial,
        limit: limit,
      );

      return results
          .map((location) => location.displayName)
          .toList();
    } catch (e) {
      debugPrint('Error getting location suggestions: $e');
      return <String>[];
    }
  }

  /// Calculate distance between two coordinates using Haversine formula
  /// Returns distance in kilometers
  static double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371;
    
    final double dLat = _toRad(lat2 - lat1);
    final double dLon = _toRad(lon2 - lon1);
    
    final double a = 
        (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRad(lat1)) * cos(_toRad(lat2)) *
            sin(dLon / 2) * sin(dLon / 2));
    
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadiusKm * c;
  }

  /// Convert degrees to radians
  static double _toRad(double degrees) {
    return degrees * (3.14159265359 / 180);
  }

  /// Validate coordinates are within valid bounds
  static bool isValidCoordinates(double latitude, double longitude) {
    return latitude >= -90 && latitude <= 90 &&
        longitude >= -180 && longitude <= 180;
  }

  /// Batch geocode multiple locations
  /// Returns list of location results in same order as input
  Future<List<LocationResult?>> batchGeocode(List<String> queries) async {
    try {
      final results = <LocationResult?>[];
      
      for (final query in queries) {
        if (query.isEmpty) {
          results.add(null);
          continue;
        }

        final searchResults = await searchLocation(
          query: query,
          limit: 1,
        );

        results.add(searchResults.isNotEmpty ? searchResults.first : null);

        // Add small delay to avoid rate limiting
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      return results;
    } catch (e) {
      debugPrint('Error batch geocoding: $e');
      return List<LocationResult?>.filled(queries.length, null);
    }
  }
}
