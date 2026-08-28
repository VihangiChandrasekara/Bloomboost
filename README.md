# 🌿 BloomBoost — Smart Garden Monitoring & Plant Suggestion System

<div align="center">

![BloomBoost Banner](web/icons/Icon-192.png)

### 🇱🇰 IoT & Machine Learning Powered Smart Agriculture System for Sri Lanka

[![Google Drive](https://img.shields.io/badge/Google_Drive-Project_Files-34A853?style=for-the-badge&logo=googledrive&logoColor=white)](#-project-drive-link)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![Flask](https://img.shields.io/badge/Flask-REST_API-000000?style=for-the-badge&logo=flask&logoColor=white)](https://flask.palletsprojects.com/)
[![License](https://img.shields.io/badge/License-Academic%20Thesis-green?style=for-the-badge)]()

</div>

---

## 🔗 Project Drive Link

> 📥 **Google Drive Repository & Resources:**  
> **Link:** [Click Here to Access BloomBoost Google Drive](https://drive.google.com/drive/folders/YOUR_DRIVE_FOLDER_LINK_HERE?usp=sharing)  
> *(Replace the link above with your active Google Drive shareable link containing the thesis documents, dataset files, pre-built binaries, and presentation assets)*

---

## 📖 Overview

**BloomBoost** is an end-to-end smart gardening and agricultural monitoring system tailored specifically for Sri Lanka's diverse agro-ecological zones (Wet, Dry, Intermediate, and Arid zones).

It integrates:
1. **IoT Sensor Monitoring**: Real-time telemetry for soil moisture, humidity, ambient temperature, and sunlight levels (ESP32/ESP8266 + DHT11 + Capacitive Moisture Sensor + LDR).
2. **Machine Learning Plant Health Diagnostics**: Multi-parameter health scoring (0–100) and actionable advice for garden plants.
3. **AI Plant Recommender**: TF-IDF and content-based recommendation model matching user soil conditions and climate zones with compatible Sri Lankan plant varieties.
4. **Intelligent AI Gardening Chatbot**: Natural Language plant care assistant powered by contextual knowledge retrieval and OpenAI GPT integration.
5. **Modern Multi-Platform UI**: Beautiful cross-platform application (Windows Desktop executable, Web application, and Android/iOS mobile apps).

---

## 🖥️ Running BloomBoost

You can run BloomBoost in multiple ways:

### 🌟 Option 1: Standalone Windows Executable (`.exe`) *(Easiest)*

A pre-packaged Windows executable is included in the project under `dist/BloomBoost.exe`.

1. Double-click **`dist/BloomBoost.exe`** (or `BloomBoost.exe`).
2. The executable starts the local Flask API server, loads the AI models, and automatically launches the BloomBoost Desktop window.
3. If database credentials are configured in `backend/.env`, it will automatically connect to your PostgreSQL / Supabase / MySQL instance.

---

### 💻 Option 2: Run via Python & Web Browser

#### 1. Backend & Web Launcher
```bash
# 1. Activate Python virtual environment
.venv\Scripts\activate

# 2. Install dependencies (if not already installed)
pip install -r backend/requirements.txt pyinstaller pywebview

# 3. Launch unified application
python bloomboost_launcher.py
```
This opens `http://localhost:5000` with the complete Flutter Web UI and active backend API endpoints.

---

### 📱 Option 3: Developer Flutter Workflow (Web / Android / iOS)

#### 1. Start the Flask Backend:
```bash
cd backend
python app.py
```
*API runs at `http://localhost:5000`*

#### 2. Run the Flutter App:
```bash
# In the root directory
flutter pub get

# Run on Chrome (Web Preview)
flutter run -d chrome

# Run on Android Emulator / Physical Phone
flutter run
```

---

## 📁 Project Architecture & Structure

```
bloomboost/
├── BloomBoost.exe                      # Standalone Windows Desktop Executable
├── bloomboost_launcher.py              # Desktop & Web Server unified launcher
├── README.md                           # Project documentation & Drive link
├── pubspec.yaml                        # Flutter dependencies and assets
├── dist/                               # Compiled binaries and distribution
│   └── BloomBoost.exe
├── backend/                            # Python Flask API & Machine Learning engine
│   ├── app.py                          # Main Flask server entry point
│   ├── config.py                       # Database and JWT configuration
│   ├── .env                            # API Keys and Environment settings
│   ├── requirements.txt                # Python backend dependencies
│   ├── ai/                             # Machine Learning & NLP models
│   │   ├── recommender.py              # Plant Recommendation Engine (TF-IDF)
│   │   ├── chatbot_knowledge.py        # Chatbot Q&A Knowledge Base
│   │   └── chatbot_qa_dataset.json     # Curated Sri Lankan agriculture Q&A dataset
│   ├── models/
│   │   └── db.py                       # PostgreSQL / Supabase / MySQL connection pool
│   └── routes/                         # REST API route blueprints
│       ├── auth.py                     # User authentication & registration
│       ├── plants.py                   # Plant catalogue & details
│       ├── garden.py                   # User's personal garden plants
│       ├── sensors.py                  # Live IoT sensor telemetry
│       ├── alerts.py                   # Real-time garden health alerts
│       ├── recommendations.py          # AI recommendation endpoints
│       └── chatbot.py                  # AI Chatbot endpoint
├── lib/                                # Flutter Frontend application
│   ├── main.dart                       # Flutter entry point
│   ├── models/
│   │   └── models.dart                 # Data models (Plant, SensorReading, etc.)
│   ├── screens/                        # UI screens
│   │   ├── splash_screen.dart          # Splash screen
│   │   ├── auth_screen.dart            # Login & Signup with climate zone picker
│   │   ├── main_shell.dart             # Bottom navigation shell
│   │   ├── dashboard_screen.dart       # Live IoT sensor graphs & metrics
│   │   ├── my_garden_screen.dart       # Garden management & moisture bars
│   │   ├── plants_screen.dart          # Plant catalogue & search
│   │   ├── plant_detail_screen.dart    # Detailed growing condition guide
│   │   ├── health_detail_screen.dart   # ML health analysis score & advice
│   │   ├── alerts_screen.dart          # Live notification center
│   │   └── profile_screen.dart         # User profile & settings
│   ├── services/                       # Frontend services
│   │   ├── api_service.dart            # Backend HTTP client
│   │   ├── app_state.dart              # Global state management
│   │   └── plant_database.dart         # Sri Lankan offline plant database
│   └── utils/
│       └── app_theme.dart              # UI theme, typography & colors
├── ML/                                 # Dedicated ML datasets & notebooks
├── iot/                                # IoT sensor firmware scripts
└── bloomboost_sensor_node/             # ESP32 / ESP8266 Arduino C++ firmware
```

---

## 📱 Features & App Screens

| Feature Screen | Description |
|---|---|
| **🌱 Live Dashboard** | Real-time gauge cards for Soil Moisture (%), Air Humidity (%), Temperature (°C), and Sunlight (lux) with interactive 7-point telemetry trend charts. |
| **🏡 My Garden** | Personal plant registry with custom nicknames, planting dates, individual moisture & humidity bar meters, and ML health status badges. |
| **🤖 ML Health Analysis** | Multi-factor plant health scoring (0–100%) computed against optimal botanical thresholds with penalty diagnostics and actionable corrective steps. |
| **🌿 Smart Recommendations** | AI plant matchmaker tailored to Sri Lankan climate zones (Wet, Intermediate, Dry, Arid) with zone filters, sun requirements, and soil compatibility ratings. |
| **💬 AI Gardening Chatbot** | Conversational assistant providing instant domain-specific answers about fertilizers, pests, watering schedules, and plant diseases. |
| **🔔 Alert Notification Center** | Real-time threshold violation alerts (Low Moisture, Extreme Heat, Suboptimal Light) with severity tags (Critical, Warning, Info). |

---

## 🇱🇰 Sri Lankan Plant Database

The system includes pre-configured botanical parameters for 12 indigenous and popular Sri Lankan crops:

| Plant (Common / Sinhala) | Climate Zones | Category | Ideal Moisture | Ideal Temp | Sunlight |
|---|---|---|---|---|---|
| **Gotukola** (*Centella asiatica*) | Wet, Intermediate | Herb | 60% – 85% | 22°C – 30°C | Partial Shade |
| **Curry Leaf** (*Karapincha*) | Wet, Intermediate, Dry | Herb | 35% – 60% | 24°C – 34°C | Full Sun |
| **Aloe Vera** (*Komarika*) | Dry, Arid, Intermediate | Herb | 20% – 45% | 20°C – 35°C | Full Sun |
| **Moringa** (*Murunga*) | Dry, Arid, Intermediate | Tree / Veg | 25% – 50% | 25°C – 38°C | Full Sun |
| **Coconut Palm** (*Pol*) | All zones | Tree | 40% – 70% | 27°C – 35°C | Full Sun |
| **King Coconut** (*Thambili*) | Wet, Intermediate | Tree | 45% – 75% | 26°C – 34°C | Full Sun |
| **Jak Fruit** (*Kos*) | Wet, Intermediate | Fruit Tree | 40% – 65% | 24°C – 32°C | Full Sun |
| **Tomato** (*Thakkali*) | Intermediate, Wet | Vegetable | 50% – 75% | 20°C – 30°C | Full Sun |
| **Eggplant** (*Wambatu*) | Dry, Intermediate | Vegetable | 45% – 70% | 22°C – 32°C | Full Sun |
| **Pandan** (*Rampe*) | Wet, Intermediate | Herb | 65% – 90% | 24°C – 32°C | Partial Shade |
| **Banana** (*Kesel*) | Wet, Intermediate, Dry | Fruit | 55% – 80% | 24°C – 35°C | Full Sun |
| **Chilli** (*Miris*) | Dry, Intermediate, Wet | Vegetable | 40% – 65% | 22°C – 32°C | Full Sun |

---

## 🗄️ Database Setup

BloomBoost supports both **PostgreSQL (Supabase / local pgSQL)** and **MySQL (XAMPP / MariaDB)**.

### SQL Setup Scripts:
- **PostgreSQL**: Run the queries in [`bloomboost_postgres.sql`](file:///bloomboost_postgres.sql)
- **MySQL**: Run the queries in [`bloomboost.sql`](file:///bloomboost.sql)

### Environment Configuration (`backend/.env`):
```env
# Database Credentials
DB_HOST=aws-0-us-west-1.pooler.supabase.com
DB_PORT=5432
DB_USER=postgres.vcckbhxcnjddqfboxhpi
DB_PASSWORD=YOUR_DB_PASSWORD
DB_NAME=postgres

# Flask & Security
PORT=5000
DEBUG=True
JWT_SECRET_KEY=your-secure-jwt-secret-key

# Optional OpenAI API Integration for Chatbot
OPENAI_API_KEY=your-openai-api-key-here
OPENAI_MODEL=gpt-3.5-turbo
```

---

## 📡 REST API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/api/health` | Service health status check |
| `POST` | `/api/auth/register` | Register new user account |
| `POST` | `/api/auth/login` | Authenticate user & receive JWT token |
| `GET` | `/api/plants` | Fetch Sri Lankan plant catalogue |
| `GET` | `/api/plants/<id>` | Fetch detailed plant information |
| `GET` | `/api/garden` | Get current user's garden plants |
| `POST` | `/api/garden` | Add plant to user's garden |
| `DELETE` | `/api/garden/<id>` | Remove plant from user's garden |
| `GET` | `/api/sensors/latest` | Retrieve latest IoT sensor readings |
| `POST` | `/api/sensors/reading` | Ingest sensor data payload from ESP32 |
| `GET` | `/api/alerts` | List unread system alerts |
| `POST` | `/api/recommendations` | Get ML plant recommendations for soil/climate |
| `POST` | `/api/chat` | Send prompt to AI gardening chatbot |

---

## 🔌 Hardware Circuit & IoT Node

For physical hardware deployment using the `bloomboost_sensor_node`:
- **Microcontroller**: ESP32 DevKit V1 or NodeMCU ESP8266
- **Sensors**:
  - DHT11 / DHT22 (Air Temperature & Relative Humidity)
  - Capacitive Soil Moisture Sensor v1.2 (Analog pin `A0` / `GPIO 34`)
  - Photoresistor (LDR) with 10kΩ voltage divider (Sunlight lux)
- **Communication Protocol**: HTTP POST JSON telemetry every 10–30 seconds.

---

## 👨‍💻 Author & Acknowledgements

- **Author**: BloomBoost Research Team
- **Undergraduate Thesis**: Smart Garden Monitoring & Plant Suggestion System for Sri Lanka
- **Faculty**: School of Computing / Undergraduate Thesis Project
#   B l o o m b o o s t  
 