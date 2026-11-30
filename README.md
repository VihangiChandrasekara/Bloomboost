# 🌿 BloomBoost — Flutter App
### IoT-Based Smart Garden Monitoring & Plant Suggestion System for Sri Lanka

---

## 📱 App Screens

| Screen | Description |
|--------|-------------|
| **Splash** | Animated welcome screen with feature highlights |
| **Sign Up / Login** | Auth with Sri Lanka climate zone selection |
| **Dashboard** | Live IoT sensor cards, line chart (7 readings), plant-wise data table, alert strip |
| **My Garden** | Personal plant collection, moisture + humidity bar charts per plant, ML health badges |
| **Plant Recommendations** | 12 Sri Lankan plants with ML compatibility %, zone + category filters, search |
| **Plant Detail** | Growing conditions, care tips, add to garden |
| **🤖 Health Analysis** | ML prediction donut, current-vs-ideal bar chart, sensor table, issues list, actionable advice |
| **Alerts** | Real-time IoT alert feed (critical / warning / info / ok) |
| **Profile** | User info, settings toggles, sign out |

---

## ⚙️ Prerequisites

1. **Flutter SDK** ≥ 3.0.0  
   → https://docs.flutter.dev/get-started/install

2. **Dart** ≥ 3.0.0 (bundled with Flutter)

3. One of:
   - **Android Studio** + Android emulator / physical device
   - **Xcode** (macOS only) + iOS simulator / physical iPhone
   - **Chrome** browser (for web preview)

---

## 🚀 Quick Start

### Step 1 — Clone / unzip the project
```bash
# If you have the zip
unzip bloomboost.zip -d bloomboost
cd bloomboost
```

### Step 2 — Install dependencies
```bash
flutter pub get
```

### Step 3 — Run the app

**Android emulator / device:**
```bash
flutter run
```

**iOS simulator (macOS only):**
```bash
flutter run -d "iPhone 15"
```

**Chrome (web, quick preview):**
```bash
flutter run -d chrome
```

**Specific device — list first:**
```bash
flutter devices          # list connected devices
flutter run -d <device-id>
```

### Step 4 — Build release APK (Android)
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

---

## 📁 Project Structure

```
bloomboost/
├── lib/
│   ├── main.dart                      # App entry point
│   ├── models/
│   │   └── models.dart                # Plant, SensorReading, GardenPlant, HealthPrediction, AppAlert
│   ├── services/
│   │   ├── app_state.dart             # ChangeNotifier — IoT simulation, ML health prediction, state
│   │   └── plant_database.dart        # 12 Sri Lankan plant records
│   ├── utils/
│   │   └── app_theme.dart             # Colour tokens, typography, ThemeData
│   ├── widgets/
│   │   └── shared_widgets.dart        # GradientHeader, SensorCard, PlantCard, HealthBadge, AppButton
│   └── screens/
│       ├── splash_screen.dart
│       ├── auth_screen.dart           # Signup + Login + Zone picker
│       ├── main_shell.dart            # Bottom nav host
│       ├── dashboard_screen.dart      # Live sensor grid, line chart, plant table
│       ├── my_garden_screen.dart      # Garden list, moisture + humidity bar charts
│       ├── plants_screen.dart         # Filtered plant recommendations
│       ├── plant_detail_screen.dart   # Full plant info + add to garden
│       ├── health_detail_screen.dart  # 🤖 ML health analysis screen
│       ├── alerts_screen.dart
│       └── profile_screen.dart
├── pubspec.yaml
└── README.md
```

---

## 🔬 ML Health Prediction (Decision Tree Logic)

Located in `lib/services/app_state.dart → predictHealth()`.

The system scores plant health 0–100 using live IoT readings:

| Condition | Penalty if out of range |
|-----------|------------------------|
| Soil Moisture | –30 pts |
| Humidity | –25 pts |
| Temperature | –25 pts |
| Light (Full Sun plants only) | –15 pts |

**Prediction output:**
- `score ≥ 75` → 🟢 **Healthy**
- `score 45–74` → 🟡 **Needs Attention**
- `score < 45` → 🔴 **At Risk**

Confidence is simulated at 65–90% (replace with a real trained model via `tflite_flutter` for production).

---

## 📡 IoT Sensor Simulation

`AppState._startSensorSimulation()` fires every **6 seconds**, slightly jittering all four sensor values (moisture, humidity, temperature, light) to simulate live ESP8266/ESP32 + DHT11 + soil moisture sensor data.

**To connect real sensors**, replace the simulation with an HTTP call to your Flask API:

```dart
// In app_state.dart — replace _startSensorSimulation() body with:
final resp = await http.get(Uri.parse('http://YOUR_FLASK_IP:5000/api/sensor'));
final data = json.decode(resp.body);
_currentReading = SensorReading(
  moisture:    data['moisture'].toDouble(),
  humidity:    data['humidity'].toDouble(),
  temperature: data['temperature'].toDouble(),
  light:       data['light'].toDouble(),
  timestamp:   DateTime.now(),
);
```

---

## 🌿 Sri Lankan Plant Database

12 plants in `lib/services/plant_database.dart`:

| Plant | Zone | Category |
|-------|------|----------|
| Gotukola | Wet, Intermediate | Herb |
| Coconut Palm | All zones | Tree |
| Curry Leaf | Wet, Dry, Intermediate | Herb |
| Moringa | Dry, Arid, Intermediate | Tree |
| King Coconut | Wet, Intermediate | Tree |
| Murunga | Dry, Arid | Vegetable |
| Jak Fruit | Wet, Intermediate | Fruit |
| Aloe Vera | Dry, Arid, Intermediate | Herb |
| Tomato | Intermediate, Wet | Vegetable |
| Pandan | Wet, Intermediate | Herb |
| Banana | Wet, Intermediate, Dry | Fruit |
| Eggplant | Dry, Intermediate | Vegetable |

---

## 📦 Key Dependencies

| Package | Use |
|---------|-----|
| `fl_chart` | Line charts (sensor history) + bar charts (plant-wise) + pie chart (confidence donut) |
| `provider` | State management (AppState) |
| `google_fonts` | Fraunces (display) + Plus Jakarta Sans (body) — matching prototype |
| `intl` | Time formatting for alerts |

---

## 🎨 Design Reference

All colours, typography and UI patterns faithfully replicate the provided HTML prototype:
- **Palette:** `g900–g50` green scale + amber + sky + red tokens
- **Type:** Fraunces (serif display) + Plus Jakarta Sans (body)
- **Radius:** 14–18px cards, 28–30px headers
- **Motion:** Page fade transitions, animated containers, live sensor refresh

---

## 🔧 Troubleshooting

| Problem | Fix |
|---------|-----|
| `flutter pub get` fails | Run `flutter doctor` and fix any listed issues |
| Google Fonts won't load offline | Add fonts locally via `google_fonts: 6.x` offline caching |
| iOS build fails | Run `pod install` inside `ios/` directory |
| Emulator too slow | Enable hardware acceleration in AVD settings |
