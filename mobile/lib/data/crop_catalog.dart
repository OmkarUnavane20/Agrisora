import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class CropInfo {
  final String key;
  final String assetPath;
  final String nameEn;
  final String nameMr;
  final String nameHi;
  final Map<String, Map<String, String>> localized;

  const CropInfo({
    required this.key,
    required this.assetPath,
    required this.nameEn,
    required this.nameMr,
    required this.nameHi,
    required this.localized,
  });

  String displayName(String lang) {
    if (lang == 'mr') return nameMr;
    if (lang == 'hi') return nameHi;
    return nameEn;
  }

  Map<String, String> section(String lang) =>
      localized[lang] ?? localized['en'] ?? const {};
}

class CropCatalog {
  static const List<String> supportedCropKeys = [
    'apple',
    'banana',
    'blackgram',
    'chickpea',
    'coconut',
    'coffee',
    'cotton',
    'grapes',
    'jute',
    'kidneybeans',
    'lentil',
    'maize',
    'mango',
    'mothbeans',
    'mungbean',
    'muskmelon',
    'orange',
    'papaya',
    'pigeonpeas',
    'pomegranate',
    'rice',
    'watermelon',
  ];

  static final Map<String, String> _aliases = {
    'paddy': 'rice',
    'rice': 'rice',
    'भात (तांदूळ)': 'rice',
    'चावल (धान)': 'rice',
    'corn': 'maize',
    'maize': 'maize',
    'मका': 'maize',
    'मक्का': 'maize',
    'gram': 'chickpea',
    'chickpea': 'chickpea',
    'हरभरा': 'chickpea',
    'चना': 'chickpea',
    'kidney beans': 'kidneybeans',
    'kidneybeans': 'kidneybeans',
    'राजमा': 'kidneybeans',
    'pigeon peas': 'pigeonpeas',
    'pigeonpeas': 'pigeonpeas',
    'तूर': 'pigeonpeas',
    'अरहर (तूर)': 'pigeonpeas',
    'moth beans': 'mothbeans',
    'mothbeans': 'mothbeans',
    'मटकी': 'mothbeans',
    'मोठ': 'mothbeans',
    'mung bean': 'mungbean',
    'mungbean': 'mungbean',
    'मूग': 'mungbean',
    'मूंग': 'mungbean',
    'black gram': 'blackgram',
    'blackgram': 'blackgram',
    'उडीद': 'blackgram',
    'उड़द': 'blackgram',
    'lentil': 'lentil',
    'मसूर': 'lentil',
    'pomegranate': 'pomegranate',
    'डाळिंब': 'pomegranate',
    'अनार': 'pomegranate',
    'banana': 'banana',
    'केळी': 'banana',
    'केला': 'banana',
    'mango': 'mango',
    'आंबा': 'mango',
    'आम': 'mango',
    'grapes': 'grapes',
    'द्राक्षे': 'grapes',
    'अंगूर': 'grapes',
    'watermelon': 'watermelon',
    'कलिंगड': 'watermelon',
    'तरबूज': 'watermelon',
    'muskmelon': 'muskmelon',
    'खरबूज': 'muskmelon',
    'खरबूजा': 'muskmelon',
    'apple': 'apple',
    'सफरचंद': 'apple',
    'सेब': 'apple',
    'orange': 'orange',
    'संत्री': 'orange',
    'संतरा': 'orange',
    'papaya': 'papaya',
    'पपई': 'papaya',
    'पपीता': 'papaya',
    'coconut': 'coconut',
    'नारळ': 'coconut',
    'नारियल': 'coconut',
    'cotton': 'cotton',
    'कापूस': 'cotton',
    'कपास': 'cotton',
    'jute': 'jute',
    'ताग': 'jute',
    'पटसन (जूट)': 'jute',
    'coffee': 'coffee',
    'कॉफी': 'coffee',
  };

  static String? resolveKey(String? keyOrName) {
    if (keyOrName == null) return null;
    final clean = keyOrName.trim().toLowerCase();
    if (clean.isEmpty) return null;
    if (supportedCropKeys.contains(clean)) return clean;
    final directAlias = _aliases[clean];
    if (directAlias != null) return directAlias;
    final noSpaces = clean.replaceAll(' ', '');
    if (supportedCropKeys.contains(noSpaces)) return noSpaces;
    return null;
  }

  static String? imageAssetFor(String? keyOrName) {
    final key = resolveKey(keyOrName);
    if (key == null) return null;
    return 'assets/crops/$key.jpg';
  }

  static String localizedCropName(String keyOrName, String lang) {
    final key = resolveKey(keyOrName);
    if (key == null) return keyOrName;
    final meta = fallbackCrops[key];
    if (meta == null) return keyOrName;
    return meta.displayName(lang);
  }

  static String localizeSeason(BuildContext context, String seasonRaw) {
    final loc = AppLocalizations.of(context)!;
    switch (seasonRaw.trim().toLowerCase()) {
      case 'kharif':
        return loc.seasonKharif;
      case 'rabi':
        return loc.seasonRabi;
      case 'zaid':
        return loc.seasonZaid;
      case 'perennial':
        return loc.seasonPerennial;
      default:
        return seasonRaw;
    }
  }

  static String localizeCropStatus(BuildContext context, String statusRaw) {
    final loc = AppLocalizations.of(context)!;
    switch (statusRaw.trim().toLowerCase()) {
      case 'active':
        return loc.statusActive;
      case 'planned':
        return loc.statusPlanned;
      case 'harvested':
        return loc.statusHarvested;
      default:
        return statusRaw;
    }
  }

  /// Displays a real bundled crop photo with smooth placeholder & resilient fallback.
  static Widget buildCropImage(
    BuildContext context, {
    required String? cropKeyOrName,
    double width = 76,
    double height = 76,
    BorderRadius borderRadius = const BorderRadius.all(Radius.circular(14)),
  }) {
    final asset = imageAssetFor(cropKeyOrName);
    final cs = Theme.of(context).colorScheme;

    Widget fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: borderRadius,
      ),
      alignment: Alignment.center,
      child: Icon(Icons.eco_rounded, color: cs.primary, size: width * 0.44),
    );

    if (asset == null) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.asset(
        asset,
        width: width,
        height: height,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) return child;
          return Container(
            width: width,
            height: height,
            color: cs.primaryContainer.withValues(alpha: 0.45),
            alignment: Alignment.center,
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cs.primary,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  static const Map<String, CropInfo> fallbackCrops = {
    'rice': CropInfo(
      key: 'rice',
      assetPath: 'assets/crops/rice.jpg',
      nameEn: 'Rice',
      nameMr: 'भात (तांदूळ)',
      nameHi: 'चावल (धान)',
      localized: {
        'en': {
          'category': 'Cereal Grain',
          'season': 'Kharif (Monsoon)',
          'soil_suitability': 'Clayey loam or alluvial soil with good water retention',
          'water_level': 'High (Standing water / frequent irrigation)',
          'growing_duration': '110 - 150 days (Estimated)',
          'expected_yield': '18 - 25 quintals/acre (Estimated)',
        },
        'mr': {
          'category': 'तृणधान्य पीक',
          'season': 'खरीप (पावसाळी)',
          'soil_suitability': 'पाणी धरून ठेवणारी चिकणमाती किंवा गाळाची जमीन',
          'water_level': 'जास्त (सतत ओलावा / बांधीव पाणी)',
          'growing_duration': '११० - १५० दिवस (अंदाजित)',
          'expected_yield': '१८ - २५ क्विंटल/एकर (अंदाजित)',
        },
        'hi': {
          'category': 'अनाज फसल',
          'season': 'खरीफ (मानसून)',
          'soil_suitability': 'अच्छी जलधारण क्षमता वाली चिकनी दोमट या जलोढ़ मिट्टी',
          'water_level': 'अधिक (लगातार नमी / खड़ा पानी)',
          'growing_duration': '110 - 150 दिन (अनुमानित)',
          'expected_yield': '18 - 25 क्विंटल/एकड़ (अनुमानित)',
        },
      },
    ),
    'maize': CropInfo(
      key: 'maize',
      assetPath: 'assets/crops/maize.jpg',
      nameEn: 'Maize',
      nameMr: 'मका',
      nameHi: 'मक्का',
      localized: {
        'en': {'category': 'Cereal / Feed Grain', 'season': 'Kharif, Rabi & Summer'},
        'mr': {'category': 'तृणधान्य / चारा पीक', 'season': 'खरीप, रब्बी व उन्हाळी'},
        'hi': {'category': 'अनाज / चारा फसल', 'season': 'खरीफ, रबी एवं जायद'},
      },
    ),
    'chickpea': CropInfo(
      key: 'chickpea',
      assetPath: 'assets/crops/chickpea.jpg',
      nameEn: 'Chickpea',
      nameMr: 'हरभरा',
      nameHi: 'चना',
      localized: {
        'en': {'category': 'Pulse / Legume', 'season': 'Rabi (Winter)'},
        'mr': {'category': 'कडधान्य पीक', 'season': 'रब्बी (हिवाळी)'},
        'hi': {'category': 'दलहन फसल', 'season': 'रबी (सर्दियां)'},
      },
    ),
    'kidneybeans': CropInfo(
      key: 'kidneybeans',
      assetPath: 'assets/crops/kidneybeans.jpg',
      nameEn: 'Kidney Beans',
      nameMr: 'राजमा',
      nameHi: 'राजमा',
      localized: {
        'en': {'category': 'Pulse / Legume', 'season': 'Kharif / Rabi'},
        'mr': {'category': 'कडधान्य पीक', 'season': 'खरीप / रब्बी'},
        'hi': {'category': 'दलहन फसल', 'season': 'खरीफ / रबी'},
      },
    ),
    'pigeonpeas': CropInfo(
      key: 'pigeonpeas',
      assetPath: 'assets/crops/pigeonpeas.jpg',
      nameEn: 'Pigeon Peas',
      nameMr: 'तूर',
      nameHi: 'अरहर (तूर)',
      localized: {
        'en': {'category': 'Pulse / Legume', 'season': 'Kharif'},
        'mr': {'category': 'कडधान्य पीक', 'season': 'खरीप'},
        'hi': {'category': 'दलहन फसल', 'season': 'खरीफ'},
      },
    ),
    'mothbeans': CropInfo(
      key: 'mothbeans',
      assetPath: 'assets/crops/mothbeans.jpg',
      nameEn: 'Moth Beans',
      nameMr: 'मटकी',
      nameHi: 'मोठ',
      localized: {
        'en': {'category': 'Arid Pulse', 'season': 'Kharif'},
        'mr': {'category': 'कोरडवाहू कडधान्य', 'season': 'खरीप'},
        'hi': {'category': 'शुष्क दलहन', 'season': 'खरीफ'},
      },
    ),
    'mungbean': CropInfo(
      key: 'mungbean',
      assetPath: 'assets/crops/mungbean.jpg',
      nameEn: 'Mung Bean',
      nameMr: 'मूग',
      nameHi: 'मूंग',
      localized: {
        'en': {'category': 'Short-Duration Pulse', 'season': 'Kharif & Summer'},
        'mr': {'category': 'अल्प मुदतीचे कडधान्य', 'season': 'खरीप व उन्हाळी'},
        'hi': {'category': 'अल्प अवधि दलहन', 'season': 'खरीफ एवं जायद'},
      },
    ),
    'blackgram': CropInfo(
      key: 'blackgram',
      assetPath: 'assets/crops/blackgram.jpg',
      nameEn: 'Black Gram',
      nameMr: 'उडीद',
      nameHi: 'उड़द',
      localized: {
        'en': {'category': 'Pulse / Legume', 'season': 'Kharif & Summer'},
        'mr': {'category': 'कडधान्य पीक', 'season': 'खरीप व उन्हाळी'},
        'hi': {'category': 'दलहन फसल', 'season': 'खरीफ एवं जायद'},
      },
    ),
    'lentil': CropInfo(
      key: 'lentil',
      assetPath: 'assets/crops/lentil.jpg',
      nameEn: 'Lentil',
      nameMr: 'मसूर',
      nameHi: 'मसूर',
      localized: {
        'en': {'category': 'Rabi Pulse', 'season': 'Rabi (Winter)'},
        'mr': {'category': 'रब्बी कडधान्य', 'season': 'रब्बी (हिवाळी)'},
        'hi': {'category': 'रबी दलहन', 'season': 'रबी (सर्दियां)'},
      },
    ),
    'pomegranate': CropInfo(
      key: 'pomegranate',
      assetPath: 'assets/crops/pomegranate.jpg',
      nameEn: 'Pomegranate',
      nameMr: 'डाळिंब',
      nameHi: 'अनार',
      localized: {
        'en': {'category': 'Orchard Fruit Crop', 'season': 'Perennial'},
        'mr': {'category': 'फळबाग पीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'बागवानी फल फसल', 'season': 'बहुवर्षीय'},
      },
    ),
    'banana': CropInfo(
      key: 'banana',
      assetPath: 'assets/crops/banana.jpg',
      nameEn: 'Banana',
      nameMr: 'केळी',
      nameHi: 'केला',
      localized: {
        'en': {'category': 'Tropical Fruit', 'season': 'Year-round'},
        'mr': {'category': 'फळबाग पीक', 'season': 'वर्षभर'},
        'hi': {'category': 'उष्णकटिबंधीय फल', 'season': 'साल भर'},
      },
    ),
    'mango': CropInfo(
      key: 'mango',
      assetPath: 'assets/crops/mango.jpg',
      nameEn: 'Mango',
      nameMr: 'आंबा',
      nameHi: 'आम',
      localized: {
        'en': {'category': 'Orchard Tree Crop', 'season': 'Perennial'},
        'mr': {'category': 'फळबाग वृक्ष पीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'बागवानी वृक्ष फल', 'season': 'बहुवर्षीय'},
      },
    ),
    'grapes': CropInfo(
      key: 'grapes',
      assetPath: 'assets/crops/grapes.jpg',
      nameEn: 'Grapes',
      nameMr: 'द्राक्षे',
      nameHi: 'अंगूर',
      localized: {
        'en': {'category': 'Vineyard Fruit Crop', 'season': 'Perennial'},
        'mr': {'category': 'वेलवर्गीय फळपीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'बेल वाली फल फसल', 'season': 'बहुवर्षीय'},
      },
    ),
    'watermelon': CropInfo(
      key: 'watermelon',
      assetPath: 'assets/crops/watermelon.jpg',
      nameEn: 'Watermelon',
      nameMr: 'कलिंगड',
      nameHi: 'तरबूज',
      localized: {
        'en': {'category': 'Cucurbit Fruit', 'season': 'Summer / Zaid'},
        'mr': {'category': 'वेलवर्गीय फळ', 'season': 'उन्हाळी'},
        'hi': {'category': 'कद्दूवर्गीय फल', 'season': 'जायद (गर्मी)'},
      },
    ),
    'muskmelon': CropInfo(
      key: 'muskmelon',
      assetPath: 'assets/crops/muskmelon.jpg',
      nameEn: 'Muskmelon',
      nameMr: 'खरबूज',
      nameHi: 'खरबूजा',
      localized: {
        'en': {'category': 'Cucurbit Fruit', 'season': 'Summer / Zaid'},
        'mr': {'category': 'वेलवर्गीय फळ', 'season': 'उन्हाळी'},
        'hi': {'category': 'कद्दूवर्गीय फल', 'season': 'जायद (गर्मी)'},
      },
    ),
    'apple': CropInfo(
      key: 'apple',
      assetPath: 'assets/crops/apple.jpg',
      nameEn: 'Apple',
      nameMr: 'सफरचंद',
      nameHi: 'सेब',
      localized: {
        'en': {'category': 'Temperate Fruit', 'season': 'Perennial'},
        'mr': {'category': 'समशीतोष्ण फळपीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'शीतोष्ण फल', 'season': 'बहुवर्षीय'},
      },
    ),
    'orange': CropInfo(
      key: 'orange',
      assetPath: 'assets/crops/orange.jpg',
      nameEn: 'Orange',
      nameMr: 'संत्री',
      nameHi: 'संतरा',
      localized: {
        'en': {'category': 'Citrus Fruit', 'season': 'Perennial'},
        'mr': {'category': 'लिंबूवर्गीय फळ', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'नींबूवर्गीय फल', 'season': 'बहुवर्षीय'},
      },
    ),
    'papaya': CropInfo(
      key: 'papaya',
      assetPath: 'assets/crops/papaya.jpg',
      nameEn: 'Papaya',
      nameMr: 'पपई',
      nameHi: 'पपीता',
      localized: {
        'en': {'category': 'Tropical Fruit', 'season': 'Year-round'},
        'mr': {'category': 'फळबाग पीक', 'season': 'वर्षभर'},
        'hi': {'category': 'उष्णकटिबंधीय फल', 'season': 'साल भर'},
      },
    ),
    'coconut': CropInfo(
      key: 'coconut',
      assetPath: 'assets/crops/coconut.jpg',
      nameEn: 'Coconut',
      nameMr: 'नारळ',
      nameHi: 'नारियल',
      localized: {
        'en': {'category': 'Plantation Palm', 'season': 'Perennial'},
        'mr': {'category': 'बागायती पीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'बागवानी ताड़ फसल', 'season': 'बहुवर्षीय'},
      },
    ),
    'cotton': CropInfo(
      key: 'cotton',
      assetPath: 'assets/crops/cotton.jpg',
      nameEn: 'Cotton',
      nameMr: 'कापूस',
      nameHi: 'कपास',
      localized: {
        'en': {'category': 'Commercial Fiber Crop', 'season': 'Kharif'},
        'mr': {'category': 'नगदी तंतू पीक', 'season': 'खरीप'},
        'hi': {'category': 'वाणिज्यिक रेशा फसल', 'season': 'खरीफ'},
      },
    ),
    'jute': CropInfo(
      key: 'jute',
      assetPath: 'assets/crops/jute.jpg',
      nameEn: 'Jute',
      nameMr: 'ताग',
      nameHi: 'पटसन (जूट)',
      localized: {
        'en': {'category': 'Bast Fiber Crop', 'season': 'Kharif'},
        'mr': {'category': 'तंतू पीक', 'season': 'खरीप'},
        'hi': {'category': 'रेशा फसल', 'season': 'खरीफ'},
      },
    ),
    'coffee': CropInfo(
      key: 'coffee',
      assetPath: 'assets/crops/coffee.jpg',
      nameEn: 'Coffee',
      nameMr: 'कॉफी',
      nameHi: 'कॉफी',
      localized: {
        'en': {'category': 'Plantation Beverage Crop', 'season': 'Perennial'},
        'mr': {'category': 'बागायती पेय पीक', 'season': 'बहुवार्षिक'},
        'hi': {'category': 'बागवानी पेय फसल', 'season': 'बहुवर्षीय'},
      },
    ),
  };
}
