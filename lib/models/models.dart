import 'package:flutter/material.dart';

class Plant {
  final int id;
  final String name;
  final String sci;
  final IconData icon;
  final String imageUrl;
  final String zone;
  final String cat;
  final int match;
  final String moisture;
  final String humidity;
  final String temperature;
  final String sunlight;
  final List<String> tips;
  final List<String> diseases;
  final HealthStatus healthStatus;
  final bool isCustom;

  const Plant({
    required this.id,
    required this.name,
    required this.sci,
    required this.icon,
    required this.imageUrl,
    required this.zone,
    required this.cat,
    required this.match,
    required this.moisture,
    required this.humidity,
    required this.temperature,
    required this.sunlight,
    required this.tips,
    this.diseases = const [],
    this.healthStatus = HealthStatus.healthy,
    this.isCustom = false,
  });
}

enum HealthStatus { healthy, warning, risk }

class SensorReading {
  final double moisture;
  final double humidity;
  final double temperature;
  final double light;
  final DateTime timestamp;

  const SensorReading({
    required this.moisture,
    required this.humidity,
    required this.temperature,
    required this.light,
    required this.timestamp,
  });
}

class HealthPrediction {
  final HealthStatus status;
  final double confidence;
  final String label;
  final String advice;
  final List<String> issues;

  const HealthPrediction({
    required this.status,
    required this.confidence,
    required this.label,
    required this.advice,
    required this.issues,
  });
}

class GardenPlant {
  final int? gardenId;
  final Plant plant;
  final String nickname;
  final String location;
  final DateTime addedDate;
  HealthPrediction? lastPrediction;

  GardenPlant({
    this.gardenId,
    required this.plant,
    required this.nickname,
    required this.location,
    required this.addedDate,
    this.lastPrediction,
  });
}

enum AlertSeverity { info, warning, critical, ok }

class AppAlert {
  final int? id;
  final String title;
  final String message;
  final AlertSeverity severity;
  final DateTime time;
  final bool isRead;

  const AppAlert({
    this.id,
    required this.title,
    required this.message,
    required this.severity,
    required this.time,
    this.isRead = false,
  });
}
