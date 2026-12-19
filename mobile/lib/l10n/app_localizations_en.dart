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
  String get appThemeSubtitle => 'Choose how Agrisora looks on your device';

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

  @override
  String get navHome => 'Home';

  @override
  String get navMyCrops => 'My Crops';

  @override
  String get navAiAssistant => 'AI Assistant';

  @override
  String get navProfile => 'Profile';

  @override
  String get drawerDashboard => 'Dashboard';

  @override
  String get drawerCropRecommendation => 'Crop Recommendation';

  @override
  String get drawerDiseaseDetection => 'Crop Disease Detection';

  @override
  String get drawerMyCropHistory => 'My Crop History';

  @override
  String get drawerDiseaseHistory => 'Disease Scan History';

  @override
  String get drawerWeatherInfo => 'Weather Information';

  @override
  String get drawerFarmingCalendar => 'Farming Calendar & Tasks';

  @override
  String get drawerIrrigation => 'Irrigation Management';

  @override
  String get drawerExpenses => 'Expense Management';

  @override
  String get drawerProfitCalculator => 'Profit Calculator';

  @override
  String get drawerPricePrediction => 'Market Price Prediction';

  @override
  String get drawerMarketplace => 'Marketplace';

  @override
  String get drawerNotifications => 'Notifications';

  @override
  String get drawerLanguageSettings => 'Language Settings';

  @override
  String get drawerThemeSettings => 'Theme Settings';

  @override
  String get drawerHelpSupport => 'Help & Support';

  @override
  String get drawerAbout => 'About Agrisora';

  @override
  String get helpSupportTitle => 'Help & Support';

  @override
  String get helpSupportBody =>
      '1. Use Auto-Fill Weather on Crop Recommendation to fetch live temperature & humidity.\n2. For Disease Detection, select your plant first and capture one well-lit leaf photo.\n3. Ask AI Agri Mitra any question in English, Marathi, or Hindi.\n4. Configure your local Flask server IP under Settings if offline.\n5. Always consult your nearest Krishi Vigyan Kendra (KVK) before chemical sprays.';

  @override
  String get closeLabel => 'Close';

  @override
  String get okLabel => 'OK';

  @override
  String get confirmLogoutTitle => 'Confirm Logout';

  @override
  String get confirmLogoutMessage => 'Are you sure you want to log out?';

  @override
  String get cropCategoryLabel => 'Category';

  @override
  String get suitableSeasonLabel => 'Suitable Season';

  @override
  String get soilSuitabilityLabel => 'Soil Suitability';

  @override
  String get waterLevelLabel => 'Water Level';

  @override
  String get growingDurationLabel => 'Growing Duration';

  @override
  String get expectedYieldLabel => 'Expected Yield';

  @override
  String get estimatedPriceLabel => 'Est. Market Price';

  @override
  String get aiExplanationLabel => 'AI Recommendation Insight';

  @override
  String get viewDetails => 'View Details';

  @override
  String get cropOverview => 'Crop Overview';

  @override
  String get growingRequirements => 'Growing Requirements';

  @override
  String get soilPreparation => 'Soil Preparation';

  @override
  String get sowingInfo => 'Sowing Information';

  @override
  String get waterManagement => 'Water Management';

  @override
  String get fertilizerRecommendations => 'Fertilizer Recommendations';

  @override
  String get diseasesPrevention => 'Common Diseases & Prevention';

  @override
  String get harvestingInfo => 'Harvesting Information';

  @override
  String get cropSavedMsg => 'Crop saved! View it in My Crops.';

  @override
  String get cropUpdatedMsg => 'Crop updated!';

  @override
  String get cropRemovedMsg => 'Crop removed.';

  @override
  String get enterCropAndArea => 'Please enter crop name and area.';

  @override
  String get validPositiveArea => 'Enter a valid positive area in acres.';

  @override
  String get saveThisCrop => 'Save this crop';

  @override
  String get soilPrefix => 'Soil';

  @override
  String get plantedPrefix => 'Planted';

  @override
  String get areaUnitAcres => 'acres';

  @override
  String get seasonKharif => 'Kharif';

  @override
  String get seasonRabi => 'Rabi';

  @override
  String get seasonZaid => 'Zaid';

  @override
  String get seasonPerennial => 'Perennial';

  @override
  String get statusActive => 'Active';

  @override
  String get statusPlanned => 'Planned';

  @override
  String get statusHarvested => 'Harvested';

  @override
  String get dataEstimateNote =>
      'Estimates and agronomic guidance are for decision support.';

  @override
  String get selectPlantLabel => 'Select Plant (Improves accuracy)';

  @override
  String get autoDetectPlant => 'Not sure / Auto-detect';

  @override
  String get uploadScanError =>
      'Failed to analyze leaf image. Please try again.';

  @override
  String get imagePickError => 'Could not select image. Please try again.';

  @override
  String get cropNameRequiredLabel => 'Crop Name *';

  @override
  String get dateRequiredLabel => 'Date *';

  @override
  String get timeRequiredLabel => 'Time *';

  @override
  String get everyDaysLabel => 'Every (Days) *';

  @override
  String get durationMinsLabel => 'Duration (Mins) *';

  @override
  String get irrigationNotesLabel => 'Crop Care Instructions / Notes';

  @override
  String get scheduleSavedMsg => 'Watering schedule saved!';

  @override
  String get scheduleUpdatedMsg => 'Schedule updated!';

  @override
  String get scheduleDeletedMsg => 'Schedule deleted.';

  @override
  String get fillRequiredFields => 'Please fill in all required fields.';

  @override
  String everyDaysShort(String days) {
    return 'Every ${days}d';
  }

  @override
  String minsShort(String mins) {
    return '${mins}m';
  }

  @override
  String get filterByCropHint => 'Filter by Crop Name (leave empty for all)';

  @override
  String get expenseTitleLabel => 'Expense Title *';

  @override
  String get categoryLabel => 'Category';

  @override
  String get cropOptionalLabel => 'Crop Name (optional)';

  @override
  String get amountInrLabel => 'Amount (₹ INR) *';

  @override
  String get dateLabel => 'Date';

  @override
  String get notesOptionalLabel => 'Notes (optional)';

  @override
  String get deleteExpenseTitle => 'Delete Expense';

  @override
  String deleteExpenseConfirm(String title) {
    return 'Delete \"$title\"?';
  }

  @override
  String get expenseAddedMsg => 'Expense recorded!';

  @override
  String get expenseUpdatedMsg => 'Expense updated!';

  @override
  String get expenseDeletedMsg => 'Expense deleted.';

  @override
  String get enterTitleAndAmount =>
      'Please enter expense title and valid positive amount.';

  @override
  String get enterYieldAndPrice =>
      'Enter valid expected yield and selling price.';

  @override
  String get expectedYieldInputLabel => 'Expected Yield (Quintals / Units) *';

  @override
  String get expectedPriceInputLabel => 'Expected Selling Price (₹ / Unit) *';

  @override
  String get additionalCostLabel => 'Additional Harvest / Transport Cost (₹)';

  @override
  String get catSeeds => 'Seeds';

  @override
  String get catFertilizers => 'Fertilizers';

  @override
  String get catPesticides => 'Pesticides';

  @override
  String get catIrrigation => 'Irrigation';

  @override
  String get catLabor => 'Labor';

  @override
  String get catEquipment => 'Equipment';

  @override
  String get catTransport => 'Transport';

  @override
  String get catOther => 'Other';

  @override
  String get allListingsTab => 'All Listings';

  @override
  String get myListingsTab => 'My Listings';

  @override
  String get mineBadge => 'Mine';

  @override
  String get deleteListingTitle => 'Delete Listing';

  @override
  String deleteListingConfirm(String title) {
    return 'Remove \"$title\"?';
  }

  @override
  String get sellerPhoneUnavailable =>
      'Seller phone number not provided on profile.';

  @override
  String get productTitleLabel => 'Product Title *';

  @override
  String get quantityLabel => 'Quantity *';

  @override
  String get unitLabel => 'Unit *';

  @override
  String get pricePerUnitLabel => 'Price per Unit (₹ INR) *';

  @override
  String get qualityDetailsLabel => 'Quality & Harvest Details';

  @override
  String get fillTitleQtyPrice =>
      'Please enter valid title, quantity, and price.';

  @override
  String get catGrains => 'Grains';

  @override
  String get catVegetables => 'Vegetables';

  @override
  String get catFruits => 'Fruits';

  @override
  String get catPulses => 'Pulses';

  @override
  String get catOilseeds => 'Oilseeds';

  @override
  String get catSpices => 'Spices';

  @override
  String get catCottonFiber => 'Cotton & Fiber';

  @override
  String get catSeedsSaplings => 'Seeds & Saplings';

  @override
  String get publishedMarketplaceMsg => 'Produce listed on Marketplace!';

  @override
  String get listingUpdatedMsg => 'Listing updated!';

  @override
  String get listingRemovedMsg => 'Listing removed.';

  @override
  String get allStates => 'All States';

  @override
  String get clearConversationTitle => 'Clear Conversation';

  @override
  String get clearConversationConfirm => 'Delete your saved chat history?';

  @override
  String get chatClearedMsg => 'Conversation history cleared.';

  @override
  String get historyLoadError => 'Failed to load history.';

  @override
  String get emulatorChip => 'Android Emulator (10.0.2.2)';

  @override
  String get localhostChip => 'Localhost (127.0.0.1)';

  @override
  String get aboutVersionFooter =>
      'Version 1.0.0 (Production Ready)\nBuilt with Flutter (Dart) & Python Flask';

  @override
  String get refreshLabel => 'Refresh';

  @override
  String get mobileRequiredLabel => 'Mobile Number *';

  @override
  String get villageTalukaLabel => 'Village / Taluka';

  @override
  String get districtLabel => 'District';

  @override
  String get stateLabel => 'State';

  @override
  String get profileUpdatedMsg => 'Profile updated!';

  @override
  String get profilePhotoUpdatedMsg => 'Profile photo updated!';

  @override
  String refreshFailedPrefix(String reason) {
    return 'Refresh failed: $reason';
  }

  @override
  String get allNotificationsReadMsg => 'All notifications marked as read.';

  @override
  String get appTagline => 'An Intelligent Agriculture Assistant';

  @override
  String get selectLanguagePrompt => 'Choose Your Preferred Language';

  @override
  String get continueLabel => 'Continue';

  @override
  String get welcomeTagline =>
      'AI-Based Crop Disease Prediction & Smart Farming Assistant';

  @override
  String get farmerPortal => 'Farmer Portal';

  @override
  String get adminPortal => 'Admin Portal';

  @override
  String get farmerSignIn => 'Farmer Sign In';

  @override
  String get farmerLoginHeading => 'Welcome Back, Farmer!';

  @override
  String get farmerLoginDesc =>
      'Sign in with your email to access your crop advisory dashboard';

  @override
  String get emailPlaceholder => 'e.g. farmer@example.com';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get signInAsFarmer => 'Sign In as Farmer';

  @override
  String get dontHaveAccount => 'Don\'t have an account?';

  @override
  String get farmerRegistrationTitle => 'Farmer Registration';

  @override
  String get createFarmerAccountHeading => 'Create Your Farmer Account';

  @override
  String get farmerRegisterDesc =>
      'Register with your details to access personalized AI farming assistance';

  @override
  String get fullNameRequiredLabel => 'Full Name *';

  @override
  String get namePlaceholder => 'e.g. Ramesh Patil';

  @override
  String get emailRequiredLabel => 'Email Address *';

  @override
  String get villagePlaceholder => 'e.g. Niphad';

  @override
  String get districtPlaceholder => 'e.g. Nashik';

  @override
  String get completeRegistration => 'Complete Farmer Registration';

  @override
  String get alreadyRegisteredPrompt => 'Already registered?';

  @override
  String get farmerLoginLink => 'Farmer Login';

  @override
  String get resetPasswordTitle => 'Reset Password';

  @override
  String get forgotPasswordHeading => 'Forgot Your Password?';

  @override
  String get forgotPasswordDesc =>
      'Enter your registered email address and we will send you a secure link to reset your password.';

  @override
  String get emailSentTitle => 'Email Sent';

  @override
  String emailSentDesc(String email) {
    return 'If an account exists with $email, you will receive an email shortly with reset instructions.';
  }

  @override
  String get registeredEmailLabel => 'Registered Email Address';

  @override
  String get sendResetLink => 'Send Reset Link';

  @override
  String get returnToSignIn => 'Return to Sign In';

  @override
  String get administratorAccess => 'Administrator Access';

  @override
  String get adminSubtitle =>
      'Authorized agricultural department and administration personnel only';

  @override
  String get adminNotice =>
      'Public registration is disabled for administrators. Credentials must be provisioned via the secure backend console.';

  @override
  String get adminEmailLabel => 'Administrator Email';

  @override
  String get verifyAccessAdmin => 'Verify & Access Admin Dashboard';

  @override
  String get accountDeactivated => 'Account Deactivated';

  @override
  String get accountDeactivatedDesc =>
      'Your Agrisora account has been disabled or suspended by the administrator. Please contact your local agricultural center or system administrator for assistance.';

  @override
  String get backToLoginPortal => 'Back to Login Portal';

  @override
  String get adminDashboardTitle => 'Admin Dashboard';

  @override
  String get refreshData => 'Refresh Data';

  @override
  String get adminConfirmLogout =>
      'Are you sure you want to sign out from the Admin Portal?';

  @override
  String get totalFarmers => 'Total Farmers';

  @override
  String get activeLabel => 'Active';

  @override
  String get disabledLabel => 'Disabled';

  @override
  String get searchFarmersHint => 'Search by farmer name, email, mobile...';

  @override
  String registeredFarmersCount(int count) {
    return 'Registered Farmers ($count)';
  }

  @override
  String get noFarmersMatch => 'No farmers match your search.';

  @override
  String get farmerEnabledMsg => 'Account enabled.';

  @override
  String get farmerDisabledMsg => 'Account disabled.';

  @override
  String confirmDisableAccount(String name) {
    return 'Disable account for $name?';
  }

  @override
  String confirmEnableAccount(String name) {
    return 'Enable account for $name?';
  }

  @override
  String get refreshLocationButton => 'Refresh Location';

  @override
  String get detectedLocationLabel => 'Detected GPS Location';

  @override
  String get lastUpdatedLabel => 'Last updated';

  @override
  String get rainfallLabelShort => 'Rainfall';

  @override
  String get windLabel => 'Wind';

  @override
  String get sunriseLabel => 'Sunrise';

  @override
  String get sunsetLabel => 'Sunset';

  @override
  String get uvIndexLabel => 'UV Index';

  @override
  String get hourlyForecast24h => '24-Hour Hourly Forecast';

  @override
  String get sevenDayForecast => '7-Day Local Forecast';

  @override
  String get agriWeatherIntelligence => 'Agriculture Weather Intelligence';

  @override
  String get forecastVsAdvisoryNote =>
      'Forecasts use your GPS coordinates; advisories below are agronomic decision support.';

  @override
  String get weatherWarningsTitle => 'Weather Alerts & Warnings';

  @override
  String get gpsDisabledMsg =>
      'GPS location services are turned off. Enable GPS to get local village weather.';

  @override
  String get permissionDeniedMsg =>
      'Location permission is required for hyperlocal weather at your coordinates.';

  @override
  String get permissionDeniedForeverMsg =>
      'Location permission is permanently denied. Open App Settings to allow access.';

  @override
  String get locationTimeoutMsg =>
      'Unable to get GPS coordinates right now. Step outdoors and tap Refresh Location.';

  @override
  String get enableGpsButton => 'Enable GPS';

  @override
  String get openSettingsButton => 'Open Settings';

  @override
  String get grantPermissionButton => 'Grant Location';

  @override
  String get villageLocalityPrefix => 'Locality';

  @override
  String get talukaPrefix => 'Taluka';

  @override
  String get districtPrefix => 'District';

  @override
  String get weatherUnavailableHint =>
      'Check internet connection or weather service and retry.';

  @override
  String get continueWithEmailOtp => 'Continue with Email OTP';

  @override
  String get farmerOtpLoginHeading => 'Sign In with Email OTP';

  @override
  String get farmerOtpLoginDesc =>
      'Enter your email address to receive a secure 6-digit verification code. No password needed.';

  @override
  String get sendOtpButton => 'Send 6-Digit OTP';

  @override
  String get sendingOtpLabel => 'Sending OTP...';

  @override
  String get verifyOtpTitle => 'Verify Your Email';

  @override
  String otpSentSubtitle(String email) {
    return 'Enter the 6-digit code sent to $email';
  }

  @override
  String get otpExpiryNote => 'Code expires in 5 minutes';

  @override
  String get verifyAndContinueButton => 'Verify & Continue';

  @override
  String get verifyingOtpLabel => 'Verifying code...';

  @override
  String resendOtpIn(String seconds) {
    return 'Resend OTP in ${seconds}s';
  }

  @override
  String get resendOtpButton => 'Resend OTP';

  @override
  String get otpResentSuccess =>
      'A new 6-digit OTP has been sent to your email.';

  @override
  String get enterCompleteOtpError => 'Please enter all 6 digits of the OTP.';

  @override
  String get changeEmailLink => 'Change Email Address';

  @override
  String get completeProfileTitle => 'Complete Your Profile';

  @override
  String get completeProfileHeading => 'Tell Us About Your Farm';

  @override
  String get completeProfileDesc =>
      'Verify your details once so AgriSora can tailor crop, weather and mandi advisories to your village.';

  @override
  String get verifiedLabel => 'Verified';

  @override
  String get talukaRequiredLabel => 'Taluka *';

  @override
  String get villageRequiredLabel => 'Village / Town *';

  @override
  String get stateRequiredLabel => 'State *';

  @override
  String get districtRequiredLabel => 'District *';

  @override
  String get farmAreaLabel => 'Farm Land Area (Acres)';

  @override
  String get farmAreaHint => 'e.g. 4.5';

  @override
  String get useCurrentLocationBtn => 'Use Current Location';

  @override
  String get detectingLocationMsg => 'Detecting location...';

  @override
  String get locationFilledMsg => 'Location details auto-filled from GPS.';

  @override
  String get enterManuallyOption => 'Other / Enter Manually';

  @override
  String get saveAndContinueButton => 'Save & Go to Dashboard';

  @override
  String get optionalPhotoHint => 'Tap to add optional profile photo';

  @override
  String get selectOrEnterStateErr => 'Please select or enter your state.';

  @override
  String get selectOrEnterDistrictErr =>
      'Please select or enter your district.';

  @override
  String get selectOrEnterTalukaErr => 'Please select or enter your taluka.';

  @override
  String get enterVillageErr => 'Please enter your village name.';

  @override
  String get invalidFarmAreaErr =>
      'Enter a valid farm area in acres (or leave blank).';

  @override
  String get invalidEmailErr => 'Please enter a valid email address.';

  @override
  String get invalidMobileErr =>
      'Please enter a valid 10 to 15 digit mobile number.';

  @override
  String get talukaLabel => 'Taluka';

  @override
  String get legalAndPoliciesTitle => 'Legal & Policies';

  @override
  String get termsAndConditionsTitle => 'Terms & Conditions';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get aiDisclaimerTitle => 'AI Disclaimer';

  @override
  String get farmerGuidelinesTitle => 'Farmer Usage Guidelines';

  @override
  String get consentScreenTitle => 'Terms & Privacy Consent';

  @override
  String get consentHeading => 'Review & Accept Legal Policies';

  @override
  String get consentDesc =>
      'Please review and manually accept our Terms & Conditions and Privacy Policy to continue using AgriSora.';

  @override
  String get consentRenewalNotice =>
      'Our mandatory legal policies have been updated. Please review the new version and confirm your consent to continue.';

  @override
  String get acceptTermsCheckbox =>
      'I have read and agree to the Terms & Conditions.';

  @override
  String get acceptPrivacyCheckbox =>
      'I have read and understood the Privacy Policy.';

  @override
  String get viewDocumentLink => 'Read full document';

  @override
  String get optionalPermissionsNote =>
      'Optional device permissions (GPS location, camera, gallery) are requested separately only when you choose to use those features.';

  @override
  String get acceptAndContinueBtn => 'Accept & Continue';

  @override
  String get savingConsentMsg => 'Saving consent...';

  @override
  String policyVersionBadge(String version) {
    return 'Version $version';
  }

  @override
  String effectiveDateBadge(String date) {
    return 'Effective $date';
  }

  @override
  String get referenceDocumentsHeading => 'Important Reference Notices';

  @override
  String get accountDeletionSectionTitle => 'Account & Data Controls';

  @override
  String get requestDataDeletionTitle => 'Request Data Deletion';

  @override
  String get requestDataDeletionSubtitle =>
      'Submit a formal DPDP Act personal data erasure request';

  @override
  String get deleteAccountTitle => 'Delete Account';

  @override
  String get deleteAccountSubtitle =>
      'Permanently erase your farmer account and personal records';

  @override
  String get dataDeletionDialogDesc =>
      'Submitting a data deletion request notifies AgriSora administrators under the Digital Personal Data Protection Act.';

  @override
  String get deletionReasonLabel => 'Reason (optional)';

  @override
  String get deletionRequestSuccessMsg =>
      'Your data deletion request has been submitted.';

  @override
  String get deleteAccountWarning =>
      'This action permanently deletes your farmer profile, saved crops, irrigation schedules, expenses, disease scans, chat history, and marketplace listings. Verify your email via OTP to confirm.';

  @override
  String get sendDeletionOtpBtn => 'Send Verification OTP';

  @override
  String get enterDeletionOtpLabel => 'Enter 6-Digit Verification OTP';

  @override
  String get confirmDeleteAccountBtn => 'Permanently Delete Account';

  @override
  String get accountDeletedSuccessMsg =>
      'Your account and personal data have been permanently deleted.';

  @override
  String consentHistorySummary(String termsVer, String privacyVer) {
    return 'Accepted Terms v$termsVer & Privacy v$privacyVer';
  }

  @override
  String get grievanceContactLabel => 'Grievance & Privacy Contact';
}
