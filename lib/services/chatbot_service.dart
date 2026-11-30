// ============================================================
//  BloomBoost Chatbot Service
//  lib/services/chatbot_service.dart
//
//  Sends chat messages to the Flask /api/chat endpoint.
//  Automatically includes:
//   - user_id  (from AppState auth)
//   - district (from userLocation in AppState)
//   - active_plant (the plant currently being discussed)
//   - ml_prediction (from a recent leaf scan, if any)
// ============================================================

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_service.dart';

class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;
  final bool isError;

  const ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
    this.isError = false,
  });

  bool get isUser => role == 'user';
}

class ChatbotService {
  static const String _chatEndpoint = '${ApiService.baseUrl}/api/chat';
  static const String _historyEndpoint = '${ApiService.baseUrl}/api/chat/history';

  /// Send a message to the BloomBoost AI chatbot.
  ///
  /// Returns the AI response string, or throws on error.
  static Future<String> sendMessage({
    required int userId,
    required String message,
    String? district,
    String? activePlant,
    Map<String, dynamic>? mlPrediction,
  }) async {
    final body = <String, dynamic>{
      'user_id': userId,
      'message': message,
    };

    if (district != null && district.isNotEmpty) {
      body['district'] = district;
    }
    if (activePlant != null && activePlant.isNotEmpty) {
      body['active_plant'] = activePlant;
    }
    if (mlPrediction != null) {
      body['ml_prediction'] = mlPrediction;
    }

    try {
      final response = await http
          .post(
            Uri.parse(_chatEndpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return (data['response'] ?? data['reply']) as String? ??
            'No response from AI.';
      } else {
        final err = jsonDecode(response.body);
        throw Exception(err['error'] ?? 'Server error ${response.statusCode}');
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Network error: $e');
    }
  }

  /// Fetch conversation history for the user.
  static Future<List<ChatMessage>> getHistory(int userId) async {
    try {
      final response = await http
          .get(Uri.parse('$_historyEndpoint/$userId'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final messages = (data['messages'] as List<dynamic>?) ?? [];
        return messages
            .map((m) => ChatMessage(
                  role: m['role'] ?? 'user',
                  content: m['content'] ?? '',
                  timestamp: DateTime.tryParse(m['timestamp'] ?? '') ??
                      DateTime.now(),
                ))
            .toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Clear conversation history on the server.
  static Future<void> clearHistory(int userId) async {
    try {
      await http
          .delete(Uri.parse('$_historyEndpoint/$userId'))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
