import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../utils/app_icons.dart';
import 'api_service.dart';
import 'plant_database.dart';
import 'supabase_service.dart';

class AppState extends ChangeNotifier {
  // ── Auth
  bool isLoggedIn = false;
  int?   userId;
  String userName     = '';
  String userEmail    = '';
  String userLocation = '';
  String userZone     = 'wet';

  // ── Sensor live readings
  SensorReading _currentReading = SensorReading(
    moisture: 62,
    humidity: 74,
    temperature: 27.5,
    light: 18400,
    timestamp: DateTime.now(),
  );
  SensorReading get currentReading => _currentReading;

  // ── Historical data (last 7 time points)
  List<SensorReading> sensorHistory = [];

  // ── Plants (loaded from backend, falls back to local plantsDB)
  List<Plant> _plants = List.from(plantsDB);
  List<Plant> get plants => _plants;

  // ── Garden
  final List<GardenPlant> myGarden = [];

  // ── Alerts
  final List<AppAlert> alerts = [
    AppAlert(
        title: 'Soil Moisture Low',
        message:
            'Soil moisture dropped to 38% – please water your garden.',
        severity: AlertSeverity.warning,
        time: DateTime.now().subtract(const Duration(minutes: 14))),
    AppAlert(
        title: 'Water Needed',
        message:
            'Gotukola requires watering. Moisture below optimal range.',
        severity: AlertSeverity.critical,
        time: DateTime.now().subtract(const Duration(minutes: 32))),
    AppAlert(
        title: 'Humidity Too High',
        message:
            'Humidity exceeded 95% — fungal risk. Improve air circulation.',
        severity: AlertSeverity.critical,
        time: DateTime.now().subtract(const Duration(hours: 6))),
    AppAlert(
        title: 'Disease Found',
        message:
            'Possible Leaf Blight detected on Gotukola. Check plant health.',
        severity: AlertSeverity.critical,
        time: DateTime.now().subtract(const Duration(hours: 2))),
    AppAlert(
        title: 'Optimal Conditions',
        message:
            'Temperature and humidity are ideal for Curry Leaf growth today.',
        severity: AlertSeverity.ok,
        time: DateTime.now().subtract(const Duration(hours: 1))),
    AppAlert(
        title: 'Rain Forecast',
        message:
            'Heavy rainfall expected tonight in Colombo. No watering needed.',
        severity: AlertSeverity.info,
        time: DateTime.now().subtract(const Duration(hours: 3))),
  ];

  // ── Supabase Realtime IoT
  bool isSupabaseRealtime = false;
  StreamSubscription? _supabaseSub;

  // ── Simulate IoT sensor
  Timer? _sensorTimer;
  final Random _rng = Random();

  AppState() {
    _initHistory();
    _initSupabaseRealtime();
    _startSensorSimulation();
    _startPolling();
  }

  void _initSupabaseRealtime() async {
    // 1. Fetch real historical readings from Supabase table 'sensor_data'
    try {
      final historical =
          await SupabaseService.fetchHistoricalReadings(limit: 20);
      if (historical.isNotEmpty) {
        sensorHistory = historical;
        _currentReading = historical.first;
        isSupabaseRealtime = true;
        _sensorTimer?.cancel(); // Real sensor data present, stop simulation
        _checkAlerts();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Supabase initial fetch error: $e');
    }

    // 2. Subscribe to Supabase Realtime Stream
    try {
      _supabaseSub = SupabaseService.sensorStream.listen((rows) {
        if (rows.isNotEmpty) {
          final reading = SupabaseService.mapToReading(rows.first);
          _currentReading = reading;
          isSupabaseRealtime = true;
          _sensorTimer?.cancel(); // Real sensor data active

          if (sensorHistory.length >= 30) sensorHistory.removeLast();
          sensorHistory.insert(0, reading);

          _checkAlerts();
          notifyListeners();
        }
      }, onError: (err) {
        debugPrint('Supabase Realtime Stream error: $err');
      });
    } catch (e) {
      debugPrint('Supabase Stream subscription error: $e');
    }
  }

  void _initHistory() {
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      sensorHistory.add(SensorReading(
        moisture: 55 + _rng.nextDouble() * 25,
        humidity: 60 + _rng.nextDouble() * 30,
        temperature: 25 + _rng.nextDouble() * 6,
        light: 10000 + _rng.nextDouble() * 30000,
        timestamp: now.subtract(Duration(hours: i * 4)),
      ));
    }
  }

  Timer? _pollTimer;

  void _startPolling() {
    // Refresh plants + alerts from DB every 30 seconds
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (isLoggedIn) {
        fetchPlants();
        fetchAlerts();
      }
    });
  }

  void _startSensorSimulation() {
    _sensorTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (isSupabaseRealtime) return; // Don't simulate if real Supabase data is active
      final prev = _currentReading;
      _currentReading = SensorReading(
        moisture: (prev.moisture + (_rng.nextDouble() * 4 - 2)).clamp(10, 100),
        humidity: (prev.humidity + (_rng.nextDouble() * 4 - 2)).clamp(10, 100),
        temperature:
            (prev.temperature + (_rng.nextDouble() * 0.4 - 0.2)).clamp(15, 45),
        light:
            (prev.light + (_rng.nextDouble() * 2000 - 1000)).clamp(0, 100000),
        timestamp: DateTime.now(),
      );

      // Rolling history – keep last 7
      if (sensorHistory.length >= 7) sensorHistory.removeAt(0);
      sensorHistory.add(_currentReading);

      _checkAlerts();
      notifyListeners();
    });
  }

  Future<void> fetchSensorHistory() async {
    try {
      final res = await ApiService.getSensorHistory(limit: 10);
      final list = res['readings'] as List<dynamic>? ?? [];
      if (list.isNotEmpty) {
        sensorHistory = list.map((item) {
          final m = item as Map<String, dynamic>;
          return SensorReading(
            moisture: (m['moisture'] as num? ?? 60).toDouble(),
            humidity: (m['humidity'] as num? ?? 70).toDouble(),
            temperature: (m['temperature'] as num? ?? 28).toDouble(),
            light: (m['light'] as num? ?? 20000).toDouble(),
            timestamp: m['timestamp'] != null
                ? DateTime.tryParse(m['timestamp'].toString()) ?? DateTime.now()
                : DateTime.now(),
          );
        }).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  void _checkAlerts() {
    if (_currentReading.moisture < 35) {
      alerts.insert(
          0,
          AppAlert(
            title: 'Critical: Low Moisture',
            message:
                'Soil moisture at ${_currentReading.moisture.toStringAsFixed(1)}% – water immediately!',
            severity: AlertSeverity.critical,
            time: DateTime.now(),
          ));
    }
  }

  // ── ML-based plant health prediction (decision tree logic)
  HealthPrediction? predictHealth(GardenPlant gp) {
    if (gp.plant.isCustom) {
      return null;
    }
    final r = _currentReading;
    double score = 100;
    final List<String> issues = [];

    // Parse plant's ideal ranges from strings like "60–80%"
    final moisOk = _inRange(r.moisture, gp.plant.moisture);
    final humiOk = _inRange(r.humidity, gp.plant.humidity);
    final tempOk =
        _inRange(r.temperature, gp.plant.temperature, isCelsius: true);

    if (!moisOk) {
      score -= 30;
      issues.add('Soil moisture outside optimal range');
    }
    if (!humiOk) {
      score -= 25;
      issues.add('Humidity level not ideal');
    }
    if (!tempOk) {
      score -= 25;
      issues.add('Temperature out of optimal range');
    }
    if (r.light < 5000 && gp.plant.sunlight == 'Full Sun') {
      score -= 15;
      issues.add('Insufficient sunlight exposure');
    }

    score = score.clamp(0, 100);
    final confidence =
        0.65 + _rng.nextDouble() * 0.25; // simulate ML confidence 65–90%

    if (score >= 75) {
      return HealthPrediction(
        status: HealthStatus.healthy,
        confidence: confidence,
        label: 'Healthy',
        advice: 'Plant conditions are optimal. Keep up the good work!',
        issues: issues,
      );
    } else if (score >= 45) {
      return HealthPrediction(
        status: HealthStatus.warning,
        confidence: confidence,
        label: 'Needs Attention',
        advice:
            'Some conditions are outside optimal range. Review the issues below.',
        issues: issues,
      );
    } else {
      return HealthPrediction(
        status: HealthStatus.risk,
        confidence: confidence,
        label: 'At Risk',
        advice:
            'Multiple stress factors detected. Immediate action recommended.',
        issues: issues,
      );
    }
  }

  bool _inRange(double val, String rangeStr, {bool isCelsius = false}) {
    // Parse "60–80%" or "22–28°C" patterns
    final nums = RegExp(r'[\d.]+')
        .allMatches(rangeStr)
        .map((m) => double.parse(m.group(0)!))
        .toList();
    if (nums.length < 2) return true;
    return val >= nums[0] && val <= nums[1];
  }

  // ── Garden operations
  Future<void> fetchGarden() async {
    try {
      final res = await ApiService.getGarden();
      final list = res['garden'] as List<dynamic>? ?? [];
      myGarden.clear();
      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final pData = map['plant'] as Map<String, dynamic>? ?? {};
        final pid = pData['id'] as int? ?? map['plant_id'] as int? ?? 0;
        
        Plant? plant;
        try {
          plant = _plants.firstWhere((p) => p.id == pid);
        } catch (_) {
          plant = Plant(
            id: pid,
            name: pData['name'] as String? ?? 'Plant',
            sci: pData['scientific_name'] as String? ?? '',
            icon: Icons.eco,
            imageUrl: pData['image_url'] as String? ?? 'assets/images/gotukola.jpg',
            zone: pData['zone'] as String? ?? 'wet',
            cat: pData['category'] as String? ?? 'Herb',
            match: pData['match_score'] as int? ?? 85,
            moisture: pData['moisture'] as String? ?? '50-80%',
            humidity: pData['humidity'] as String? ?? '60-85%',
            temperature: pData['temperature'] as String? ?? '20-30°C',
            sunlight: pData['sunlight'] as String? ?? 'Partial',
            tips: (pData['tips'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
          );
        }

        final gp = GardenPlant(
          gardenId: map['garden_id'] as int?,
          plant: plant,
          nickname: map['nickname'] as String? ?? plant.name,
          location: map['location'] as String? ?? 'Front Garden',
          addedDate: DateTime.tryParse(map['added_date'].toString()) ?? DateTime.now(),
        );
        gp.lastPrediction = predictHealth(gp);
        myGarden.add(gp);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('fetchGarden error: $e');
    }
  }

  Future<void> addToGarden(Plant plant, String nickname, String location) async {
    final nick = nickname.isEmpty ? plant.name : nickname;
    final loc = location.isEmpty ? 'Front Garden' : location;

    if (!myGarden.any((g) => g.plant.id == plant.id)) {
      final gp = GardenPlant(
        plant: plant,
        nickname: nick,
        location: loc,
        addedDate: DateTime.now(),
      );
      gp.lastPrediction = predictHealth(gp);
      myGarden.add(gp);
      notifyListeners();

      try {
        await ApiService.addToGarden(
          plantId: plant.id,
          nickname: nick,
          location: loc,
        );
        fetchGarden();
      } catch (e) {
        debugPrint('addToGarden backend error: $e');
      }
    }
  }

  Future<void> removeFromGarden(int plantId) async {
    final idx = myGarden.indexWhere((g) => g.plant.id == plantId);
    if (idx != -1) {
      final item = myGarden.removeAt(idx);
      notifyListeners();
      if (item.gardenId != null) {
        try {
          await ApiService.removeFromGarden(item.gardenId!);
        } catch (e) {
          debugPrint('removeFromGarden backend error: $e');
        }
      }
    }
  }

  void refreshPredictions() {
    for (final gp in myGarden) {
      gp.lastPrediction = predictHealth(gp);
    }
    notifyListeners();
  }

  // ── Auth
  void login(String name, String location, String zone,
      {int? userId, String? email}) {
    isLoggedIn   = true;
    this.userId  = userId;
    userName     = name.isEmpty ? 'Gardener' : name;
    userEmail    = email ?? '';
    userLocation = location.isEmpty ? 'Sri Lanka' : location;
    userZone     = zone;
    fetchPlants();
    fetchAlerts();
    fetchGarden();
    notifyListeners();
  }

  Future<void> fetchAlerts() async {
    try {
      final data = await ApiService.getAlerts();
      final list = data['alerts'] as List<dynamic>? ?? [];
      if (list.isNotEmpty) {
        alerts.clear();
        for (final item in list) {
          final map = item as Map<String, dynamic>;
          final sevStr = map['severity'] as String? ?? 'info';
          AlertSeverity sev = AlertSeverity.info;
          if (sevStr == 'warning') sev = AlertSeverity.warning;
          if (sevStr == 'critical') sev = AlertSeverity.critical;
          if (sevStr == 'ok') sev = AlertSeverity.ok;

          DateTime dt = DateTime.now();
          if (map['created_at'] != null) {
            dt = DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now();
          }

          alerts.add(AppAlert(
            id: map['id'] as int?,
            title: map['title'] as String? ?? 'Alert',
            message: map['message'] as String? ?? '',
            severity: sev,
            time: dt,
            isRead: map['is_read'] == true || map['is_read'] == 1,
          ));
        }
        notifyListeners();
      }
    } catch (_) {
      // Keep existing alerts if offline
    }
  }

  Future<void> removeAlert(int index) async {
    if (index >= 0 && index < alerts.length) {
      final alert = alerts.removeAt(index);
      notifyListeners();
      if (alert.id != null) {
        try {
          await ApiService.deleteAlert(alert.id!);
        } catch (_) {}
      }
    }
  }

  void logout() {
    isLoggedIn   = false;
    userId       = null;
    userName     = '';
    userEmail    = '';
    userLocation = '';
    userZone     = 'wet';
    ApiService.clearToken();
    notifyListeners();
  }

  Future<void> fetchPlants() async {
    try {
      final res = await ApiService.getPlants();
      final list = res['plants'] as List<dynamic>? ?? [];
      if (list.isNotEmpty) {
        _plants = list.map((item) {
          final m = item as Map<String, dynamic>;
          return Plant(
            id: m['id'] as int? ?? 0,
            name: m['name'] as String? ?? '',
            sci: m['scientific_name'] as String? ?? '',
            icon: AppIcons.herb,
            imageUrl: m['image_url'] as String? ?? '',
            zone: m['zone'] as String? ?? 'wet',
            cat: m['category'] as String? ?? 'Other',
            match: (m['match_score'] as num? ?? 80).toInt(),
            moisture: m['moisture'] as String? ?? '50-80%',
            humidity: m['humidity'] as String? ?? '60-85%',
            temperature: m['temperature'] as String? ?? '20-30°C',
            sunlight: m['sunlight'] as String? ?? 'Partial',
            tips: (m['tips'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
            diseases: (m['diseases'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
            isCustom: m['is_custom'] == true,
          );
        }).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('fetchPlants error: $e');
      // Keep local plantsDB as fallback
    }
  }

  // ── Filter plants by zone
  List<Plant> getRecommendedPlants({String? filter}) {
    if (filter == null || filter == 'all') return List.from(_plants);
    if (['wet', 'dry', 'intermediate', 'arid'].contains(filter)) {
      return _plants.where((p) => p.zone.contains(filter)).toList();
    }
    return _plants.where((p) => p.cat == filter).toList();
  }

  @override
  void dispose() {
    _supabaseSub?.cancel();
    _sensorTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }
}
