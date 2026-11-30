import 'dart:convert';
import 'package:http/http.dart' as http;

/// Unified ML Service for BloomBoost
/// Connects Flutter frontend to the Python ML API Server (port 5001).
class MLService {
  // Base URL for Python ML server. For web/emulator/desktop on same machine, 127.0.0.1:5001 is used.
  static const String baseUrl = "http://127.0.0.1:5001";

  /// 1. Predict Environmental Plant Health
  /// Evaluates configured plant species against ambient conditions and district soil pH.
  Future<Map<String, dynamic>> predictEnvironmentalHealth({
    required String plant,
    required double temperature,
    required double humidity,
    required double soilMoisture,
    required double soilPh,
    required double solarRadiation,
  }) async {
    final url = Uri.parse('$baseUrl/predict/environmental-health');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "plant":           plant,
          "temperature":     temperature,
          "humidity":        humidity,
          "soil_moisture":   soilMoisture,
          "soil_ph":         soilPh,
          "solar_radiation": solarRadiation,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('ML API error: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 2. Predict Leaf Disease from Image
  /// Sends base64-encoded leaf photo to deep learning classifier.
  Future<Map<String, dynamic>> predictLeafDisease({
    required String base64Image,
  }) async {
    final url = Uri.parse('$baseUrl/predict/leaf-disease');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "image": base64Image,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Leaf Disease API error: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// 3. Fetch Real-Time Weather & Solar Radiation from Open-Meteo Proxy
  Future<Map<String, dynamic>> fetchWeather({
    required double lat,
    required double lon,
  }) async {
    final url = Uri.parse('$baseUrl/weather?lat=$lat&lon=$lon');

    try {
      final response = await http.get(url)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception('Weather API error: ${response.statusCode}');
      }
    } catch (e) {
      rethrow;
    }
  }
}
