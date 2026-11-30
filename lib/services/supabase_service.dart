// ============================================================
//  BloomBoost Supabase Realtime IoT Service
//  lib/services/supabase_service.dart
//
//  Connects Flutter directly to Supabase for Realtime IoT streaming.
//  Listens to table: 'sensor_data'
//  Provides live streams for Dashboard and historical data for Analytics.
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class SupabaseService {
  // ── Project Credentials (from ESP32 node configuration) ───
  static const String supabaseUrl = 'https://vcckbhxcnjddqfboxhpi.supabase.co';
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZjY2tiaHhjbmpkZHFmYm94aHBpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODUzMDA1NjIsImV4cCI6MjEwMDg3NjU2Mn0.ePcEJpLOfO1pm053l2IEl0OpC5i7V2ujHPPIsZSBp-E';
  static const String sensorTable = 'sensor_data';

  static SupabaseClient get client => Supabase.instance.client;

  /// Initialize Supabase once at app startup (in main.dart)
  static Future<void> init() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        // ignore: deprecated_member_use
        anonKey: supabaseAnonKey,
        debug: kDebugMode,
      );
      debugPrint('✓ Supabase Realtime IoT initialized successfully');
    } catch (e) {
      debugPrint('⚠️ Supabase init error: $e');
    }
  }

  /// Realtime Stream of sensor_data (latest row first)
  static Stream<List<Map<String, dynamic>>> get sensorStream {
    try {
      return client
          .from(sensorTable)
          .stream(primaryKey: ['id'])
          .order('id', ascending: false)
          .limit(1);
    } catch (e) {
      debugPrint('Error creating sensorStream: $e');
      return const Stream.empty();
    }
  }

  /// Realtime Stream of historical sensor_data (up to [limit] records)
  static Stream<List<Map<String, dynamic>>> historicalStream({int limit = 30}) {
    try {
      return client
          .from(sensorTable)
          .stream(primaryKey: ['id'])
          .order('id', ascending: false)
          .limit(limit);
    } catch (e) {
      debugPrint('Error creating historicalStream: $e');
      return const Stream.empty();
    }
  }

  /// Fetch historical readings directly (for charts / analytics)
  static Future<List<SensorReading>> fetchHistoricalReadings({int limit = 50}) async {
    try {
      final data = await client
          .from(sensorTable)
          .select()
          .order('id', ascending: false)
          .limit(limit);

      final list = (data as List<dynamic>).map((row) {
        final map = row as Map<String, dynamic>;
        return mapToReading(map);
      }).toList();

      return list;
    } catch (e) {
      debugPrint('Failed to fetch historical readings from Supabase: $e');
      return [];
    }
  }

  /// Helper to convert a Supabase row into a BloomBoost [SensorReading]
  static SensorReading mapToReading(Map<String, dynamic> row) {
    final temp = (row['temperature'] as num?)?.toDouble() ?? 27.0;
    final hum = (row['humidity'] as num?)?.toDouble() ?? 70.0;
    final moist = (row['soil_moisture'] as num?)?.toDouble() ??
        (row['soil_percent'] as num?)?.toDouble() ??
        55.0;
    final light = (row['light'] as num?)?.toDouble() ??
        (row['solar_radiation'] as num?)?.toDouble() ??
        18000.0;

    DateTime timestamp = DateTime.now();
    if (row['created_at'] != null) {
      timestamp = DateTime.tryParse(row['created_at'].toString()) ?? DateTime.now();
    }

    return SensorReading(
      temperature: temp,
      humidity: hum,
      moisture: moist,
      light: light,
      timestamp: timestamp,
    );
  }
}
