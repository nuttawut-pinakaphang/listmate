import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/place.dart';
class GooglePlacesService {
  Future<List<Place>> findNearbyPlaces({
    required double lat,
    required double lon,
    String? keyword,
    int radius = 500,
    required String apiKey,
    
  }) async {
    final authority = 'maps.googleapis.com';
    final path = '/maps/api/place/nearbysearch/json';
    final Map<String, String> queryParameters = {
      'location': '$lat,$lon',
      'radius': radius.toString(), 
      'key': apiKey,
    };

    if (keyword != null && keyword.isNotEmpty) {
      queryParameters['keyword'] = keyword;
    }

    final url = Uri.https(authority, path, queryParameters);

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {//สําเร็จมั้ย
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          final List<dynamic> results = data['results'];
          return results
              .map((placeJson) => Place.fromGoogleJson(placeJson))
              .toList();
        } else {
          debugPrint('Google Places API Error: ${data['status']} - ${data['error_message']}');
          return [];
        }
      } else {
        debugPrint('HTTP Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('Network Error: $e');
      return [];
    }
  }
}
