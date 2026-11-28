import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

class ApiService {
  static const String baseUrl = ApiConfig.baseUrl;

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  static Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> getRequest(String endpoint) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse('$baseUrl$endpoint'), headers: headers);
      if (response.statusCode == 200) return jsonDecode(response.body);
      debugPrint('GET $endpoint failed: ${response.statusCode}');
      return null;
    } catch (e) {
      debugPrint('GET Error: $e');
      return null;
    }
  }

  static Future<dynamic> postRequest(String endpoint, Map<String, dynamic> body) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(Uri.parse('$baseUrl$endpoint'),
          headers: headers, body: jsonEncode(body));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      debugPrint('POST $endpoint failed: ${response.statusCode}');
      return null;
    } catch (e) {
      debugPrint('POST Error: $e');
      return null;
    }
  }
}