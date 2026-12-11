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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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
  /// **'Choose how AgroSmart looks on your device'**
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
