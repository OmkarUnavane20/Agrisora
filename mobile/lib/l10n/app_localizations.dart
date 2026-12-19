import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Agrisora'**
  String get appTitle;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @marathi.
  ///
  /// In en, this message translates to:
  /// **'मराठी (Marathi)'**
  String get marathi;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी (Hindi)'**
  String get hindi;

  /// No description provided for @cropRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Crop Recommendation'**
  String get cropRecommendation;

  /// No description provided for @diseaseDetection.
  ///
  /// In en, this message translates to:
  /// **'Plant Disease Detection'**
  String get diseaseDetection;

  /// No description provided for @pricePrediction.
  ///
  /// In en, this message translates to:
  /// **'Mandi Price Trends'**
  String get pricePrediction;

  /// No description provided for @irrigationAssistance.
  ///
  /// In en, this message translates to:
  /// **'Smart Irrigation'**
  String get irrigationAssistance;

  /// No description provided for @weatherForecast.
  ///
  /// In en, this message translates to:
  /// **'Weather Forecast'**
  String get weatherForecast;

  /// No description provided for @aiChatbot.
  ///
  /// In en, this message translates to:
  /// **'AI Agri Mitra'**
  String get aiChatbot;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error occurred'**
  String get error;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'Offline / Demo Mode active'**
  String get offlineNotice;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Decision support only. Consult agricultural experts before major farming decisions.'**
  String get disclaimer;

  /// No description provided for @welcomeFarmer.
  ///
  /// In en, this message translates to:
  /// **'Welcome, Farmer Friend'**
  String get welcomeFarmer;

  /// No description provided for @quickWeather.
  ///
  /// In en, this message translates to:
  /// **'Live Weather Summary'**
  String get quickWeather;

  /// No description provided for @todayWeather.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Weather'**
  String get todayWeather;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @humidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get humidity;

  /// No description provided for @rainExpected.
  ///
  /// In en, this message translates to:
  /// **'Rain Expected in 24h'**
  String get rainExpected;

  /// No description provided for @noRainExpected.
  ///
  /// In en, this message translates to:
  /// **'No Heavy Rain Expected'**
  String get noRainExpected;

  /// No description provided for @exploreModules.
  ///
  /// In en, this message translates to:
  /// **'Agricultural Advisory Modules'**
  String get exploreModules;

  /// No description provided for @cropRecTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop Recommendation'**
  String get cropRecTitle;

  /// No description provided for @cropRecSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find the best crops suited for your soil NPK and climate'**
  String get cropRecSubtitle;

  /// No description provided for @soilNutrients.
  ///
  /// In en, this message translates to:
  /// **'Soil Nutrients (kg/ha)'**
  String get soilNutrients;

  /// No description provided for @nitrogen.
  ///
  /// In en, this message translates to:
  /// **'Nitrogen (N)'**
  String get nitrogen;

  /// No description provided for @phosphorus.
  ///
  /// In en, this message translates to:
  /// **'Phosphorus (P)'**
  String get phosphorus;

  /// No description provided for @potassium.
  ///
  /// In en, this message translates to:
  /// **'Potassium (K)'**
  String get potassium;

  /// No description provided for @soilPh.
  ///
  /// In en, this message translates to:
  /// **'Soil pH Level'**
  String get soilPh;

  /// No description provided for @environmentalFactors.
  ///
  /// In en, this message translates to:
  /// **'Environmental Conditions'**
  String get environmentalFactors;

  /// No description provided for @tempLabel.
  ///
  /// In en, this message translates to:
  /// **'Temperature (°C)'**
  String get tempLabel;

  /// No description provided for @humidityLabel.
  ///
  /// In en, this message translates to:
  /// **'Humidity (%)'**
  String get humidityLabel;

  /// No description provided for @rainfallLabel.
  ///
  /// In en, this message translates to:
  /// **'Rainfall (mm)'**
  String get rainfallLabel;

  /// No description provided for @autoFillWeather.
  ///
  /// In en, this message translates to:
  /// **'Auto-Fill Weather Conditions'**
  String get autoFillWeather;

  /// No description provided for @recommendButton.
  ///
  /// In en, this message translates to:
  /// **'Recommend Optimal Crops'**
  String get recommendButton;

  /// No description provided for @topRecommendedCrops.
  ///
  /// In en, this message translates to:
  /// **'Top 3 Recommended Crops'**
  String get topRecommendedCrops;

  /// No description provided for @confidence.
  ///
  /// In en, this message translates to:
  /// **'Suitability Confidence'**
  String get confidence;

  /// No description provided for @cropDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Recommendations are based on machine learning models for decision support only. Consult local agriculture extension officers before planting.'**
  String get cropDisclaimer;

  /// No description provided for @diseaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant Disease Detection'**
  String get diseaseTitle;

  /// No description provided for @diseaseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan leaf photos to diagnose diseases and organic treatments'**
  String get diseaseSubtitle;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Capture Camera Photo'**
  String get takePhoto;

  /// No description provided for @chooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Pick from Gallery'**
  String get chooseGallery;

  /// No description provided for @detectButton.
  ///
  /// In en, this message translates to:
  /// **'Analyze Leaf Disease'**
  String get detectButton;

  /// No description provided for @analyzingLeaf.
  ///
  /// In en, this message translates to:
  /// **'Analyzing leaf pathology...'**
  String get analyzingLeaf;

  /// No description provided for @detectedDisease.
  ///
  /// In en, this message translates to:
  /// **'Diagnosis'**
  String get detectedDisease;

  /// No description provided for @confidenceScore.
  ///
  /// In en, this message translates to:
  /// **'Detection Confidence'**
  String get confidenceScore;

  /// No description provided for @symptoms.
  ///
  /// In en, this message translates to:
  /// **'Symptoms'**
  String get symptoms;

  /// No description provided for @causes.
  ///
  /// In en, this message translates to:
  /// **'Causes & Transmission'**
  String get causes;

  /// No description provided for @prevention.
  ///
  /// In en, this message translates to:
  /// **'Preventive Cultural Practices'**
  String get prevention;

  /// No description provided for @management.
  ///
  /// In en, this message translates to:
  /// **'General Management & Control'**
  String get management;

  /// No description provided for @healthyPlant.
  ///
  /// In en, this message translates to:
  /// **'Healthy Plant Leaf'**
  String get healthyPlant;

  /// No description provided for @consultKvk.
  ///
  /// In en, this message translates to:
  /// **'Consult Krishi Vigyan Kendra (KVK) before using chemical treatments.'**
  String get consultKvk;

  /// No description provided for @diseaseDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer: AI disease diagnosis provides advisory guidance only. Always confirm with an agronomist before spraying chemicals.'**
  String get diseaseDisclaimer;

  /// No description provided for @priceTitle.
  ///
  /// In en, this message translates to:
  /// **'Mandi Price Trends'**
  String get priceTitle;

  /// No description provided for @priceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Agmarknet market rates and 7-30 day price trend predictions'**
  String get priceSubtitle;

  /// No description provided for @selectCommodity.
  ///
  /// In en, this message translates to:
  /// **'Select Commodity'**
  String get selectCommodity;

  /// No description provided for @selectMarket.
  ///
  /// In en, this message translates to:
  /// **'Select Mandi / Market'**
  String get selectMarket;

  /// No description provided for @selectState.
  ///
  /// In en, this message translates to:
  /// **'Select State'**
  String get selectState;

  /// No description provided for @currentPrice.
  ///
  /// In en, this message translates to:
  /// **'Current Modal Price'**
  String get currentPrice;

  /// No description provided for @forecast7Days.
  ///
  /// In en, this message translates to:
  /// **'7-Day Forecast'**
  String get forecast7Days;

  /// No description provided for @forecast30Days.
  ///
  /// In en, this message translates to:
  /// **'30-Day Forecast'**
  String get forecast30Days;

  /// No description provided for @trendBadge.
  ///
  /// In en, this message translates to:
  /// **'Price Trend'**
  String get trendBadge;

  /// No description provided for @trendRising.
  ///
  /// In en, this message translates to:
  /// **'Rising Trend'**
  String get trendRising;

  /// No description provided for @trendFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling Trend'**
  String get trendFalling;

  /// No description provided for @trendStable.
  ///
  /// In en, this message translates to:
  /// **'Stable Price'**
  String get trendStable;

  /// No description provided for @pricePerQuintal.
  ///
  /// In en, this message translates to:
  /// **'₹ / Quintal'**
  String get pricePerQuintal;

  /// No description provided for @pastPricesChart.
  ///
  /// In en, this message translates to:
  /// **'Historical & Forecast Price Chart'**
  String get pastPricesChart;

  /// No description provided for @priceDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Notice: Mandi price predictions are statistical estimates. Real market arrivals dictate daily auction prices.'**
  String get priceDisclaimer;

  /// No description provided for @irrigationTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Irrigation Advisory'**
  String get irrigationTitle;

  /// No description provided for @irrigationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Water scheduling based on soil moisture and weather forecast'**
  String get irrigationSubtitle;

  /// No description provided for @selectCrop.
  ///
  /// In en, this message translates to:
  /// **'Select Cultivated Crop'**
  String get selectCrop;

  /// No description provided for @soilMoistureLevel.
  ///
  /// In en, this message translates to:
  /// **'Current Soil Moisture (%)'**
  String get soilMoistureLevel;

  /// No description provided for @getAdviceButton.
  ///
  /// In en, this message translates to:
  /// **'Get Irrigation Advisory'**
  String get getAdviceButton;

  /// No description provided for @adviceStatus.
  ///
  /// In en, this message translates to:
  /// **'Recommended Action'**
  String get adviceStatus;

  /// No description provided for @irrigateNow.
  ///
  /// In en, this message translates to:
  /// **'Irrigate Now'**
  String get irrigateNow;

  /// No description provided for @irrigateLater.
  ///
  /// In en, this message translates to:
  /// **'Irrigate Later'**
  String get irrigateLater;

  /// No description provided for @noIrrigationNeeded.
  ///
  /// In en, this message translates to:
  /// **'No Irrigation Needed'**
  String get noIrrigationNeeded;

  /// No description provided for @reasons.
  ///
  /// In en, this message translates to:
  /// **'Agronomic Rationale'**
  String get reasons;

  /// No description provided for @irrigationDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Notice: This advisory is for decision assistance only and does not control automated pumps. Check soil moisture in person before irrigating.'**
  String get irrigationDisclaimer;

  /// No description provided for @weatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather Information'**
  String get weatherTitle;

  /// No description provided for @currentWeather.
  ///
  /// In en, this message translates to:
  /// **'Current Conditions'**
  String get currentWeather;

  /// No description provided for @fiveDayForecast.
  ///
  /// In en, this message translates to:
  /// **'5-Day Agricultural Forecast'**
  String get fiveDayForecast;

  /// No description provided for @feelsLike.
  ///
  /// In en, this message translates to:
  /// **'Feels Like'**
  String get feelsLike;

  /// No description provided for @windSpeed.
  ///
  /// In en, this message translates to:
  /// **'Wind Speed'**
  String get windSpeed;

  /// No description provided for @airPressure.
  ///
  /// In en, this message translates to:
  /// **'Atmospheric Pressure'**
  String get airPressure;

  /// No description provided for @cloudCover.
  ///
  /// In en, this message translates to:
  /// **'Cloud Cover'**
  String get cloudCover;

  /// No description provided for @refreshWeather.
  ///
  /// In en, this message translates to:
  /// **'Refresh Forecast'**
  String get refreshWeather;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Detect Current GPS Location'**
  String get useMyLocation;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Agri Mitra Chatbot'**
  String get chatTitle;

  /// No description provided for @chatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask farming queries in English, Marathi, or Hindi'**
  String get chatSubtitle;

  /// No description provided for @chatPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Ask a question about crops, pests, fertilizers...'**
  String get chatPlaceholder;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @typingIndicator.
  ///
  /// In en, this message translates to:
  /// **'Agri Mitra is typing advice...'**
  String get typingIndicator;

  /// No description provided for @suggestedQuestions.
  ///
  /// In en, this message translates to:
  /// **'Suggested Questions'**
  String get suggestedQuestions;

  /// No description provided for @chatDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI gives general advice only. Consult local agricultural officers for professional decisions.'**
  String get chatDisclaimer;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get settingsTitle;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Application Language'**
  String get selectLanguage;

  /// No description provided for @serverConfig.
  ///
  /// In en, this message translates to:
  /// **'Backend API Server'**
  String get serverConfig;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Backend Server Base URL'**
  String get serverUrl;

  /// No description provided for @serverHint.
  ///
  /// In en, this message translates to:
  /// **'e.g., http://10.0.2.2:5000 (emulator) or http://192.168.1.X:5000 (phone)'**
  String get serverHint;

  /// No description provided for @testConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Server Connection'**
  String get testConnection;

  /// No description provided for @connectionSuccess.
  ///
  /// In en, this message translates to:
  /// **'Successfully connected to Agrisora Backend!'**
  String get connectionSuccess;

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to backend server. Verify IP and port.'**
  String get connectionFailed;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About Agrisora'**
  String get aboutApp;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Agrisora is a complete decision-support system designed to empower Indian farmers with Machine Learning crop recommendations, CNN plant leaf disease diagnostics, Agmarknet price trend forecasts, weather-guided irrigation, and multi-lingual Gemini AI guidance.'**
  String get aboutDescription;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Login to continue to Agrisora'**
  String get loginSubtitle;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your Agrisora account'**
  String get createAccount;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLabel;

  /// No description provided for @mobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number (optional)'**
  String get mobileLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPasswordLabel;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginButton;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get registerButton;

  /// No description provided for @registerNow.
  ///
  /// In en, this message translates to:
  /// **'Register Now'**
  String get registerNow;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Login'**
  String get alreadyHaveAccount;

  /// No description provided for @passwordRules.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters with a letter and a number.'**
  String get passwordRules;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordMismatch;

  /// No description provided for @mobileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number.'**
  String get mobileInvalid;

  /// No description provided for @emailAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists.'**
  String get emailAlreadyRegistered;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get invalidCredentials;

  /// No description provided for @requestFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not complete that request. Check your connection and try again.'**
  String get requestFailed;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @registrationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Your account was created. Please log in.'**
  String get registrationSuccess;

  /// No description provided for @logoutConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to logout?'**
  String get logoutConfirmation;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @accountInformation.
  ///
  /// In en, this message translates to:
  /// **'Account information'**
  String get accountInformation;

  /// No description provided for @accountId.
  ///
  /// In en, this message translates to:
  /// **'Account ID'**
  String get accountId;

  /// No description provided for @profileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile information is currently unavailable.'**
  String get profileUnavailable;

  /// No description provided for @notProvided.
  ///
  /// In en, this message translates to:
  /// **'Not provided'**
  String get notProvided;

  /// No description provided for @appTheme.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get appTheme;

  /// No description provided for @appThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how Agrisora looks on your device'**
  String get appThemeSubtitle;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @savedCrops.
  ///
  /// In en, this message translates to:
  /// **'Saved Crops'**
  String get savedCrops;

  /// No description provided for @wateringTasks.
  ///
  /// In en, this message translates to:
  /// **'Watering Tasks'**
  String get wateringTasks;

  /// No description provided for @expensesProfit.
  ///
  /// In en, this message translates to:
  /// **'Expenses & Profit'**
  String get expensesProfit;

  /// No description provided for @farmerMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Farmer Marketplace'**
  String get farmerMarketplace;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @weatherUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weather unavailable'**
  String get weatherUnavailable;

  /// No description provided for @recommendTab.
  ///
  /// In en, this message translates to:
  /// **'Recommend'**
  String get recommendTab;

  /// No description provided for @myCropsTab.
  ///
  /// In en, this message translates to:
  /// **'My Crops'**
  String get myCropsTab;

  /// No description provided for @addCrop.
  ///
  /// In en, this message translates to:
  /// **'Add Crop'**
  String get addCrop;

  /// No description provided for @saveCropToFarm.
  ///
  /// In en, this message translates to:
  /// **'Save Crop to Farm'**
  String get saveCropToFarm;

  /// No description provided for @updateCrop.
  ///
  /// In en, this message translates to:
  /// **'Update Crop'**
  String get updateCrop;

  /// No description provided for @cropNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop Name *'**
  String get cropNameLabel;

  /// No description provided for @seasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get seasonLabel;

  /// No description provided for @areaAcresLabel.
  ///
  /// In en, this message translates to:
  /// **'Area (Acres) *'**
  String get areaAcresLabel;

  /// No description provided for @statusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get statusLabel;

  /// No description provided for @soilTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Soil Type'**
  String get soilTypeLabel;

  /// No description provided for @plantingDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Planting Date'**
  String get plantingDateLabel;

  /// No description provided for @careNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Care Notes'**
  String get careNotesLabel;

  /// No description provided for @noCropsSaved.
  ///
  /// In en, this message translates to:
  /// **'No crops saved yet.'**
  String get noCropsSaved;

  /// No description provided for @noCropsSavedHint.
  ///
  /// In en, this message translates to:
  /// **'Save a recommended crop or tap \"Add Crop\" to track your active and planned crops.'**
  String get noCropsSavedHint;

  /// No description provided for @scanLeafTab.
  ///
  /// In en, this message translates to:
  /// **'Scan Leaf'**
  String get scanLeafTab;

  /// No description provided for @historyTab.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTab;

  /// No description provided for @noLeafSelected.
  ///
  /// In en, this message translates to:
  /// **'No leaf image selected'**
  String get noLeafSelected;

  /// No description provided for @photoTipText.
  ///
  /// In en, this message translates to:
  /// **'Photo Tip: Capture one close-up leaf in bright natural light, hold steady in focus, and keep hands or shadows off the leaf.'**
  String get photoTipText;

  /// No description provided for @topPossibilities.
  ///
  /// In en, this message translates to:
  /// **'Top 3 Possibilities'**
  String get topPossibilities;

  /// No description provided for @mostLikelyPrefix.
  ///
  /// In en, this message translates to:
  /// **'Most Likely'**
  String get mostLikelyPrefix;

  /// No description provided for @noScansRecorded.
  ///
  /// In en, this message translates to:
  /// **'No leaf scans recorded yet.'**
  String get noScansRecorded;

  /// No description provided for @noScansRecordedHint.
  ///
  /// In en, this message translates to:
  /// **'Analyze a leaf photo in the Scan Leaf tab to save detections automatically.'**
  String get noScansRecordedHint;

  /// No description provided for @advisoryTab.
  ///
  /// In en, this message translates to:
  /// **'Advisory'**
  String get advisoryTab;

  /// No description provided for @schedulesTab.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get schedulesTab;

  /// No description provided for @addSchedule.
  ///
  /// In en, this message translates to:
  /// **'Add Schedule'**
  String get addSchedule;

  /// No description provided for @setWateringSchedule.
  ///
  /// In en, this message translates to:
  /// **'Set Watering Schedule'**
  String get setWateringSchedule;

  /// No description provided for @updateWateringSchedule.
  ///
  /// In en, this message translates to:
  /// **'Update Watering Schedule'**
  String get updateWateringSchedule;

  /// No description provided for @scheduleThisIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Schedule This Irrigation'**
  String get scheduleThisIrrigation;

  /// No description provided for @noSchedulesYet.
  ///
  /// In en, this message translates to:
  /// **'No watering schedules set yet.'**
  String get noSchedulesYet;

  /// No description provided for @noSchedulesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Add Schedule\" to set crop watering dates, times, intervals, and care notes.'**
  String get noSchedulesHint;

  /// No description provided for @allRegionalMandis.
  ///
  /// In en, this message translates to:
  /// **'All Major Regional Mandis'**
  String get allRegionalMandis;

  /// No description provided for @actualBadge.
  ///
  /// In en, this message translates to:
  /// **'ACTUAL'**
  String get actualBadge;

  /// No description provided for @predictedBadge.
  ///
  /// In en, this message translates to:
  /// **'PREDICTED'**
  String get predictedBadge;

  /// No description provided for @actualMandiPriceLegend.
  ///
  /// In en, this message translates to:
  /// **'Actual Mandi Price'**
  String get actualMandiPriceLegend;

  /// No description provided for @predictedForecastLegend.
  ///
  /// In en, this message translates to:
  /// **'ML Predicted (+7d / +30d)'**
  String get predictedForecastLegend;

  /// No description provided for @rainProbabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Rain probability'**
  String get rainProbabilityLabel;

  /// No description provided for @noRainShort.
  ///
  /// In en, this message translates to:
  /// **'No Rain'**
  String get noRainShort;

  /// No description provided for @expensesTab.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get expensesTab;

  /// No description provided for @profitLossTab.
  ///
  /// In en, this message translates to:
  /// **'Profit & Loss'**
  String get profitLossTab;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add Expense'**
  String get addExpense;

  /// No description provided for @editExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit Farm Expense'**
  String get editExpense;

  /// No description provided for @totalFarmExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total Farm Expenses'**
  String get totalFarmExpenses;

  /// No description provided for @noExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No farm expenses recorded yet.'**
  String get noExpensesYet;

  /// No description provided for @noExpensesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Add Expense\" to track seeds, fertilizers, labor, and irrigation costs in INR.'**
  String get noExpensesHint;

  /// No description provided for @profitEstimatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Yield & Profit Estimator (INR)'**
  String get profitEstimatorTitle;

  /// No description provided for @profitEstimatorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Combines your saved farm expenses with expected harvest yield and selling price.'**
  String get profitEstimatorSubtitle;

  /// No description provided for @calculateProfitLoss.
  ///
  /// In en, this message translates to:
  /// **'Calculate Profit & Loss'**
  String get calculateProfitLoss;

  /// No description provided for @estimatedNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated Net Profit'**
  String get estimatedNetProfit;

  /// No description provided for @estimatedNetLoss.
  ///
  /// In en, this message translates to:
  /// **'Estimated Net Loss'**
  String get estimatedNetLoss;

  /// No description provided for @grossRevenue.
  ///
  /// In en, this message translates to:
  /// **'Gross Revenue'**
  String get grossRevenue;

  /// No description provided for @savedFarmExpenses.
  ///
  /// In en, this message translates to:
  /// **'Saved Farm Expenses'**
  String get savedFarmExpenses;

  /// No description provided for @additionalCost.
  ///
  /// In en, this message translates to:
  /// **'Additional Cost'**
  String get additionalCost;

  /// No description provided for @totalExpenses.
  ///
  /// In en, this message translates to:
  /// **'Total Expenses'**
  String get totalExpenses;

  /// No description provided for @roiLabel.
  ///
  /// In en, this message translates to:
  /// **'Return on Investment (ROI)'**
  String get roiLabel;

  /// No description provided for @breakEvenPrice.
  ///
  /// In en, this message translates to:
  /// **'Break-Even Price / Unit'**
  String get breakEvenPrice;

  /// No description provided for @sellProduce.
  ///
  /// In en, this message translates to:
  /// **'Sell Produce'**
  String get sellProduce;

  /// No description provided for @searchMarketplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Search crops, farmers, or locations...'**
  String get searchMarketplaceHint;

  /// No description provided for @listProduceTitle.
  ///
  /// In en, this message translates to:
  /// **'List Produce for Sale'**
  String get listProduceTitle;

  /// No description provided for @editListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Listing'**
  String get editListingTitle;

  /// No description provided for @sellerInformation.
  ///
  /// In en, this message translates to:
  /// **'Seller Information'**
  String get sellerInformation;

  /// No description provided for @contactSeller.
  ///
  /// In en, this message translates to:
  /// **'Contact Seller'**
  String get contactSeller;

  /// No description provided for @noListingsMatch.
  ///
  /// In en, this message translates to:
  /// **'No marketplace listings match your search.'**
  String get noListingsMatch;

  /// No description provided for @noMyListingsYet.
  ///
  /// In en, this message translates to:
  /// **'You have not listed any produce yet.'**
  String get noMyListingsYet;

  /// No description provided for @marketplaceEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Sell Produce\" to publish crops directly for buyers and businesses.'**
  String get marketplaceEmptyHint;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @allFilter.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allFilter;

  /// No description provided for @unreadFilter.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unreadFilter;

  /// No description provided for @noUnreadNotifications.
  ///
  /// In en, this message translates to:
  /// **'No unread notifications.'**
  String get noUnreadNotifications;

  /// No description provided for @allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You are all caught up!'**
  String get allCaughtUp;

  /// No description provided for @markAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark as read'**
  String get markAsRead;

  /// No description provided for @markAsUnread.
  ///
  /// In en, this message translates to:
  /// **'Mark as unread'**
  String get markAsUnread;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @notificationsAndReminders.
  ///
  /// In en, this message translates to:
  /// **'Notifications & Reminders'**
  String get notificationsAndReminders;

  /// No description provided for @locationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationLabel;

  /// No description provided for @takeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Profile Photo'**
  String get takeProfilePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navMyCrops.
  ///
  /// In en, this message translates to:
  /// **'My Crops'**
  String get navMyCrops;

  /// No description provided for @navAiAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get navAiAssistant;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @drawerDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get drawerDashboard;

  /// No description provided for @drawerCropRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Crop Recommendation'**
  String get drawerCropRecommendation;

  /// No description provided for @drawerDiseaseDetection.
  ///
  /// In en, this message translates to:
  /// **'Crop Disease Detection'**
  String get drawerDiseaseDetection;

  /// No description provided for @drawerMyCropHistory.
  ///
  /// In en, this message translates to:
  /// **'My Crop History'**
  String get drawerMyCropHistory;

  /// No description provided for @drawerDiseaseHistory.
  ///
  /// In en, this message translates to:
  /// **'Disease Scan History'**
  String get drawerDiseaseHistory;

  /// No description provided for @drawerWeatherInfo.
  ///
  /// In en, this message translates to:
  /// **'Weather Information'**
  String get drawerWeatherInfo;

  /// No description provided for @drawerFarmingCalendar.
  ///
  /// In en, this message translates to:
  /// **'Farming Calendar & Tasks'**
  String get drawerFarmingCalendar;

  /// No description provided for @drawerIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Irrigation Management'**
  String get drawerIrrigation;

  /// No description provided for @drawerExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expense Management'**
  String get drawerExpenses;

  /// No description provided for @drawerProfitCalculator.
  ///
  /// In en, this message translates to:
  /// **'Profit Calculator'**
  String get drawerProfitCalculator;

  /// No description provided for @drawerPricePrediction.
  ///
  /// In en, this message translates to:
  /// **'Market Price Prediction'**
  String get drawerPricePrediction;

  /// No description provided for @drawerMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get drawerMarketplace;

  /// No description provided for @drawerNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get drawerNotifications;

  /// No description provided for @drawerLanguageSettings.
  ///
  /// In en, this message translates to:
  /// **'Language Settings'**
  String get drawerLanguageSettings;

  /// No description provided for @drawerThemeSettings.
  ///
  /// In en, this message translates to:
  /// **'Theme Settings'**
  String get drawerThemeSettings;

  /// No description provided for @drawerHelpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get drawerHelpSupport;

  /// No description provided for @drawerAbout.
  ///
  /// In en, this message translates to:
  /// **'About Agrisora'**
  String get drawerAbout;

  /// No description provided for @helpSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupportTitle;

  /// No description provided for @helpSupportBody.
  ///
  /// In en, this message translates to:
  /// **'1. Use Auto-Fill Weather on Crop Recommendation to fetch live temperature & humidity.\n2. For Disease Detection, select your plant first and capture one well-lit leaf photo.\n3. Ask AI Agri Mitra any question in English, Marathi, or Hindi.\n4. Configure your local Flask server IP under Settings if offline.\n5. Always consult your nearest Krishi Vigyan Kendra (KVK) before chemical sprays.'**
  String get helpSupportBody;

  /// No description provided for @closeLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeLabel;

  /// No description provided for @okLabel.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get okLabel;

  /// No description provided for @confirmLogoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Logout'**
  String get confirmLogoutTitle;

  /// No description provided for @confirmLogoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get confirmLogoutMessage;

  /// No description provided for @cropCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get cropCategoryLabel;

  /// No description provided for @suitableSeasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Suitable Season'**
  String get suitableSeasonLabel;

  /// No description provided for @soilSuitabilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Soil Suitability'**
  String get soilSuitabilityLabel;

  /// No description provided for @waterLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Water Level'**
  String get waterLevelLabel;

  /// No description provided for @growingDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Growing Duration'**
  String get growingDurationLabel;

  /// No description provided for @expectedYieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Yield'**
  String get expectedYieldLabel;

  /// No description provided for @estimatedPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Est. Market Price'**
  String get estimatedPriceLabel;

  /// No description provided for @aiExplanationLabel.
  ///
  /// In en, this message translates to:
  /// **'AI Recommendation Insight'**
  String get aiExplanationLabel;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @cropOverview.
  ///
  /// In en, this message translates to:
  /// **'Crop Overview'**
  String get cropOverview;

  /// No description provided for @growingRequirements.
  ///
  /// In en, this message translates to:
  /// **'Growing Requirements'**
  String get growingRequirements;

  /// No description provided for @soilPreparation.
  ///
  /// In en, this message translates to:
  /// **'Soil Preparation'**
  String get soilPreparation;

  /// No description provided for @sowingInfo.
  ///
  /// In en, this message translates to:
  /// **'Sowing Information'**
  String get sowingInfo;

  /// No description provided for @waterManagement.
  ///
  /// In en, this message translates to:
  /// **'Water Management'**
  String get waterManagement;

  /// No description provided for @fertilizerRecommendations.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer Recommendations'**
  String get fertilizerRecommendations;

  /// No description provided for @diseasesPrevention.
  ///
  /// In en, this message translates to:
  /// **'Common Diseases & Prevention'**
  String get diseasesPrevention;

  /// No description provided for @harvestingInfo.
  ///
  /// In en, this message translates to:
  /// **'Harvesting Information'**
  String get harvestingInfo;

  /// No description provided for @cropSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Crop saved! View it in My Crops.'**
  String get cropSavedMsg;

  /// No description provided for @cropUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Crop updated!'**
  String get cropUpdatedMsg;

  /// No description provided for @cropRemovedMsg.
  ///
  /// In en, this message translates to:
  /// **'Crop removed.'**
  String get cropRemovedMsg;

  /// No description provided for @enterCropAndArea.
  ///
  /// In en, this message translates to:
  /// **'Please enter crop name and area.'**
  String get enterCropAndArea;

  /// No description provided for @validPositiveArea.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive area in acres.'**
  String get validPositiveArea;

  /// No description provided for @saveThisCrop.
  ///
  /// In en, this message translates to:
  /// **'Save this crop'**
  String get saveThisCrop;

  /// No description provided for @soilPrefix.
  ///
  /// In en, this message translates to:
  /// **'Soil'**
  String get soilPrefix;

  /// No description provided for @plantedPrefix.
  ///
  /// In en, this message translates to:
  /// **'Planted'**
  String get plantedPrefix;

  /// No description provided for @areaUnitAcres.
  ///
  /// In en, this message translates to:
  /// **'acres'**
  String get areaUnitAcres;

  /// No description provided for @seasonKharif.
  ///
  /// In en, this message translates to:
  /// **'Kharif'**
  String get seasonKharif;

  /// No description provided for @seasonRabi.
  ///
  /// In en, this message translates to:
  /// **'Rabi'**
  String get seasonRabi;

  /// No description provided for @seasonZaid.
  ///
  /// In en, this message translates to:
  /// **'Zaid'**
  String get seasonZaid;

  /// No description provided for @seasonPerennial.
  ///
  /// In en, this message translates to:
  /// **'Perennial'**
  String get seasonPerennial;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get statusPlanned;

  /// No description provided for @statusHarvested.
  ///
  /// In en, this message translates to:
  /// **'Harvested'**
  String get statusHarvested;

  /// No description provided for @dataEstimateNote.
  ///
  /// In en, this message translates to:
  /// **'Estimates and agronomic guidance are for decision support.'**
  String get dataEstimateNote;

  /// No description provided for @selectPlantLabel.
  ///
  /// In en, this message translates to:
  /// **'Select Plant (Improves accuracy)'**
  String get selectPlantLabel;

  /// No description provided for @autoDetectPlant.
  ///
  /// In en, this message translates to:
  /// **'Not sure / Auto-detect'**
  String get autoDetectPlant;

  /// No description provided for @uploadScanError.
  ///
  /// In en, this message translates to:
  /// **'Failed to analyze leaf image. Please try again.'**
  String get uploadScanError;

  /// No description provided for @imagePickError.
  ///
  /// In en, this message translates to:
  /// **'Could not select image. Please try again.'**
  String get imagePickError;

  /// No description provided for @cropNameRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop Name *'**
  String get cropNameRequiredLabel;

  /// No description provided for @dateRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Date *'**
  String get dateRequiredLabel;

  /// No description provided for @timeRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Time *'**
  String get timeRequiredLabel;

  /// No description provided for @everyDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Every (Days) *'**
  String get everyDaysLabel;

  /// No description provided for @durationMinsLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration (Mins) *'**
  String get durationMinsLabel;

  /// No description provided for @irrigationNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop Care Instructions / Notes'**
  String get irrigationNotesLabel;

  /// No description provided for @scheduleSavedMsg.
  ///
  /// In en, this message translates to:
  /// **'Watering schedule saved!'**
  String get scheduleSavedMsg;

  /// No description provided for @scheduleUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Schedule updated!'**
  String get scheduleUpdatedMsg;

  /// No description provided for @scheduleDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Schedule deleted.'**
  String get scheduleDeletedMsg;

  /// No description provided for @fillRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all required fields.'**
  String get fillRequiredFields;

  /// No description provided for @everyDaysShort.
  ///
  /// In en, this message translates to:
  /// **'Every {days}d'**
  String everyDaysShort(String days);

  /// No description provided for @minsShort.
  ///
  /// In en, this message translates to:
  /// **'{mins}m'**
  String minsShort(String mins);

  /// No description provided for @filterByCropHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by Crop Name (leave empty for all)'**
  String get filterByCropHint;

  /// No description provided for @expenseTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Title *'**
  String get expenseTitleLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @cropOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Crop Name (optional)'**
  String get cropOptionalLabel;

  /// No description provided for @amountInrLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (₹ INR) *'**
  String get amountInrLabel;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @notesOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesOptionalLabel;

  /// No description provided for @deleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Expense'**
  String get deleteExpenseTitle;

  /// No description provided for @deleteExpenseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"?'**
  String deleteExpenseConfirm(String title);

  /// No description provided for @expenseAddedMsg.
  ///
  /// In en, this message translates to:
  /// **'Expense recorded!'**
  String get expenseAddedMsg;

  /// No description provided for @expenseUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Expense updated!'**
  String get expenseUpdatedMsg;

  /// No description provided for @expenseDeletedMsg.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted.'**
  String get expenseDeletedMsg;

  /// No description provided for @enterTitleAndAmount.
  ///
  /// In en, this message translates to:
  /// **'Please enter expense title and valid positive amount.'**
  String get enterTitleAndAmount;

  /// No description provided for @enterYieldAndPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter valid expected yield and selling price.'**
  String get enterYieldAndPrice;

  /// No description provided for @expectedYieldInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Yield (Quintals / Units) *'**
  String get expectedYieldInputLabel;

  /// No description provided for @expectedPriceInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Expected Selling Price (₹ / Unit) *'**
  String get expectedPriceInputLabel;

  /// No description provided for @additionalCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Additional Harvest / Transport Cost (₹)'**
  String get additionalCostLabel;

  /// No description provided for @catSeeds.
  ///
  /// In en, this message translates to:
  /// **'Seeds'**
  String get catSeeds;

  /// No description provided for @catFertilizers.
  ///
  /// In en, this message translates to:
  /// **'Fertilizers'**
  String get catFertilizers;

  /// No description provided for @catPesticides.
  ///
  /// In en, this message translates to:
  /// **'Pesticides'**
  String get catPesticides;

  /// No description provided for @catIrrigation.
  ///
  /// In en, this message translates to:
  /// **'Irrigation'**
  String get catIrrigation;

  /// No description provided for @catLabor.
  ///
  /// In en, this message translates to:
  /// **'Labor'**
  String get catLabor;

  /// No description provided for @catEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get catEquipment;

  /// No description provided for @catTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get catTransport;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @allListingsTab.
  ///
  /// In en, this message translates to:
  /// **'All Listings'**
  String get allListingsTab;

  /// No description provided for @myListingsTab.
  ///
  /// In en, this message translates to:
  /// **'My Listings'**
  String get myListingsTab;

  /// No description provided for @mineBadge.
  ///
  /// In en, this message translates to:
  /// **'Mine'**
  String get mineBadge;

  /// No description provided for @deleteListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Listing'**
  String get deleteListingTitle;

  /// No description provided for @deleteListingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\"?'**
  String deleteListingConfirm(String title);

  /// No description provided for @sellerPhoneUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Seller phone number not provided on profile.'**
  String get sellerPhoneUnavailable;

  /// No description provided for @productTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Product Title *'**
  String get productTitleLabel;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity *'**
  String get quantityLabel;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit *'**
  String get unitLabel;

  /// No description provided for @pricePerUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Price per Unit (₹ INR) *'**
  String get pricePerUnitLabel;

  /// No description provided for @qualityDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Quality & Harvest Details'**
  String get qualityDetailsLabel;

  /// No description provided for @fillTitleQtyPrice.
  ///
  /// In en, this message translates to:
  /// **'Please enter valid title, quantity, and price.'**
  String get fillTitleQtyPrice;

  /// No description provided for @catGrains.
  ///
  /// In en, this message translates to:
  /// **'Grains'**
  String get catGrains;

  /// No description provided for @catVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get catVegetables;

  /// No description provided for @catFruits.
  ///
  /// In en, this message translates to:
  /// **'Fruits'**
  String get catFruits;

  /// No description provided for @catPulses.
  ///
  /// In en, this message translates to:
  /// **'Pulses'**
  String get catPulses;

  /// No description provided for @catOilseeds.
  ///
  /// In en, this message translates to:
  /// **'Oilseeds'**
  String get catOilseeds;

  /// No description provided for @catSpices.
  ///
  /// In en, this message translates to:
  /// **'Spices'**
  String get catSpices;

  /// No description provided for @catCottonFiber.
  ///
  /// In en, this message translates to:
  /// **'Cotton & Fiber'**
  String get catCottonFiber;

  /// No description provided for @catSeedsSaplings.
  ///
  /// In en, this message translates to:
  /// **'Seeds & Saplings'**
  String get catSeedsSaplings;

  /// No description provided for @publishedMarketplaceMsg.
  ///
  /// In en, this message translates to:
  /// **'Produce listed on Marketplace!'**
  String get publishedMarketplaceMsg;

  /// No description provided for @listingUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Listing updated!'**
  String get listingUpdatedMsg;

  /// No description provided for @listingRemovedMsg.
  ///
  /// In en, this message translates to:
  /// **'Listing removed.'**
  String get listingRemovedMsg;

  /// No description provided for @allStates.
  ///
  /// In en, this message translates to:
  /// **'All States'**
  String get allStates;

  /// No description provided for @clearConversationTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Conversation'**
  String get clearConversationTitle;

  /// No description provided for @clearConversationConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete your saved chat history?'**
  String get clearConversationConfirm;

  /// No description provided for @chatClearedMsg.
  ///
  /// In en, this message translates to:
  /// **'Conversation history cleared.'**
  String get chatClearedMsg;

  /// No description provided for @historyLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load history.'**
  String get historyLoadError;

  /// No description provided for @emulatorChip.
  ///
  /// In en, this message translates to:
  /// **'Android Emulator (10.0.2.2)'**
  String get emulatorChip;

  /// No description provided for @localhostChip.
  ///
  /// In en, this message translates to:
  /// **'Localhost (127.0.0.1)'**
  String get localhostChip;

  /// No description provided for @aboutVersionFooter.
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0 (Production Ready)\nBuilt with Flutter (Dart) & Python Flask'**
  String get aboutVersionFooter;

  /// No description provided for @refreshLabel.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refreshLabel;

  /// No description provided for @mobileRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number *'**
  String get mobileRequiredLabel;

  /// No description provided for @villageTalukaLabel.
  ///
  /// In en, this message translates to:
  /// **'Village / Taluka'**
  String get villageTalukaLabel;

  /// No description provided for @districtLabel.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtLabel;

  /// No description provided for @stateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get stateLabel;

  /// No description provided for @profileUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Profile updated!'**
  String get profileUpdatedMsg;

  /// No description provided for @profilePhotoUpdatedMsg.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated!'**
  String get profilePhotoUpdatedMsg;

  /// No description provided for @refreshFailedPrefix.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed: {reason}'**
  String refreshFailedPrefix(String reason);

  /// No description provided for @allNotificationsReadMsg.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read.'**
  String get allNotificationsReadMsg;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'An Intelligent Agriculture Assistant'**
  String get appTagline;

  /// No description provided for @selectLanguagePrompt.
  ///
  /// In en, this message translates to:
  /// **'Choose Your Preferred Language'**
  String get selectLanguagePrompt;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @welcomeTagline.
  ///
  /// In en, this message translates to:
  /// **'AI-Based Crop Disease Prediction & Smart Farming Assistant'**
  String get welcomeTagline;

  /// No description provided for @farmerPortal.
  ///
  /// In en, this message translates to:
  /// **'Farmer Portal'**
  String get farmerPortal;

  /// No description provided for @adminPortal.
  ///
  /// In en, this message translates to:
  /// **'Admin Portal'**
  String get adminPortal;

  /// No description provided for @farmerSignIn.
  ///
  /// In en, this message translates to:
  /// **'Farmer Sign In'**
  String get farmerSignIn;

  /// No description provided for @farmerLoginHeading.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back, Farmer!'**
  String get farmerLoginHeading;

  /// No description provided for @farmerLoginDesc.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your email to access your crop advisory dashboard'**
  String get farmerLoginDesc;

  /// No description provided for @emailPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. farmer@example.com'**
  String get emailPlaceholder;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// No description provided for @signInAsFarmer.
  ///
  /// In en, this message translates to:
  /// **'Sign In as Farmer'**
  String get signInAsFarmer;

  /// No description provided for @dontHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get dontHaveAccount;

  /// No description provided for @farmerRegistrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Farmer Registration'**
  String get farmerRegistrationTitle;

  /// No description provided for @createFarmerAccountHeading.
  ///
  /// In en, this message translates to:
  /// **'Create Your Farmer Account'**
  String get createFarmerAccountHeading;

  /// No description provided for @farmerRegisterDesc.
  ///
  /// In en, this message translates to:
  /// **'Register with your details to access personalized AI farming assistance'**
  String get farmerRegisterDesc;

  /// No description provided for @fullNameRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name *'**
  String get fullNameRequiredLabel;

  /// No description provided for @namePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ramesh Patil'**
  String get namePlaceholder;

  /// No description provided for @emailRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address *'**
  String get emailRequiredLabel;

  /// No description provided for @villagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Niphad'**
  String get villagePlaceholder;

  /// No description provided for @districtPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Nashik'**
  String get districtPlaceholder;

  /// No description provided for @completeRegistration.
  ///
  /// In en, this message translates to:
  /// **'Complete Farmer Registration'**
  String get completeRegistration;

  /// No description provided for @alreadyRegisteredPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already registered?'**
  String get alreadyRegisteredPrompt;

  /// No description provided for @farmerLoginLink.
  ///
  /// In en, this message translates to:
  /// **'Farmer Login'**
  String get farmerLoginLink;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get resetPasswordTitle;

  /// No description provided for @forgotPasswordHeading.
  ///
  /// In en, this message translates to:
  /// **'Forgot Your Password?'**
  String get forgotPasswordHeading;

  /// No description provided for @forgotPasswordDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email address and we will send you a secure link to reset your password.'**
  String get forgotPasswordDesc;

  /// No description provided for @emailSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Email Sent'**
  String get emailSentTitle;

  /// No description provided for @emailSentDesc.
  ///
  /// In en, this message translates to:
  /// **'If an account exists with {email}, you will receive an email shortly with reset instructions.'**
  String emailSentDesc(String email);

  /// No description provided for @registeredEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Registered Email Address'**
  String get registeredEmailLabel;

  /// No description provided for @sendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset Link'**
  String get sendResetLink;

  /// No description provided for @returnToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Return to Sign In'**
  String get returnToSignIn;

  /// No description provided for @administratorAccess.
  ///
  /// In en, this message translates to:
  /// **'Administrator Access'**
  String get administratorAccess;

  /// No description provided for @adminSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Authorized agricultural department and administration personnel only'**
  String get adminSubtitle;

  /// No description provided for @adminNotice.
  ///
  /// In en, this message translates to:
  /// **'Public registration is disabled for administrators. Credentials must be provisioned via the secure backend console.'**
  String get adminNotice;

  /// No description provided for @adminEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Administrator Email'**
  String get adminEmailLabel;

  /// No description provided for @verifyAccessAdmin.
  ///
  /// In en, this message translates to:
  /// **'Verify & Access Admin Dashboard'**
  String get verifyAccessAdmin;

  /// No description provided for @accountDeactivated.
  ///
  /// In en, this message translates to:
  /// **'Account Deactivated'**
  String get accountDeactivated;

  /// No description provided for @accountDeactivatedDesc.
  ///
  /// In en, this message translates to:
  /// **'Your Agrisora account has been disabled or suspended by the administrator. Please contact your local agricultural center or system administrator for assistance.'**
  String get accountDeactivatedDesc;

  /// No description provided for @backToLoginPortal.
  ///
  /// In en, this message translates to:
  /// **'Back to Login Portal'**
  String get backToLoginPortal;

  /// No description provided for @adminDashboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminDashboardTitle;

  /// No description provided for @refreshData.
  ///
  /// In en, this message translates to:
  /// **'Refresh Data'**
  String get refreshData;

  /// No description provided for @adminConfirmLogout.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to sign out from the Admin Portal?'**
  String get adminConfirmLogout;

  /// No description provided for @totalFarmers.
  ///
  /// In en, this message translates to:
  /// **'Total Farmers'**
  String get totalFarmers;

  /// No description provided for @activeLabel.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeLabel;

  /// No description provided for @disabledLabel.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabledLabel;

  /// No description provided for @searchFarmersHint.
  ///
  /// In en, this message translates to:
  /// **'Search by farmer name, email, mobile...'**
  String get searchFarmersHint;

  /// No description provided for @registeredFarmersCount.
  ///
  /// In en, this message translates to:
  /// **'Registered Farmers ({count})'**
  String registeredFarmersCount(int count);

  /// No description provided for @noFarmersMatch.
  ///
  /// In en, this message translates to:
  /// **'No farmers match your search.'**
  String get noFarmersMatch;

  /// No description provided for @farmerEnabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Account enabled.'**
  String get farmerEnabledMsg;

  /// No description provided for @farmerDisabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Account disabled.'**
  String get farmerDisabledMsg;

  /// No description provided for @confirmDisableAccount.
  ///
  /// In en, this message translates to:
  /// **'Disable account for {name}?'**
  String confirmDisableAccount(String name);

  /// No description provided for @confirmEnableAccount.
  ///
  /// In en, this message translates to:
  /// **'Enable account for {name}?'**
  String confirmEnableAccount(String name);

  /// No description provided for @refreshLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Refresh Location'**
  String get refreshLocationButton;

  /// No description provided for @detectedLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Detected GPS Location'**
  String get detectedLocationLabel;

  /// No description provided for @lastUpdatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdatedLabel;

  /// No description provided for @rainfallLabelShort.
  ///
  /// In en, this message translates to:
  /// **'Rainfall'**
  String get rainfallLabelShort;

  /// No description provided for @windLabel.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get windLabel;

  /// No description provided for @sunriseLabel.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunriseLabel;

  /// No description provided for @sunsetLabel.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get sunsetLabel;

  /// No description provided for @uvIndexLabel.
  ///
  /// In en, this message translates to:
  /// **'UV Index'**
  String get uvIndexLabel;

  /// No description provided for @hourlyForecast24h.
  ///
  /// In en, this message translates to:
  /// **'24-Hour Hourly Forecast'**
  String get hourlyForecast24h;

  /// No description provided for @sevenDayForecast.
  ///
  /// In en, this message translates to:
  /// **'7-Day Local Forecast'**
  String get sevenDayForecast;

  /// No description provided for @agriWeatherIntelligence.
  ///
  /// In en, this message translates to:
  /// **'Agriculture Weather Intelligence'**
  String get agriWeatherIntelligence;

  /// No description provided for @forecastVsAdvisoryNote.
  ///
  /// In en, this message translates to:
  /// **'Forecasts use your GPS coordinates; advisories below are agronomic decision support.'**
  String get forecastVsAdvisoryNote;

  /// No description provided for @weatherWarningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather Alerts & Warnings'**
  String get weatherWarningsTitle;

  /// No description provided for @gpsDisabledMsg.
  ///
  /// In en, this message translates to:
  /// **'GPS location services are turned off. Enable GPS to get local village weather.'**
  String get gpsDisabledMsg;

  /// No description provided for @permissionDeniedMsg.
  ///
  /// In en, this message translates to:
  /// **'Location permission is required for hyperlocal weather at your coordinates.'**
  String get permissionDeniedMsg;

  /// No description provided for @permissionDeniedForeverMsg.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Open App Settings to allow access.'**
  String get permissionDeniedForeverMsg;

  /// No description provided for @locationTimeoutMsg.
  ///
  /// In en, this message translates to:
  /// **'Unable to get GPS coordinates right now. Step outdoors and tap Refresh Location.'**
  String get locationTimeoutMsg;

  /// No description provided for @enableGpsButton.
  ///
  /// In en, this message translates to:
  /// **'Enable GPS'**
  String get enableGpsButton;

  /// No description provided for @openSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettingsButton;

  /// No description provided for @grantPermissionButton.
  ///
  /// In en, this message translates to:
  /// **'Grant Location'**
  String get grantPermissionButton;

  /// No description provided for @villageLocalityPrefix.
  ///
  /// In en, this message translates to:
  /// **'Locality'**
  String get villageLocalityPrefix;

  /// No description provided for @talukaPrefix.
  ///
  /// In en, this message translates to:
  /// **'Taluka'**
  String get talukaPrefix;

  /// No description provided for @districtPrefix.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtPrefix;

  /// No description provided for @weatherUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Check internet connection or weather service and retry.'**
  String get weatherUnavailableHint;

  /// No description provided for @continueWithEmailOtp.
  ///
  /// In en, this message translates to:
  /// **'Continue with Email OTP'**
  String get continueWithEmailOtp;

  /// No description provided for @farmerOtpLoginHeading.
  ///
  /// In en, this message translates to:
  /// **'Sign In with Email OTP'**
  String get farmerOtpLoginHeading;

  /// No description provided for @farmerOtpLoginDesc.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address to receive a secure 6-digit verification code. No password needed.'**
  String get farmerOtpLoginDesc;

  /// No description provided for @sendOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Send 6-Digit OTP'**
  String get sendOtpButton;

  /// No description provided for @sendingOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Sending OTP...'**
  String get sendingOtpLabel;

  /// No description provided for @verifyOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify Your Email'**
  String get verifyOtpTitle;

  /// No description provided for @otpSentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code sent to {email}'**
  String otpSentSubtitle(String email);

  /// No description provided for @otpExpiryNote.
  ///
  /// In en, this message translates to:
  /// **'Code expires in 5 minutes'**
  String get otpExpiryNote;

  /// No description provided for @verifyAndContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Verify & Continue'**
  String get verifyAndContinueButton;

  /// No description provided for @verifyingOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Verifying code...'**
  String get verifyingOtpLabel;

  /// No description provided for @resendOtpIn.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP in {seconds}s'**
  String resendOtpIn(String seconds);

  /// No description provided for @resendOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resendOtpButton;

  /// No description provided for @otpResentSuccess.
  ///
  /// In en, this message translates to:
  /// **'A new 6-digit OTP has been sent to your email.'**
  String get otpResentSuccess;

  /// No description provided for @enterCompleteOtpError.
  ///
  /// In en, this message translates to:
  /// **'Please enter all 6 digits of the OTP.'**
  String get enterCompleteOtpError;

  /// No description provided for @changeEmailLink.
  ///
  /// In en, this message translates to:
  /// **'Change Email Address'**
  String get changeEmailLink;

  /// No description provided for @completeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete Your Profile'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileHeading.
  ///
  /// In en, this message translates to:
  /// **'Tell Us About Your Farm'**
  String get completeProfileHeading;

  /// No description provided for @completeProfileDesc.
  ///
  /// In en, this message translates to:
  /// **'Verify your details once so AgriSora can tailor crop, weather and mandi advisories to your village.'**
  String get completeProfileDesc;

  /// No description provided for @verifiedLabel.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verifiedLabel;

  /// No description provided for @talukaRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Taluka *'**
  String get talukaRequiredLabel;

  /// No description provided for @villageRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Village / Town *'**
  String get villageRequiredLabel;

  /// No description provided for @stateRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'State *'**
  String get stateRequiredLabel;

  /// No description provided for @districtRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'District *'**
  String get districtRequiredLabel;

  /// No description provided for @farmAreaLabel.
  ///
  /// In en, this message translates to:
  /// **'Farm Land Area (Acres)'**
  String get farmAreaLabel;

  /// No description provided for @farmAreaHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 4.5'**
  String get farmAreaHint;

  /// No description provided for @useCurrentLocationBtn.
  ///
  /// In en, this message translates to:
  /// **'Use Current Location'**
  String get useCurrentLocationBtn;

  /// No description provided for @detectingLocationMsg.
  ///
  /// In en, this message translates to:
  /// **'Detecting location...'**
  String get detectingLocationMsg;

  /// No description provided for @locationFilledMsg.
  ///
  /// In en, this message translates to:
  /// **'Location details auto-filled from GPS.'**
  String get locationFilledMsg;

  /// No description provided for @enterManuallyOption.
  ///
  /// In en, this message translates to:
  /// **'Other / Enter Manually'**
  String get enterManuallyOption;

  /// No description provided for @saveAndContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Save & Go to Dashboard'**
  String get saveAndContinueButton;

  /// No description provided for @optionalPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to add optional profile photo'**
  String get optionalPhotoHint;

  /// No description provided for @selectOrEnterStateErr.
  ///
  /// In en, this message translates to:
  /// **'Please select or enter your state.'**
  String get selectOrEnterStateErr;

  /// No description provided for @selectOrEnterDistrictErr.
  ///
  /// In en, this message translates to:
  /// **'Please select or enter your district.'**
  String get selectOrEnterDistrictErr;

  /// No description provided for @selectOrEnterTalukaErr.
  ///
  /// In en, this message translates to:
  /// **'Please select or enter your taluka.'**
  String get selectOrEnterTalukaErr;

  /// No description provided for @enterVillageErr.
  ///
  /// In en, this message translates to:
  /// **'Please enter your village name.'**
  String get enterVillageErr;

  /// No description provided for @invalidFarmAreaErr.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid farm area in acres (or leave blank).'**
  String get invalidFarmAreaErr;

  /// No description provided for @invalidEmailErr.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get invalidEmailErr;

  /// No description provided for @invalidMobileErr.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10 to 15 digit mobile number.'**
  String get invalidMobileErr;

  /// No description provided for @talukaLabel.
  ///
  /// In en, this message translates to:
  /// **'Taluka'**
  String get talukaLabel;

  /// No description provided for @legalAndPoliciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal & Policies'**
  String get legalAndPoliciesTitle;

  /// No description provided for @termsAndConditionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get termsAndConditionsTitle;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicyTitle;

  /// No description provided for @aiDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Disclaimer'**
  String get aiDisclaimerTitle;

  /// No description provided for @farmerGuidelinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Farmer Usage Guidelines'**
  String get farmerGuidelinesTitle;

  /// No description provided for @consentScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms & Privacy Consent'**
  String get consentScreenTitle;

  /// No description provided for @consentHeading.
  ///
  /// In en, this message translates to:
  /// **'Review & Accept Legal Policies'**
  String get consentHeading;

  /// No description provided for @consentDesc.
  ///
  /// In en, this message translates to:
  /// **'Please review and manually accept our Terms & Conditions and Privacy Policy to continue using AgriSora.'**
  String get consentDesc;

  /// No description provided for @consentRenewalNotice.
  ///
  /// In en, this message translates to:
  /// **'Our mandatory legal policies have been updated. Please review the new version and confirm your consent to continue.'**
  String get consentRenewalNotice;

  /// No description provided for @acceptTermsCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Terms & Conditions.'**
  String get acceptTermsCheckbox;

  /// No description provided for @acceptPrivacyCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I have read and understood the Privacy Policy.'**
  String get acceptPrivacyCheckbox;

  /// No description provided for @viewDocumentLink.
  ///
  /// In en, this message translates to:
  /// **'Read full document'**
  String get viewDocumentLink;

  /// No description provided for @optionalPermissionsNote.
  ///
  /// In en, this message translates to:
  /// **'Optional device permissions (GPS location, camera, gallery) are requested separately only when you choose to use those features.'**
  String get optionalPermissionsNote;

  /// No description provided for @acceptAndContinueBtn.
  ///
  /// In en, this message translates to:
  /// **'Accept & Continue'**
  String get acceptAndContinueBtn;

  /// No description provided for @savingConsentMsg.
  ///
  /// In en, this message translates to:
  /// **'Saving consent...'**
  String get savingConsentMsg;

  /// No description provided for @policyVersionBadge.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String policyVersionBadge(String version);

  /// No description provided for @effectiveDateBadge.
  ///
  /// In en, this message translates to:
  /// **'Effective {date}'**
  String effectiveDateBadge(String date);

  /// No description provided for @referenceDocumentsHeading.
  ///
  /// In en, this message translates to:
  /// **'Important Reference Notices'**
  String get referenceDocumentsHeading;

  /// No description provided for @accountDeletionSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Account & Data Controls'**
  String get accountDeletionSectionTitle;

  /// No description provided for @requestDataDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Request Data Deletion'**
  String get requestDataDeletionTitle;

  /// No description provided for @requestDataDeletionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Submit a formal DPDP Act personal data erasure request'**
  String get requestDataDeletionSubtitle;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently erase your farmer account and personal records'**
  String get deleteAccountSubtitle;

  /// No description provided for @dataDeletionDialogDesc.
  ///
  /// In en, this message translates to:
  /// **'Submitting a data deletion request notifies AgriSora administrators under the Digital Personal Data Protection Act.'**
  String get dataDeletionDialogDesc;

  /// No description provided for @deletionReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get deletionReasonLabel;

  /// No description provided for @deletionRequestSuccessMsg.
  ///
  /// In en, this message translates to:
  /// **'Your data deletion request has been submitted.'**
  String get deletionRequestSuccessMsg;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This action permanently deletes your farmer profile, saved crops, irrigation schedules, expenses, disease scans, chat history, and marketplace listings. Verify your email via OTP to confirm.'**
  String get deleteAccountWarning;

  /// No description provided for @sendDeletionOtpBtn.
  ///
  /// In en, this message translates to:
  /// **'Send Verification OTP'**
  String get sendDeletionOtpBtn;

  /// No description provided for @enterDeletionOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter 6-Digit Verification OTP'**
  String get enterDeletionOtpLabel;

  /// No description provided for @confirmDeleteAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'Permanently Delete Account'**
  String get confirmDeleteAccountBtn;

  /// No description provided for @accountDeletedSuccessMsg.
  ///
  /// In en, this message translates to:
  /// **'Your account and personal data have been permanently deleted.'**
  String get accountDeletedSuccessMsg;

  /// No description provided for @consentHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'Accepted Terms v{termsVer} & Privacy v{privacyVer}'**
  String consentHistorySummary(String termsVer, String privacyVer);

  /// No description provided for @grievanceContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Grievance & Privacy Contact'**
  String get grievanceContactLabel;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
