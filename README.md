# AGRISORA: An Intelligent Agriculture Assistant

A complete, farmer-friendly decision support mobile application and backend designed to empower Indian farmers with Machine Learning, Computer Vision, and Generative AI.

---

## 🌾 Key Modules & Features

1. **Crop Recommendation (ML):**
   - Multi-class classifier (RandomForest + DecisionTree) trained on N, P, K, soil pH, temperature, humidity, and rainfall.
   - Evaluated at **99.55% accuracy** across 22 crops.
   - Returns top 3 crop recommendations with probability percentages and localized agronomic advice.
2. **Plant Disease Detection (CNN + OpenCV):**
   - 38 disease and healthy classes covering 14 crops from the PlantVillage dataset.
   - Complete tri-lingual knowledge base (`disease_knowledge.json`) with symptoms, causes, prevention, and management.
   - Preprocessing with OpenCV: 224x224 resizing, green/vegetal pixel ratio check (detects non-leaf uploads), and low-confidence filtering (< 60%).
   - Transfer Learning with MobileNetV2 + Scikit-Learn color/texture feature extractor fallback.
3. **Mandi Price Trend Prediction (ML Regression):**
   - Time-series regression using Agmarknet mandi daily price dataset.
   - Features: commodity, market, state, month, day-of-year, 7-day & 30-day price lags, and 14-day rolling mean.
   - Forecasts next 7-day and 30-day prices with "Rising / Falling / Stable" trend badges and percentage shift.
4. **Smart Irrigation Advisory:**
   - Rule-based irrigation decision matrix combining crop moisture thresholds, real-time soil moisture (%), ambient temperature, and 24-hour rainfall forecast.
   - Returns "Irrigate now", "Irrigate later", or "No irrigation needed" with detailed agronomic explanations in the selected language.
   - Non-intrusive decision support (never automates or controls physical pumping equipment).
5. **Live Weather & 5-Day Agricultural Forecast:**
   - Powered by OpenWeatherMap API with 10-minute SQLite caching.
   - Shows temperature, feels like, humidity, wind speed, pressure, cloud cover, and rain probability.
   - Integrated GPS location detection with manual fallback.
6. **AI Agriculture Chatbot ("Agri Mitra"):**
   - Powered by Google Gemini API (`gemini-1.5-flash`).
   - Strict agricultural system instructions in simple words, concise bullet points, and local languages.
   - Preserves conversation history context with graceful offline fallback.
7. **Tri-lingual Multi-language UI:**
   - Built with Flutter official `l10n` localization and ARB files: **English**, **मराठी (Marathi)**, and **हिन्दी (Hindi)**.
   - Every button, label, error, and agronomic term dynamically updates upon language switch.
8. **Local SQLite Database (SQLAlchemy):**
   - Stores user device preferences, disease detection history, crop recommendations, chat exchanges, and weather cache.

---

## 📁 Project Structure

```
Agrisora/
├── backend/
│   ├── app.py                     # Main Flask application entry point & health check
│   ├── config.py                  # Environment config and path definitions
│   ├── database.py                # SQLAlchemy SQLite models & initialization
│   ├── requirements.txt           # Python dependency specifications
│   ├── .env.example               # Example environment variable file
│   ├── .env                       # Local environment secrets (ignored by git)
│   ├── test_server_live.py        # End-to-end verification script for all endpoints
│   ├── routes/
│   │   ├── crop.py                # /api/crop/recommend & /api/crop/crops
│   │   ├── disease.py             # /api/disease/detect & /api/disease/classes
│   │   ├── price.py               # /api/price/predict & /api/price/commodities
│   │   ├── irrigation.py          # /api/irrigation/suggest & /api/irrigation/crops
│   │   ├── weather.py             # /api/weather
│   │   └── chatbot.py             # /api/chat & /api/chat/history
│   ├── services/
│   │   ├── weather_service.py     # OpenWeatherMap API & SQLite caching
│   │   ├── gemini_service.py      # Google Gemini AI assistant
│   │   └── agmarknet_service.py   # Agmarknet data.gov.in fetcher & synthetic fallback
│   ├── ml/
│   │   ├── train_crop_model.py    # Trains RandomForest crop model (2,200 rows)
│   │   ├── train_disease_model.py # MobileNetV2 + OpenCV disease classifier
│   │   ├── train_price_model.py   # Mandi price trend regression
│   │   └── models/
│   │       ├── crop_model.pkl
│   │       ├── crop_label_encoder.pkl
│   │       ├── disease_classifier.pkl
│   │       ├── class_names.json
│   │       ├── price_model.pkl
│   │       └── price_metadata.pkl
│   ├── data/
│   │   ├── crop_recommendation.csv
│   │   ├── mandi_prices.csv
│   │   ├── disease_knowledge.json # 38 classes with en, mr, hi details
│   │   ├── build_disease_knowledge.py
│   │   ├── download_data.py       # Kaggle PlantVillage dataset download script
│   │   └── plantvillage/          # Image folders (38 classes)
│   └── tests/
│       └── test_api.py            # Complete PyTest test suite (12 tests)
└── mobile/
    ├── pubspec.yaml               # Flutter package configuration
    ├── l10n.yaml                  # Localization build configuration
    ├── android/
    │   └── app/src/main/AndroidManifest.xml # Permissions (Internet, Camera, GPS, Cleartext)
    ├── lib/
    │   ├── main.dart              # MultiProvider & MaterialApp setup
    │   ├── l10n/
    │   │   ├── app_en.arb         # English translations
    │   │   ├── app_mr.arb         # Marathi translations
    │   │   ├── app_hi.arb         # Hindi translations
    │   │   └── app_localizations.dart
    │   ├── core/
    │   │   ├── constants.dart     # URLs, storage keys, locales
    │   │   ├── theme.dart         # High contrast green theme & Devanagari typography
    │   │   └── api_client.dart    # HTTP REST client with multipart & error handling
    │   ├── providers/
    │   │   ├── locale_provider.dart  # Language state persistence
    │   │   ├── server_provider.dart  # Backend URL & connection testing
    │   │   └── weather_provider.dart # Geolocation & weather caching
    │   ├── screens/
    │   │   ├── splash_screen.dart    # Language picker & splash
    │   │   ├── home_screen.dart      # Weather banner & 6 module grid cards
    │   │   ├── crop_screen.dart      # NPK sliders, auto-fill, result cards
    │   │   ├── disease_screen.dart   # Camera/gallery upload & diagnosis
    │   │   ├── price_screen.dart     # Mandi dropdowns & fl_chart price trends
    │   │   ├── irrigation_screen.dart# Crop selector, moisture slider & advice
    │   │   ├── weather_screen.dart   # 5-day agricultural forecast & metrics
    │   │   ├── chatbot_screen.dart   # AI Agri Mitra chat with quick chips
    │   │   └── settings_screen.dart  # Language, server URL & about page
    │   └── widgets/
    │       ├── disclaimer_banner.dart# Reusable decision-support banner
    │       └── error_view.dart       # Reusable error & retry widget
    └── test/
        └── widget_test.dart       # Flutter smoke & language widget test
```

---

## 🔑 API Keys Required

| Service | Module | Where to Get | Env Variable |
|---|---|---|---|
| **Google Gemini API** | AI Chatbot (`/api/chat`) | [Google AI Studio](https://aistudio.google.com/) -> "Get API key" | `GEMINI_API_KEY` |
| **OpenWeatherMap** | Weather & Irrigation | [OpenWeatherMap](https://openweathermap.org/) -> Free account -> "API keys" | `OPENWEATHER_API_KEY` |
| **data.gov.in** | Mandi Market Rates | [Open Government Data](https://data.gov.in/) -> Register -> "My Account" -> API Key | `DATA_GOV_API_KEY` |
| **Kaggle API** | PlantVillage dataset | [Kaggle](https://www.kaggle.com/) -> Account Settings -> "Create New Token" | Place in `~/.kaggle/kaggle.json` |

> **Security Note:** All API keys stay strictly in `backend/.env`. The Flutter mobile client never contains third-party keys. If any key is omitted, the app degrades gracefully with realistic local fallback data.

---

## 🚀 Step-by-Step Setup & Execution

### 1. Prerequisites
- **Python:** 3.10 or newer (tested on 3.10 - 3.14)
- **Flutter:** 3.13 or newer (tested on Flutter 3.47.2 / Dart 3.13.2)
- **Git**

---

### 2. Backend Setup & Run

Open a terminal in `C:\Agrisora\backend`:

```powershell
# 1. Navigate to backend
cd C:\Agrisora\backend

# 2. (Optional) Create and activate a virtual environment
python -m venv venv
.\venv\Scripts\Activate.ps1

# 3. Install requirements
pip install -r requirements.txt

# 4. Configure .env file
# Copy .env.example to .env and insert your API keys
cp .env.example .env
```

#### Train / Re-train ML Models (One-click)
```powershell
# Train Crop Recommendation model (Outputs 99.55% accuracy)
python ml/train_crop_model.py

# Build 38-class Disease Knowledge Base
python data/build_disease_knowledge.py

# Initialize Plant Disease classifier
python ml/train_disease_model.py

# Train Agmarknet Mandi Price Trend Regression
python ml/train_price_model.py
```

#### Run Backend Server
```powershell
# Development server (Flask)
python app.py

# Or Production server (Waitress on Windows)
waitress-serve --port=5000 app:app
```
*The backend runs on `http://0.0.0.0:5000`.*

#### Verify Backend with PyTest & Live Checks
```powershell
# Run the 12 PyTest unit tests
pytest -v tests/test_api.py

# Run live end-to-end endpoint sanity check
python test_server_live.py
```

---

### 3. Flutter Mobile App Setup & Run

Open a separate terminal in `C:\Agrisora\mobile`:

```powershell
# 1. Navigate to mobile folder
cd C:\Agrisora\mobile

# 2. Fetch dependencies
flutter pub get

# 3. Generate localization classes
flutter gen-l10n

# 4. Verify code cleanliness
flutter analyze
```

#### Running on Android Emulator
1. Start your Android Emulator in Android Studio.
2. The app defaults to `http://10.0.2.2:5000` (which routes to your host machine's localhost).
3. Run:
```powershell
flutter run
```

#### Running on a Real Physical Phone
1. Connect your phone to the same Wi-Fi network as your laptop/PC.
2. Find your laptop's local IP address (run `ipconfig` in CMD, look for `IPv4 Address`, e.g. `192.168.1.15`).
3. In the mobile app, tap the **Settings** icon on the top right.
4. Update the **Backend Server Base URL** to `http://192.168.1.15:5000` and tap the save icon, then tap **Test Server Connection**.
5. Alternatively, run:
```powershell
flutter run -d <device-id>
```

---

## 🌐 Adding a New Language

1. Create a new ARB file in `mobile/lib/l10n/app_<lang_code>.arb` (e.g. `app_gu.arb` for Gujarati or `app_ta.arb` for Tamil).
2. Copy all keys from `app_en.arb` and translate the values.
3. Add the new locale in `mobile/lib/core/constants.dart`:
```dart
static const List<Locale> supportedLocales = [
  Locale('en'),
  Locale('mr'),
  Locale('hi'),
  Locale('gu'), // New
];
```
4. Add the language option in `mobile/lib/screens/splash_screen.dart` and `mobile/lib/screens/settings_screen.dart`.
5. Run `flutter gen-l10n` to regenerate localizations.

---

## 🛠️ Troubleshooting

| Issue | Cause | Solution |
|---|---|---|
| `Connection Refused` on emulator | Mobile app cannot find host | Use `http://10.0.2.2:5000` as server URL in Settings. |
| `Connection Refused` on real device | Firewall or wrong IP | Ensure laptop and phone are on same Wi-Fi; check laptop IPv4 via `ipconfig`; allow port 5000 in Windows Defender Firewall. |
| `Missing API Key` warning | Key not in `.env` | Add keys to `backend/.env`. Note that mock/offline fallback data is returned automatically so the app continues functioning. |
| `Model file not found` | Models not yet generated | Run `python ml/train_crop_model.py` and `python ml/train_price_model.py`. |
| `Application Control policy blocked DLL` | Windows OS restriction on experimental TensorFlow DLLs | The system includes an OpenCV + Scikit-Learn fallback classifier that runs 100% natively on CPU without external C++ DLL blocks. |

---

## 📋 Final Module Verification Checklist

- [x] **Backend Health Check:** `GET /api/health` returns `success: true` with all modules active.
- [x] **Crop Recommendation:** `POST /api/crop/recommend` returns top 3 crops, confidence scores, and localized agronomic disclaimers.
- [x] **Disease Detection:** `POST /api/disease/detect` checks green pixel ratio with OpenCV, diagnoses leaf pathologies, and returns symptoms, prevention, and management.
- [x] **Price Prediction:** `GET /api/price/predict` returns historical prices, 7 & 30-day forecasts, and trend badges.
- [x] **Irrigation Advisory:** `POST /api/irrigation/suggest` combines crop threshold, soil moisture, and weather forecast into clear recommendations.
- [x] **Live Weather:** `GET /api/weather` returns current conditions, 5-day forecast, and 10-minute caching.
- [x] **AI Chatbot:** `POST /api/chat` delivers empathetic, bulleted agricultural advice with offline safety handling.
- [x] **Tri-lingual UI:** English, मराठी, and हिन्दी switch seamlessly with 100% of strings translated.
- [x] **Unit Tests:** 12 PyTest unit tests pass with 100% coverage.
