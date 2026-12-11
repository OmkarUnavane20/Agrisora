// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Agrisora';

  @override
  String get english => 'English';

  @override
  String get marathi => 'मराठी (Marathi)';

  @override
  String get hindi => 'हिन्दी (Hindi)';

  @override
  String get cropRecommendation => 'Crop Recommendation';

  @override
  String get diseaseDetection => 'Plant Disease Detection';

  @override
  String get pricePrediction => 'Mandi Price Trends';

  @override
  String get irrigationAssistance => 'Smart Irrigation';

  @override
  String get weatherForecast => 'Weather Forecast';

  @override
  String get aiChatbot => 'AI Agri Mitra';

  @override
  String get settings => 'Settings';

  @override
  String get loading => 'Loading...';

  @override
  String get retry => 'Retry';

  @override
  String get error => 'Error occurred';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get select => 'Select';

  @override
  String get submit => 'Submit';

  @override
  String get clear => 'Clear';

  @override
  String get offlineNotice => 'Offline / Demo Mode active';

  @override
  String get disclaimer =>
      'Decision support only. Consult agricultural experts before major farming decisions.';

  @override
  String get welcomeFarmer => 'Welcome, Farmer Friend';

  @override
  String get quickWeather => 'Live Weather Summary';

  @override
  String get todayWeather => 'Today\'s Weather';

  @override
  String get temperature => 'Temperature';

  @override
  String get humidity => 'Humidity';

  @override
  String get rainExpected => 'Rain Expected in 24h';

  @override
  String get noRainExpected => 'No Heavy Rain Expected';

  @override
  String get exploreModules => 'Agricultural Advisory Modules';

  @override
  String get cropRecTitle => 'Crop Recommendation';

  @override
  String get cropRecSubtitle =>
      'Find the best crops suited for your soil NPK and climate';

  @override
  String get soilNutrients => 'Soil Nutrients (kg/ha)';

  @override
  String get nitrogen => 'Nitrogen (N)';

  @override
  String get phosphorus => 'Phosphorus (P)';

  @override
  String get potassium => 'Potassium (K)';

  @override
  String get soilPh => 'Soil pH Level';

  @override
  String get environmentalFactors => 'Environmental Conditions';

  @override
  String get tempLabel => 'Temperature (°C)';

  @override
  String get humidityLabel => 'Humidity (%)';

  @override
  String get rainfallLabel => 'Rainfall (mm)';

  @override
  String get autoFillWeather => 'Auto-Fill Weather Conditions';

  @override
  String get recommendButton => 'Recommend Optimal Crops';

  @override
  String get topRecommendedCrops => 'Top 3 Recommended Crops';

  @override
  String get confidence => 'Suitability Confidence';

  @override
  String get cropDisclaimer =>
      'Recommendations are based on machine learning models for decision support only. Consult local agriculture extension officers before planting.';

  @override
  String get diseaseTitle => 'Plant Disease Detection';

  @override
  String get diseaseSubtitle =>
      'Scan leaf photos to diagnose diseases and organic treatments';

  @override
  String get takePhoto => 'Capture Camera Photo';

  @override
  String get chooseGallery => 'Pick from Gallery';

  @override
  String get detectButton => 'Analyze Leaf Disease';

  @override
  String get analyzingLeaf => 'Analyzing leaf pathology...';

  @override
  String get detectedDisease => 'Diagnosis';

  @override
  String get confidenceScore => 'Detection Confidence';

  @override
  String get symptoms => 'Symptoms';

  @override
  String get causes => 'Causes & Transmission';

  @override
  String get prevention => 'Preventive Cultural Practices';

  @override
  String get management => 'General Management & Control';

  @override
  String get healthyPlant => 'Healthy Plant Leaf';

  @override
  String get consultKvk =>
      'Consult Krishi Vigyan Kendra (KVK) before using chemical treatments.';

  @override
  String get diseaseDisclaimer =>
      'Disclaimer: AI disease diagnosis provides advisory guidance only. Always confirm with an agronomist before spraying chemicals.';

  @override
  String get priceTitle => 'Mandi Price Trends';

  @override
  String get priceSubtitle =>
      'Agmarknet market rates and 7-30 day price trend predictions';

  @override
  String get selectCommodity => 'Select Commodity';

  @override
  String get selectMarket => 'Select Mandi / Market';

  @override
  String get selectState => 'Select State';

  @override
  String get currentPrice => 'Current Modal Price';

  @override
  String get forecast7Days => '7-Day Forecast';

  @override
  String get forecast30Days => '30-Day Forecast';

  @override
  String get trendBadge => 'Price Trend';

  @override
  String get trendRising => 'Rising Trend';

  @override
  String get trendFalling => 'Falling Trend';

  @override
  String get trendStable => 'Stable Price';

  @override
  String get pricePerQuintal => '₹ / Quintal';

  @override
  String get pastPricesChart => 'Historical & Forecast Price Chart';

  @override
  String get priceDisclaimer =>
      'Notice: Mandi price predictions are statistical estimates. Real market arrivals dictate daily auction prices.';

  @override
  String get irrigationTitle => 'Smart Irrigation Advisory';

  @override
  String get irrigationSubtitle =>
      'Water scheduling based on soil moisture and weather forecast';

  @override
  String get selectCrop => 'Select Cultivated Crop';

  @override
  String get soilMoistureLevel => 'Current Soil Moisture (%)';

  @override
  String get getAdviceButton => 'Get Irrigation Advisory';

  @override
  String get adviceStatus => 'Recommended Action';

  @override
  String get irrigateNow => 'Irrigate Now';

  @override
  String get irrigateLater => 'Irrigate Later';

  @override
  String get noIrrigationNeeded => 'No Irrigation Needed';

  @override
  String get reasons => 'Agronomic Rationale';

  @override
  String get irrigationDisclaimer =>
      'Notice: This advisory is for decision assistance only and does not control automated pumps. Check soil moisture in person before irrigating.';

  @override
  String get weatherTitle => 'Weather Information';

  @override
  String get currentWeather => 'Current Conditions';

  @override
  String get fiveDayForecast => '5-Day Agricultural Forecast';

  @override
  String get feelsLike => 'Feels Like';

  @override
  String get windSpeed => 'Wind Speed';

  @override
  String get airPressure => 'Atmospheric Pressure';

  @override
  String get cloudCover => 'Cloud Cover';

  @override
  String get refreshWeather => 'Refresh Forecast';

  @override
  String get useMyLocation => 'Detect Current GPS Location';

  @override
  String get chatTitle => 'AI Agri Mitra Chatbot';

  @override
  String get chatSubtitle =>
      'Ask farming queries in English, Marathi, or Hindi';

  @override
  String get chatPlaceholder =>
      'Ask a question about crops, pests, fertilizers...';

  @override
  String get chatSend => 'Send';

  @override
  String get typingIndicator => 'Agri Mitra is typing advice...';

  @override
  String get suggestedQuestions => 'Suggested Questions';

  @override
  String get chatDisclaimer =>
      'AI gives general advice only. Consult local agricultural officers for professional decisions.';

  @override
  String get settingsTitle => 'App Settings';

  @override
  String get selectLanguage => 'Application Language';

  @override
  String get serverConfig => 'Backend API Server';

  @override
  String get serverUrl => 'Backend Server Base URL';

  @override
  String get serverHint =>
      'e.g., http://10.0.2.2:5000 (emulator) or http://192.168.1.X:5000 (phone)';

  @override
  String get testConnection => 'Test Server Connection';

  @override
  String get connectionSuccess => 'Successfully connected to Agrisora Backend!';

  @override
  String get connectionFailed =>
      'Could not connect to backend server. Verify IP and port.';

  @override
  String get aboutApp => 'About Agrisora';

  @override
  String get aboutDescription =>
      'Agrisora is a complete decision-support system designed to empower Indian farmers with Machine Learning crop recommendations, CNN plant leaf disease diagnostics, Agmarknet price trend forecasts, weather-guided irrigation, and multi-lingual Gemini AI guidance.';

  @override
  String get welcomeBack => 'Welcome Back!';

  @override
  String get loginSubtitle => 'Login to continue to Agrisora';

  @override
  String get createAccount => 'Create your Agrisora account';

  @override
  String get fullNameLabel => 'Full name';

  @override
  String get emailLabel => 'Email address';

  @override
  String get mobileLabel => 'Mobile number (optional)';

  @override
  String get passwordLabel => 'Password';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get loginButton => 'Login';

  @override
  String get registerButton => 'Register';

  @override
  String get registerNow => 'Register Now';

  @override
  String get alreadyHaveAccount => 'Already have an account? Login';

  @override
  String get passwordRules =>
      'Use at least 8 characters with a letter and a number.';

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get passwordMismatch => 'Passwords do not match.';

  @override
  String get mobileInvalid => 'Enter a valid mobile number.';

  @override
  String get emailAlreadyRegistered =>
      'An account with this email already exists.';

  @override
  String get invalidCredentials => 'Email or password is incorrect.';

  @override
  String get requestFailed =>
      'We could not complete that request. Check your connection and try again.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get logout => 'Log out';

  @override
  String get registrationSuccess => 'Your account was created. Please log in.';

  @override
  String get logoutConfirmation => 'Are you sure you want to logout?';

  @override
  String get profileTitle => 'Profile';

  @override
  String get accountInformation => 'Account information';

  @override
  String get accountId => 'Account ID';

  @override
  String get profileUnavailable =>
      'Profile information is currently unavailable.';

  @override
  String get notProvided => 'Not provided';

  @override
  String get appTheme => 'App Theme';

  @override
  String get appThemeSubtitle => 'Choose how AgroSmart looks on your device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get savedCrops => 'Saved Crops';

  @override
  String get wateringTasks => 'Watering Tasks';

  @override
  String get expensesProfit => 'Expenses & Profit';

  @override
  String get farmerMarketplace => 'Farmer Marketplace';

  @override
  String get notifications => 'Notifications';

  @override
  String get weatherUnavailable => 'Weather unavailable';

  @override
  String get recommendTab => 'Recommend';

  @override
  String get myCropsTab => 'My Crops';

  @override
  String get addCrop => 'Add Crop';

  @override
  String get saveCropToFarm => 'Save Crop to Farm';

  @override
  String get updateCrop => 'Update Crop';

  @override
  String get cropNameLabel => 'Crop Name *';

  @override
  String get seasonLabel => 'Season';

  @override
  String get areaAcresLabel => 'Area (Acres) *';

  @override
  String get statusLabel => 'Status';

  @override
  String get soilTypeLabel => 'Soil Type';

  @override
  String get plantingDateLabel => 'Planting Date';

  @override
  String get careNotesLabel => 'Care Notes';

  @override
  String get noCropsSaved => 'No crops saved yet.';

  @override
  String get noCropsSavedHint =>
      'Save a recommended crop or tap \"Add Crop\" to track your active and planned crops.';

  @override
  String get scanLeafTab => 'Scan Leaf';

  @override
  String get historyTab => 'History';

  @override
  String get noLeafSelected => 'No leaf image selected';

  @override
  String get photoTipText =>
      'Photo Tip: Capture one close-up leaf in bright natural light, hold steady in focus, and keep hands or shadows off the leaf.';

  @override
  String get topPossibilities => 'Top 3 Possibilities';

  @override
  String get mostLikelyPrefix => 'Most Likely';

  @override
  String get noScansRecorded => 'No leaf scans recorded yet.';

  @override
  String get noScansRecordedHint =>
      'Analyze a leaf photo in the Scan Leaf tab to save detections automatically.';

  @override
  String get advisoryTab => 'Advisory';

  @override
  String get schedulesTab => 'Schedules';

  @override
  String get addSchedule => 'Add Schedule';

  @override
  String get setWateringSchedule => 'Set Watering Schedule';

  @override
  String get updateWateringSchedule => 'Update Watering Schedule';

  @override
  String get scheduleThisIrrigation => 'Schedule This Irrigation';

  @override
  String get noSchedulesYet => 'No watering schedules set yet.';

  @override
  String get noSchedulesHint =>
      'Tap \"Add Schedule\" to set crop watering dates, times, intervals, and care notes.';

  @override
  String get allRegionalMandis => 'All Major Regional Mandis';

  @override
  String get actualBadge => 'ACTUAL';

  @override
  String get predictedBadge => 'PREDICTED';

  @override
  String get actualMandiPriceLegend => 'Actual Mandi Price';

  @override
  String get predictedForecastLegend => 'ML Predicted (+7d / +30d)';

  @override
  String get rainProbabilityLabel => 'Rain probability';

  @override
  String get noRainShort => 'No Rain';

  @override
  String get expensesTab => 'Expenses';

  @override
  String get profitLossTab => 'Profit & Loss';

  @override
  String get addExpense => 'Add Expense';

  @override
  String get editExpense => 'Edit Farm Expense';

  @override
  String get totalFarmExpenses => 'Total Farm Expenses';

  @override
  String get noExpensesYet => 'No farm expenses recorded yet.';

  @override
  String get noExpensesHint =>
      'Tap \"Add Expense\" to track seeds, fertilizers, labor, and irrigation costs in INR.';

  @override
  String get profitEstimatorTitle => 'Yield & Profit Estimator (INR)';

  @override
  String get profitEstimatorSubtitle =>
      'Combines your saved farm expenses with expected harvest yield and selling price.';

  @override
  String get calculateProfitLoss => 'Calculate Profit & Loss';

  @override
  String get estimatedNetProfit => 'Estimated Net Profit';

  @override
  String get estimatedNetLoss => 'Estimated Net Loss';

  @override
  String get grossRevenue => 'Gross Revenue';

  @override
  String get savedFarmExpenses => 'Saved Farm Expenses';

  @override
  String get additionalCost => 'Additional Cost';

  @override
  String get totalExpenses => 'Total Expenses';

  @override
  String get roiLabel => 'Return on Investment (ROI)';

  @override
  String get breakEvenPrice => 'Break-Even Price / Unit';

  @override
  String get sellProduce => 'Sell Produce';

  @override
  String get searchMarketplaceHint => 'Search crops, farmers, or locations...';

  @override
  String get listProduceTitle => 'List Produce for Sale';

  @override
  String get editListingTitle => 'Edit Listing';

  @override
  String get sellerInformation => 'Seller Information';

  @override
  String get contactSeller => 'Contact Seller';

  @override
  String get noListingsMatch => 'No marketplace listings match your search.';

  @override
  String get noMyListingsYet => 'You have not listed any produce yet.';

  @override
  String get marketplaceEmptyHint =>
      'Tap \"Sell Produce\" to publish crops directly for buyers and businesses.';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get allFilter => 'All';

  @override
  String get unreadFilter => 'Unread';

  @override
  String get noUnreadNotifications => 'No unread notifications.';

  @override
  String get allCaughtUp => 'You are all caught up!';

  @override
  String get markAsRead => 'Mark as read';

  @override
  String get markAsUnread => 'Mark as unread';

  @override
  String get deleteLabel => 'Delete';

  @override
  String get editLabel => 'Edit';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get notificationsAndReminders => 'Notifications & Reminders';

  @override
  String get locationLabel => 'Location';

  @override
  String get takeProfilePhoto => 'Take Profile Photo';

  @override
  String get chooseFromGallery => 'Choose from Gallery';
}
