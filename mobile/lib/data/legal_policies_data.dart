enum LegalDocumentType {
  termsAndConditions('terms_and_conditions'),
  privacyPolicy('privacy_policy'),
  aiDisclaimer('ai_disclaimer'),
  farmerGuidelines('farmer_guidelines');

  final String policyId;
  const LegalDocumentType(this.policyId);

  static LegalDocumentType? fromId(String? id) {
    for (final doc in values) {
      if (doc.policyId == id) return doc;
    }
    return null;
  }
}

class LegalSection {
  final String heading;
  final String body;
  const LegalSection({required this.heading, required this.body});
}

class LegalPolicyDocument {
  final LegalDocumentType type;
  final String title;
  final String version;
  final String effectiveDate;
  final List<LegalSection> sections;
  final String? serverOverrideBody;

  const LegalPolicyDocument({
    required this.type,
    required this.title,
    required this.version,
    required this.effectiveDate,
    required this.sections,
    this.serverOverrideBody,
  });
}

class LegalPoliciesRepository {
  static const String grievanceEmail = 'omkarunavane18plus@gmail.com';
  static const String defaultVersion = '1.0';
  static const String defaultEffectiveDate = '2026-12-19';

  static LegalPolicyDocument getDocument(
    LegalDocumentType type,
    String languageCode, {
    Map<String, dynamic>? serverPolicyPayload,
  }) {
    final lang = (languageCode == 'mr' || languageCode == 'hi') ? languageCode : 'en';
    final version = serverPolicyPayload?['version']?.toString() ?? defaultVersion;
    final effectiveDate =
        serverPolicyPayload?['effectiveDate']?.toString() ?? defaultEffectiveDate;
    final serverContent = serverPolicyPayload?['content']?.toString();
    final hasCustomServerText =
        serverContent != null && serverContent.trim().isNotEmpty && version != defaultVersion;

    switch (type) {
      case LegalDocumentType.termsAndConditions:
        return LegalPolicyDocument(
          type: type,
          title: _titleFor(type, lang),
          version: version,
          effectiveDate: effectiveDate,
          sections: _termsSections(lang),
          serverOverrideBody: hasCustomServerText ? serverContent : null,
        );
      case LegalDocumentType.privacyPolicy:
        return LegalPolicyDocument(
          type: type,
          title: _titleFor(type, lang),
          version: version,
          effectiveDate: effectiveDate,
          sections: _privacySections(lang),
          serverOverrideBody: hasCustomServerText ? serverContent : null,
        );
      case LegalDocumentType.aiDisclaimer:
        return LegalPolicyDocument(
          type: type,
          title: _titleFor(type, lang),
          version: version,
          effectiveDate: effectiveDate,
          sections: _aiDisclaimerSections(lang),
          serverOverrideBody: hasCustomServerText ? serverContent : null,
        );
      case LegalDocumentType.farmerGuidelines:
        return LegalPolicyDocument(
          type: type,
          title: _titleFor(type, lang),
          version: version,
          effectiveDate: effectiveDate,
          sections: _guidelinesSections(lang),
          serverOverrideBody: hasCustomServerText ? serverContent : null,
        );
    }
  }

  static String _titleFor(LegalDocumentType type, String lang) {
    switch (type) {
      case LegalDocumentType.termsAndConditions:
        return {'en': 'Terms & Conditions', 'mr': 'अटी व शर्ती', 'hi': 'नियम और शर्तें'}[lang]!;
      case LegalDocumentType.privacyPolicy:
        return {'en': 'Privacy Policy', 'mr': 'गोपनीयता धोरण', 'hi': 'गोपनीयता नीति'}[lang]!;
      case LegalDocumentType.aiDisclaimer:
        return {
          'en': 'AI Disclaimer',
          'mr': 'AI अस्वीकरण (Disclaimer)',
          'hi': 'AI अस्वीकरण (Disclaimer)',
        }[lang]!;
      case LegalDocumentType.farmerGuidelines:
        return {
          'en': 'Farmer Usage Guidelines',
          'mr': 'शेतकरी वापर मार्गदर्शक तत्त्वे',
          'hi': 'किसान उपयोग दिशानिर्देश',
        }[lang]!;
    }
  }

  static List<LegalSection> _termsSections(String lang) {
    if (lang == 'mr') {
      return const [
        LegalSection(
          heading: '१. ओळख व स्वीकृती',
          body: 'AgriSora वापरून तुम्ही या अटी व शर्ती तसेच भारतातील लागू कायद्यांचे पालन करण्यास संमती देता.',
        ),
        LegalSection(
          heading: '२. पात्रता',
          body: 'AgriSora वापरण्यासाठी तुमचे वय किमान १८ वर्षे असणे आवश्यक आहे किंवा कुटुंबाच्या शेतीसाठी कायदेशीर परवानगी असणे गरजेचे आहे.',
        ),
        LegalSection(
          heading: '३. खाते नोंदणी व सुरक्षितता',
          body: 'शेतकरी लॉगिन पासवर्डशिवाय ६-अंकी ईमेल OTP द्वारे केले जाते. अचूक नोंदणी माहिती देणे व तुमचा OTP कोड गोपनीय ठेवणे ही तुमची जबाबदारी आहे.',
        ),
        LegalSection(
          heading: '४. अ‍ॅप वापराचे नियम',
          body: 'पीक रोग निदान, पीक शिफारस, हवामान, स्मार्ट सिंचन, बाजारभाव अंदाज, खर्च नोंद आणि शेतकरी बाजारपेठ यांचा वापर फक्त वैध शेतीच्या कामासाठीच करावा.',
        ),
        LegalSection(
          heading: '५. शेतकऱ्याच्या जबाबदाऱ्या',
          body: 'रासायनिक फवारणी, खते किंवा सिंचन करण्यापूर्वी प्रत्यक्ष शेतातील परिस्थिती व कृषी तज्ज्ञांचा सल्ला तपासून निर्णय घेणे आवश्यक आहे.',
        ),
        LegalSection(
          heading: '६. प्रतिबंधित कृत्ये',
          body: 'OTP प्रणालीचा गैरवापर करणे, बनावट बाजारपेठ जाहिराती टाकणे, शेतीशी असंबंधित किंवा आक्षेपार्ह फोटो अपलोड करणे किंवा इतर खात्यांमध्ये अनधिकृत प्रवेश करण्याचा प्रयत्न करणे सक्त मनाई आहे.',
        ),
        LegalSection(
          heading: '७. AI सेवांच्या मर्यादा',
          body: 'AI आधारित रोग निदान, पीक शिफारशी व बाजारभाव अंदाज हे केवळ मदतीसाठी आहेत. अंतिम निर्णयासाठी कृषी विज्ञान केंद्र (KVK) किंवा कृषी तज्ज्ञांचा सल्ला घ्या.',
        ),
        LegalSection(
          heading: '८. बाजारपेठ वापर अटी',
          body: 'शेतकरी बाजारपेठेत केवळ खऱ्या उत्पादनाची अचूक माहिती व दर टाकावेत. प्रत्यक्ष खरेदी-विक्री व्यवहारासाठी AgriSora जबाबदार राहणार नाही.',
        ),
        LegalSection(
          heading: '९. बौद्धिक संपदा',
          body: 'AgriSora चे नाव, लोगो, सॉफ्टवेअर रचना आणि मार्गदर्शक मजकूर हे AgriSora प्रकल्पाची मालमत्ता आहे.',
        ),
        LegalSection(
          heading: '१०. खाते निलंबन व समाप्ती',
          body: 'नियमांचे उल्लंघन केल्यास खाते निष्क्रिय केले जाऊ शकते. तुम्ही सेटिंग्जमधून कधीही खाते हटवू शकता.',
        ),
        LegalSection(
          heading: '११. दायित्वाची मर्यादा',
          body: 'हवामान बदल, पीक नुकसान, बाजारभाव चढ-उतार किंवा AI अंदाजांमुळे होणाऱ्या कोणत्याही अप्रत्यक्ष नुकसानासाठी AgriSora जबाबदार नाही.',
        ),
        LegalSection(
          heading: '१२. अटींमध्ये बदल',
          body: 'महत्त्वाच्या अटी बदलल्यास नवीन आवृत्तीसह तुम्हाला पुन्हा संमती विचारली जाईल.',
        ),
        LegalSection(
          heading: '१३. संपर्क माहिती',
          body: 'कोणत्याही मदतीसाठी किंवा कायदेशीर शंकेसाठी संपर्क करा: $grievanceEmail',
        ),
      ];
    }
    if (lang == 'hi') {
      return const [
        LegalSection(
          heading: '1. परिचय और स्वीकृति',
          body: 'AgriSora का उपयोग करके आप इन नियमों और शर्तों तथा भारत के लागू कानूनों का पालन करने के लिए सहमत होते हैं।',
        ),
        LegalSection(
          heading: '2. पात्रता',
          body: 'AgriSora उपयोग करने के लिए आपकी आयु कम से कम 18 वर्ष होनी चाहिए या आपको अपने कृषि परिवार की ओर से अधिकृत होना चाहिए।',
        ),
        LegalSection(
          heading: '3. खाता पंजीकरण और सुरक्षा',
          body: 'किसान लॉगिन पासवर्ड-रहित 6-अंकीय ईमेल OTP सत्यापन से होता है। सही जानकारी देना और OTP कोड गोपनीय रखना आपकी जिम्मेदारी है।',
        ),
        LegalSection(
          heading: '4. ऐप उपयोग के नियम',
          body: 'रोग पहचान, फसल सिफारिश, स्थानीय मौसम, स्मार्ट सिंचाई, मंडी भाव अनुमान, खर्च प्रबंधन और किसान बाज़ार केवल वैध कृषि उपयोग के लिए हैं।',
        ),
        LegalSection(
          heading: '5. किसान की जिम्मेदारियां',
          body: 'दवा छिड़काव, उर्वरक या सिंचाई लागू करने से पहले खेत की वास्तविक स्थिति और स्थानीय कृषि विशेषज्ञ की सलाह अवश्य जांचें।',
        ),
        LegalSection(
          heading: '6. निषिद्ध गतिविधियां',
          body: 'OTP प्रणाली का दुरुपयोग, फर्जी बाज़ार लिस्टिंग, गैर-फसल या हानिकारक चित्र अपलोड करना, या अनधिकृत डेटा एक्सेस का प्रयास सख्त वर्जित है।',
        ),
        LegalSection(
          heading: '7. AI सेवा की सीमाएं',
          body: 'सभी AI निदान, फसल सुझाव और मंडी भाव केवल निर्णय-सहायता के लिए हैं। महत्वपूर्ण निर्णय के लिए कृषि विज्ञान केंद्र (KVK) से परामर्श करें।',
        ),
        LegalSection(
          heading: '8. मार्केटप्लेस उपयोग की शर्तें',
          body: 'मंडी में केवल वास्तविक उपज की सही मात्रा और मूल्य लिखें। ऐप के बाहर होने वाले लेन-देन के लिए AgriSora पक्षकार नहीं है।',
        ),
        LegalSection(
          heading: '9. बौद्धिक संपदा',
          body: 'AgriSora का नाम, लोगो, कोड और सामग्री AgriSora परियोजना की संपत्ति है।',
        ),
        LegalSection(
          heading: '10. खाता निलंबन और समाप्ति',
          body: 'नियम उल्लंघन पर खाता निलंबित किया जा सकता है। आप सेटिंग्स से कभी भी अपना खाता हटा सकते हैं।',
        ),
        LegalSection(
          heading: '11. दायित्व की सीमा',
          body: 'कानून द्वारा अनुमत सीमा तक, फसल हानि, मौसम परिवर्तन या बाजार जोखिमों के लिए AgriSora उत्तरदायी नहीं होगा।',
        ),
        LegalSection(
          heading: '12. शर्तों में संशोधन',
          body: 'नीति के महत्वपूर्ण अपडेट होने पर ऐप आपसे नए संस्करण की सहमति फिर से मांगेगा।',
        ),
        LegalSection(
          heading: '13. संपर्क जानकारी',
          body: 'सहायता या कानूनी जानकारी के लिए ईमेल करें: $grievanceEmail',
        ),
      ];
    }
    return const [
      LegalSection(
        heading: '1. Introduction and Acceptance',
        body: 'Welcome to AgriSora. By creating a farmer account or accessing our advisory services, you agree to be bound by these Terms & Conditions and applicable laws of India.',
      ),
      LegalSection(
        heading: '2. Eligibility',
        body: 'You must be at least 18 years old, or legally authorized on behalf of an agricultural household or farm entity, to register and operate a farmer account.',
      ),
      LegalSection(
        heading: '3. Account Registration and Security',
        body: 'Farmer sign-in is passwordless via a time-limited 6-digit Email OTP. You are responsible for accurate registration details and keeping your email mailbox and OTP verification codes confidential.',
      ),
      LegalSection(
        heading: '4. Rules for Application Usage',
        body: 'AgriSora offers AI disease detection, crop recommendations, local GPS weather, irrigation advisories, mandi trends, farm expenses, and marketplace tools strictly for lawful agricultural purposes.',
      ),
      LegalSection(
        heading: '5. Farmer Responsibilities',
        body: 'You agree to keep profile details accurate, inspect actual field conditions before applying chemicals or irrigation, and comply with all agricultural regulations.',
      ),
      LegalSection(
        heading: '6. Prohibited Activities',
        body: 'Automated OTP abuse, uploading unrelated/harmful media, posting deceptive marketplace listings, impersonating officials or other farmers, or attempting unauthorized system access is prohibited.',
      ),
      LegalSection(
        heading: '7. AI-Based Service Limitations',
        body: 'Disease diagnostics, crop suitability scores, and price forecasts are advisory estimates only. Always verify treatment and financial decisions with Krishi Vigyan Kendra (KVK) or an agronomist.',
      ),
      LegalSection(
        heading: '8. Marketplace Usage Conditions',
        body: 'Marketplace listings must reflect real produce quantities, units, and honest pricing. AgriSora facilitates farmer-buyer contact only and is not a party to financial settlements.',
      ),
      LegalSection(
        heading: '9. Intellectual Property',
        body: 'The AgriSora name, emblem, software architecture, localized UI, and advisory templates remain the property of the AgriSora platform.',
      ),
      LegalSection(
        heading: '10. Account Suspension and Termination',
        body: 'Administrators may disable accounts involved in fraud or policy abuse. You may permanently delete your account or request data erasure at any time from Farmer Settings.',
      ),
      LegalSection(
        heading: '11. Limitation of Liability',
        body: 'To the fullest extent allowed under Indian law, AgriSora is not liable for crop losses, weather damage, market swings, or indirect damages resulting from reliance on advisory outputs.',
      ),
      LegalSection(
        heading: '12. Modifications to Terms',
        body: 'If these Terms change materially, the version number increases and AgriSora will require renewed explicit consent before continuing access.',
      ),
      LegalSection(
        heading: '13. Contact Information',
        body: 'For support, feedback, or legal questions, contact: $grievanceEmail',
      ),
    ];
  }

  static List<LegalSection> _privacySections(String lang) {
    if (lang == 'mr') {
      return const [
        LegalSection(
          heading: '१. DPDP कायदा (भारत) अनुरूपता',
          body: 'AgriSora तुमची वैयक्तिक माहिती भारताच्या डिजिटल वैयक्तिक डेटा संरक्षण कायदा, २०२३ (DPDP Act) आणि लागू नियमांनुसार हाताळते.',
        ),
        LegalSection(
          heading: '२. आम्ही कोणती माहिती गोळा करतो',
          body: '• वैयक्तिक व संपर्क माहिती: पूर्ण नाव, पडताळलेला ईमेल पत्ता, मोबाईल नंबर.\n• शेती व स्थान माहिती: राज्य, जिल्हा, तालुका, गाव, ऐच्छिक शेती क्षेत्रफळ (एकर), ऐच्छिक प्रोफाइल फोटो.\n• डिव्हाइस परवानग्या (ऐच्छिक): तुम्ही लोकेशन बटन वापरल्यास GPS निर्देशांक, तसेच पिकाचे फोटो किंवा प्रोफाइल फोटो अपलोड केल्यास कॅमेरा/गॅलरी प्रवेश.\n• कृषी नोंदी: जतन केलेली पिके, सिंचन वेळापत्रक, खर्च, रोग तपासणी फोटो व चॅट प्रश्न.',
        ),
        LegalSection(
          heading: '३. प्रमाणीकरण, साठवणूक व सुरक्षा',
          body: 'आम्ही Firebase Authentication आणि Cloud Firestore (प्रकल्प AgroSmart) तसेच सुरक्षित Flask सर्व्हर डेटाबेस वापरतो. OTP कोड सर्व्हरवर PBKDF2 हॅशिंगने सुरक्षित केले जातात. संमती नोंदी आवृत्ती व वेळेसह जतन केल्या जातात.',
        ),
        LegalSection(
          heading: '४. तृतीय-पक्ष सेवा व डेटा शेअरिंग',
          body: 'अ‍ॅपमधील थेट सुविधा देण्यासाठी केवळ आवश्यक तांत्रिक माहिती संबंधित सेवांशी शेअर केली जाते:\n• Google Firebase (Authentication आणि Firestore) — खाते व संमती व्यवस्थापनासाठी.\n• ईमेल सेवा (SMTP / Resend) — ६-अंकी OTP ईमेल पाठवण्यासाठी.\n• Google Gemini API — AI Agri Mitra चॅटमधील प्रश्नांना उत्तरे देण्यासाठी.\n• हवामान व भू-स्थान सेवा (Open-Meteo, OpenWeatherMap, OpenStreetMap Nominatim) — स्थानिक हवामान व गाव/तालुका ओळखण्यासाठी GPS निर्देशांक.\nAgriSora तुमचा वैयक्तिक डेटा कधीही विकत नाही.',
        ),
        LegalSection(
          heading: '५. डेटा जतन कालावधी व खाते हटवणे',
          body: 'तुमचे खाते सक्रिय असेपर्यंत डेटा जतन राहतो. तुम्ही सेटिंग्जमधून डेटा हटवण्याची विनंती करू शकता किंवा ईमेल OTP पडताळणीद्वारे खाते व वैयक्तिक माहिती कायमची हटवू शकता.',
        ),
        LegalSection(
          heading: '६. वापरकर्ता हक्क व तक्रार संपर्क',
          body: 'तुम्हाला तुमची माहिती पाहण्याचा, सुधारण्याचा व हटवण्याचा पूर्ण अधिकार आहे. गोपनीयता तक्रारीसाठी संपर्क: $grievanceEmail',
        ),
      ];
    }
    if (lang == 'hi') {
      return const [
        LegalSection(
          heading: '1. DPDP अधिनियम (भारत) अनुपालन',
          body: 'AgriSora आपका व्यक्तिगत डेटा डिजिटल व्यक्तिगत डेटा संरक्षण अधिनियम, 2023 (DPDP Act) और लागू भारतीय नियमों के अनुरूप संसाधित करता है।',
        ),
        LegalSection(
          heading: '2. हम क्या जानकारी एकत्र करते हैं',
          body: '• पहचान और संपर्क: पूरा नाम, सत्यापित ईमेल पता, मोबाइल नंबर।\n• खेत और स्थान विवरण: राज्य, जिला, तहसील, गाँव, वैकल्पिक खेत क्षेत्रफल (एकड़), वैकल्पिक प्रोफ़ाइल फ़ोटो।\n• डिवाइस अनुमतियां (वैकल्पिक): स्थान पता लगाने पर GPS निर्देशांक, और फसल पत्ती या प्रोफ़ाइल फ़ोटो चुनने पर कैमरा/गैलरी अनुमति।\n• उपयोग डेटा: फसल रिकॉर्ड, सिंचाई कार्यक्रम, खर्च, रोग जांच छवियाँ और AI चैट प्रश्न।',
        ),
        LegalSection(
          heading: '3. प्रमाणीकरण, भंडारण और सुरक्षा',
          body: 'AgriSora Firebase Authentication, Cloud Firestore (प्रोजेक्ट AgroSmart) और Flask डेटाबेस का उपयोग करता है। OTP कोड सर्वर पर PBKDF2 से हैश किए जाते हैं और सहमति इतिहास अपरिवर्तनीय रूप से सहेजा जाता है।',
        ),
        LegalSection(
          heading: '4. तृतीय-पक्ष सेवाएं और डेटा साझाकरण',
          body: 'सटीक सेवा प्रदान करने के लिए केवल आवश्यक डेटा संबंधित प्रदाताओं के साथ साझा किया जाता है:\n• Google Firebase (Auth और Cloud Firestore) — पहचान और प्रोफ़ाइल/सहमति संग्रहण के लिए।\n• ईमेल डिलीवरी सेवा (SMTP / Resend) — 6-अंकीय OTP भेजने के लिए।\n• Google Gemini API — AI Agri Mitra चैट उत्तर तैयार करने के लिए।\n• मौसम और जियोकोडिंग प्रदाता (Open-Meteo, OpenWeatherMap, OpenStreetMap Nominatim) — स्थानीय मौसम व गांव-तहसील पहचान हेतु GPS निर्देशांक।\nAgriSora किसी भी विज्ञापनदाता को आपका डेटा नहीं बेचता है।',
        ),
        LegalSection(
          heading: '5. डेटा प्रतिधारण और खाता विलोपन',
          body: 'खाता सक्रिय रहने तक आपका डेटा सुरक्षित रहता है। आप सेटिंग्स से डेटा हटाने का अनुरोध दर्ज कर सकते हैं या ईमेल OTP पुनर्प्रमाणीकरण द्वारा अपना खाता और व्यक्तिगत डेटा स्थायी रूप से हटा सकते हैं।',
        ),
        LegalSection(
          heading: '6. उपयोगकर्ता अधिकार और शिकायत संपर्क',
          body: 'आपको अपने डेटा को देखने, सुधारने और मिटाने का अधिकार है। गोपनीयता संपर्क: $grievanceEmail',
        ),
      ];
    }
    return const [
      LegalSection(
        heading: '1. Legal Compliance (DPDP Act, India)',
        body: 'AgriSora processes farmer personal data in line with India\'s Digital Personal Data Protection Act, 2023 (DPDP Act) and applicable rules.',
      ),
      LegalSection(
        heading: '2. Personal Data Collected',
        body: '• Identity & Contact: Full name, verified email address, and mobile number.\n• Farm & Location Profile: State, district, taluka, village, optional farm land area (acres), and optional profile photo.\n• Optional Permissions: Precise GPS coordinates (only when you tap location detection or weather refresh) and camera/gallery access (only when you capture/select crop leaf or avatar images).\n• Farm Records: Disease scan history, saved crops, watering schedules, farm expenses, marketplace listings, and chatbot queries.',
      ),
      LegalSection(
        heading: '3. Firebase Authentication, Firestore & Security',
        body: 'AgriSora integrates Firebase Authentication, Cloud Firestore (project AgroSmart), and our Flask backend database. 6-digit OTPs are salted and hashed with PBKDF2-SHA256 server-side and never exposed or stored in plaintext. Consent records preserve version and timestamp history immutably.',
      ),
      LegalSection(
        heading: '4. Third-Party Integrations & Honest Data Sharing',
        body: 'AgriSora shares specific request data with external processors strictly to deliver requested features:\n• Google Firebase (Authentication & Cloud Firestore) for identity and profile/consent storage.\n• Email Delivery Provider (SMTP / Resend) to deliver 6-digit login and deletion verification OTPs.\n• Google Gemini API when you submit agricultural questions in AI Agri Mitra.\n• Weather & Geocoding Providers (Open-Meteo, OpenWeatherMap, OpenStreetMap Nominatim) using GPS coordinates to fetch local weather and resolve village/taluka names.\nAgriSora does NOT sell personal data to third parties or advertisers.',
      ),
      LegalSection(
        heading: '5. Data Retention & Account Deletion',
        body: 'Profile and farm records remain active while your account is active. Under Farmer Settings, you can submit a formal Data Deletion Request or permanently delete your account after fresh 6-digit Email OTP reauthentication, removing your personal profile, uploaded media, farm logs, and Firebase account (retaining only minimal non-PII security/compliance erasure logs where legally required).',
      ),
      LegalSection(
        heading: '6. User Rights & Grievance Contact',
        body: 'You have the right to access, correct, request erasure of, or permanently delete your personal data. Contact our Privacy & Grievance desk at: $grievanceEmail',
      ),
    ];
  }

  static List<LegalSection> _aiDisclaimerSections(String lang) {
    if (lang == 'mr') {
      return const [
        LegalSection(
          heading: '१. AI रोग ओळख मर्यादा',
          body: 'पानांच्या फोटोवरून केलेले निदान प्रकाश, फोकस आणि पानाच्या अवस्थेवर अवलंबून असते; त्यामुळे परिणाम चुकीचा येऊ शकतो.',
        ),
        LegalSection(
          heading: '२. पीक शिफारशी केवळ मार्गदर्शन आहेत',
          body: 'मातीच्या NPK व pH वर आधारित पीक शिफारशी या सल्लागार सूचना आहेत, निश्चित हमी नाहीत.',
        ),
        LegalSection(
          heading: '३. हवामान व बाजारभाव अंदाज',
          body: 'हवामान अंदाज बदलू शकतात आणि मंडी भाव अंदाज हे सांख्यिकीय अनुमान आहेत; प्रत्यक्ष लिलाव दर बाजारावर अवलंबून असतात.',
        ),
        LegalSection(
          heading: '४. तज्ज्ञ सल्ला व कोणतीही हमी नाही',
          body: 'कोणत्याही फवारणीपूर्वी स्थानिक कृषी विज्ञान केंद्र (KVK) किंवा कृषी अधिकाऱ्याचा सल्ला घ्या. AgriSora पीक उत्पन्न, नफा किंवा उपचारांच्या परिणामांची हमी देत नाही.',
        ),
      ];
    }
    if (lang == 'hi') {
      return const [
        LegalSection(
          heading: '1. AI रोग पहचान की सीमाएं',
          body: 'पत्ती की तस्वीर से रोग पहचान रोशनी, फोकस और फसल की स्थिति पर निर्भर करती है और गलत परिणाम भी दे सकती है।',
        ),
        LegalSection(
          heading: '2. फसल सिफारिशें केवल सुझाव हैं',
          body: 'मिट्टी NPK व मौसम आधारित फसल सुझाव निर्णय सहायता के लिए हैं, अनिवार्य निर्देश नहीं।',
        ),
        LegalSection(
          heading: '3. मौसम और मंडी भाव पूर्वानुमान',
          body: 'मौसम पूर्वानुमान गारंटीड नहीं हैं और मंडी मूल्य पूर्वानुमान सांख्यिकीय अनुमान हैं।',
        ),
        LegalSection(
          heading: '4. स्थानीय विशेषज्ञ सलाह व कोई गारंटी नहीं',
          body: 'महत्वपूर्ण निर्णय व कीटनाशक छिड़काव से पहले अपने स्थानीय कृषि विज्ञान केंद्र (KVK) से परामर्श करें। AgriSora उपज, लाभ या उपचार परिणाम की गारंटी नहीं देता है।',
        ),
      ];
    }
    return const [
      LegalSection(
        heading: '1. AI-Assisted Crop Disease Identification',
        body: 'Automated image analysis depends on lighting, focus, leaf framing, and growth stage, and may produce inaccurate or uncertain classifications.',
      ),
      LegalSection(
        heading: '2. Crop Recommendations Are Advisory Suggestions',
        body: 'NPK, soil pH, and climate crop suggestions support farm planning and are not guaranteed agricultural prescriptions.',
      ),
      LegalSection(
        heading: '3. Weather & Market Price Estimates',
        body: 'Weather forecasts rely on third-party meteorological models and are not guaranteed. Market price predictions are statistical trend estimates, not actual mandi auction commitments.',
      ),
      LegalSection(
        heading: '4. Local Conditions & No Outcome Guarantee',
        body: 'Agricultural decisions must account for local soil, microclimate, and guidance from certified agronomists or Krishi Vigyan Kendra (KVK). AgriSora does not guarantee crop yield, profit, or disease treatment outcomes.',
      ),
    ];
  }

  static List<LegalSection> _guidelinesSections(String lang) {
    if (lang == 'mr') {
      return const [
        LegalSection(
          heading: '१. अचूक नोंदणी माहिती',
          body: 'नेहमी तुमचे खरे नाव, वैध ईमेल, मोबाईल नंबर आणि अचूक गाव/तालुका प्रविष्ट करा.',
        ),
        LegalSection(
          heading: '२. खऱ्या पिकांचे स्पष्ट फोटो',
          body: 'रोग निदानासाठी फक्त प्रत्यक्ष पिकाच्या पानाचा स्पष्ट व प्रकाशात घेतलेला फोटो अपलोड करा.',
        ),
        LegalSection(
          heading: '३. AI व बाजारपेठेचा जबाबदार वापर',
          body: 'AI सेवांचा दुरुपयोग करू नका, आक्षेपार्ह मजकूर किंवा बनावट बाजारपेठ जाहिराती टाकू नका.',
        ),
        LegalSection(
          heading: '४. खाते सुरक्षा व आदरयुक्त संवाद',
          body: 'ईमेल OTP कधीही कोणाशी शेअर करू नका आणि इतर शेतकरी व खरेदीदारांशी आदरयुक्त व्यवहार ठेवा.',
        ),
      ];
    }
    if (lang == 'hi') {
      return const [
        LegalSection(
          heading: '1. सही पंजीकरण विवरण',
          body: 'हमेशा अपना वास्तविक नाम, मान्य मोबाइल नंबर और सही गाँव/तहसील विवरण दर्ज करें।',
        ),
        LegalSection(
          heading: '2. वास्तविक फसल की तस्वीरें',
          body: 'रोग जांच के लिए केवल असली फसल की पत्ती की साफ और स्पष्ट तस्वीर अपलोड करें।',
        ),
        LegalSection(
          heading: '3. AI और बाज़ार का जिम्मेदार उपयोग',
          body: 'AI सेवाओं का दुरुपयोग न करें, न ही हानिकारक सामग्री या धोखाधड़ी वाली बाज़ार लिस्टिंग डालें।',
        ),
        LegalSection(
          heading: '4. खाता सुरक्षा और सम्मानजनक व्यवहार',
          body: 'अपना OTP कभी साझा न करें और अन्य किसानों व खरीदारों के साथ सम्मानजनक व्यवहार रखें।',
        ),
      ];
    }
    return const [
      LegalSection(
        heading: '1. Accurate Registration Details',
        body: 'Always provide accurate identity, mobile, and village/taluka details so advisories remain reliable.',
      ),
      LegalSection(
        heading: '2. Upload Genuine Crop Images',
        body: 'Upload clear, well-lit photos of real crop leaves rather than screenshots, drawings, or unrelated photos.',
      ),
      LegalSection(
        heading: '3. Do Not Misuse AI Services',
        body: 'Avoid automated flooding, prompt abuse, or uploading harmful, offensive, or unlawful content.',
      ),
      LegalSection(
        heading: '4. Account Security & Respectful Marketplace Conduct',
        body: 'Protect your Email OTP codes, respect fellow farmers and buyers, and avoid deceptive or fraudulent marketplace listings.',
      ),
    ];
  }
}
