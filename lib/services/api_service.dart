// ============================================================
//  BloomBoost API Service
//  lib/services/api_service.dart
//
//  This is the central HTTP client for communicating with
//  the Python Flask backend API.
//
//  All API calls go through this class so that:
//   - The base URL is configured in one place
//   - JWT tokens are automatically added to request headers
//   - Error handling is consistent across the app
//
//  HOW TO USE:
//    final api = ApiService();
//    final plants = await api.getPlants();
// ============================================================

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // ── API Base URL ─────────────────────────────────────────
  // Change this to match where your Flask server is running.
  // During development with XAMPP on the same computer:
  //   - Flutter Web: use 'http://localhost:5000'
  //   - Flutter Android Emulator: use 'http://10.0.2.2:5000'
  //   - Flutter on physical phone: use your PC's local IP, e.g. 'http://192.168.1.100:5000'
  static const String baseUrl = 'http://localhost:5000';

  // ── SharedPreferences key for storing JWT token ──────────
  static const String _tokenKey = 'auth_token';

  // ─────────────────────────────────────────────────────────
  // TOKEN MANAGEMENT
  // ─────────────────────────────────────────────────────────

  /// Save the JWT token to device storage after login/register.
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Retrieve the stored JWT token.
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// Clear the token (called on logout).
  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  // ─────────────────────────────────────────────────────────
  // HTTP HELPERS
  // ─────────────────────────────────────────────────────────

  /// Build standard headers including Content-Type and Auth token.
  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  /// Perform a GET request and return the decoded JSON body.
  static Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? queryParams, bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: queryParams);
    final headers = await _headers(auth: auth);

    try {
      final response = await http.get(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      debugPrint('GET $path error: $e');
      rethrow;
    }
  }

  /// Perform a POST request with a JSON body.
  static Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body,
      {bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers(auth: auth);

    try {
      final response = await http.post(
        uri,
        headers: headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      debugPrint('POST $path error: $e');
      rethrow;
    }
  }

  /// Perform a PUT request with a JSON body.
  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body,
      {bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers(auth: auth);

    try {
      final response = await http.put(
        uri,
        headers: headers,
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      debugPrint('PUT $path error: $e');
      rethrow;
    }
  }

  /// Perform a DELETE request.
  static Future<Map<String, dynamic>> delete(String path, {bool auth = true}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers(auth: auth);

    try {
      final response = await http.delete(uri, headers: headers)
          .timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      debugPrint('DELETE $path error: $e');
      rethrow;
    }
  }

  /// Parse the HTTP response and throw meaningful errors.
  static Map<String, dynamic> _handleResponse(http.Response response) {
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final errorMsg = body['error'] ?? 'Unknown error (${response.statusCode})';
    throw ApiException(errorMsg, statusCode: response.statusCode);
  }

  // ─────────────────────────────────────────────────────────
  // AUTH ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Register a new user. Returns token + user data.
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String location,
    required String zone,
  }) async {
    final result = await post('/api/auth/register', {
      'name': name,
      'email': email,
      'password': password,
      'location': location,
      'zone': zone,
    }, auth: false);

    // Automatically save the token after registration
    if (result['token'] != null) {
      await saveToken(result['token']);
    }
    return result;
  }

  /// Login an existing user. Returns token + user data.
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final result = await post('/api/auth/login', {
      'email': email,
      'password': password,
    }, auth: false);

    if (result['token'] != null) {
      await saveToken(result['token']);
    }
    return result;
  }

  /// Reset user password.
  static Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String newPassword,
  }) =>
      post('/api/auth/reset-password', {
        'email': email,
        'new_password': newPassword,
      }, auth: false);

  /// Get current user's profile.
  static Future<Map<String, dynamic>> getProfile() =>
      get('/api/auth/profile');

  /// Update current user's profile.
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) =>
      put('/api/auth/profile', data);

  // ─────────────────────────────────────────────────────────
  // PLANTS ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Get all system plants. Optional filters: zone, category, search.
  static Future<Map<String, dynamic>> getPlants({
    String? zone,
    String? category,
    String? search,
  }) =>
      get('/api/plants/', queryParams: {
        if (zone != null) 'zone': zone,
        if (category != null) 'category': category,
        if (search != null) 'search': search,
      });

  /// Get a single plant by ID.
  static Future<Map<String, dynamic>> getPlant(int id) =>
      get('/api/plants/$id');

  /// Add a custom plant to the system.
  static Future<Map<String, dynamic>> addCustomPlant(Map<String, dynamic> data) =>
      post('/api/plants/', data);

  // ─────────────────────────────────────────────────────────
  // GARDEN ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Get all plants in the user's garden.
  static Future<Map<String, dynamic>> getGarden() =>
      get('/api/garden/');

  /// Add a plant to the user's garden.
  static Future<Map<String, dynamic>> addToGarden({
    required int plantId,
    String nickname = '',
    String location = 'Front Garden',
  }) =>
      post('/api/garden/', {
        'plant_id': plantId,
        'nickname': nickname,
        'location': location,
      });

  /// Remove a plant from the garden.
  static Future<Map<String, dynamic>> removeFromGarden(int gardenId) =>
      delete('/api/garden/$gardenId');

  /// Get AI health prediction for a garden plant.
  static Future<Map<String, dynamic>> getHealthPrediction(int gardenId) =>
      get('/api/garden/$gardenId/health');

  // ─────────────────────────────────────────────────────────
  // SENSOR ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Get the latest sensor reading.
  static Future<Map<String, dynamic>> getLatestSensorReading() =>
      get('/api/sensors/latest');

  /// Get sensor history for charts (last 7 readings by default).
  static Future<Map<String, dynamic>> getSensorHistory({int limit = 7}) =>
      get('/api/sensors/history', queryParams: {'limit': '$limit'});

  /// Push a new sensor reading (from IoT device or test).
  static Future<Map<String, dynamic>> addSensorReading({
    required double moisture,
    required double humidity,
    required double temperature,
    required double light,
  }) =>
      post('/api/sensors/reading', {
        'moisture':    moisture,
        'humidity':    humidity,
        'temperature': temperature,
        'light':       light,
      });

  // ─────────────────────────────────────────────────────────
  // ALERTS ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Get all alerts for the user.
  static Future<Map<String, dynamic>> getAlerts({bool unreadOnly = false}) =>
      get('/api/alerts/', queryParams: {'unread': unreadOnly.toString()});

  /// Mark an alert as read.
  static Future<Map<String, dynamic>> markAlertRead(int alertId) =>
      put('/api/alerts/$alertId/read', {});

  /// Delete an alert.
  static Future<Map<String, dynamic>> deleteAlert(int alertId) =>
      delete('/api/alerts/$alertId');

  // ─────────────────────────────────────────────────────────
  // AI RECOMMENDATIONS ENDPOINTS
  // ─────────────────────────────────────────────────────────

  /// Get AI-powered plant recommendations.
  static Future<Map<String, dynamic>> getRecommendations({int limit = 8}) =>
      get('/api/recommendations/', queryParams: {'limit': '$limit'});

  /// Log a user activity for preference learning.
  /// action: 'view' | 'add' | 'search' | 'remove'
  static Future<void> logActivity(int plantId, String action) async {
    try {
      await post('/api/recommendations/activity', {
        'plant_id': plantId,
        'action': action,
      });
    } catch (_) {
      // Silently fail – activity logging is non-critical
    }
  }

  // ─────────────────────────────────────────────────────────
  // HEALTH CHECK
  // ─────────────────────────────────────────────────────────

  /// Check if the Flask API is reachable.
  /// Returns true if API is online, false if offline.
  static Future<bool> isApiAvailable() async {
    try {
      final result = await get('/api/health', auth: false);
      return result['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}


// ─────────────────────────────────────────────────────────
// CUSTOM EXCEPTION CLASS
// ─────────────────────────────────────────────────────────

/// Exception thrown when the API returns an error response.
class ApiException implements Exception {
  final String message;
  final int statusCode;

  const ApiException(this.message, {this.statusCode = 0});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
