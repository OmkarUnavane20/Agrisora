/// State -> District -> Taluka location directory for Indian agricultural regions,
/// with comprehensive Maharashtra coverage and manual fallback support.
class IndiaLocations {
  static const String manualOption = '__MANUAL__';

  static const Map<String, Map<String, List<String>>> hierarchy = {
    'Maharashtra': {
      'Ahilyanagar': [
        'Rahuri',
        'Sangamner',
        'Shrirampur',
        'Kopargaon',
        'Rahata',
        'Nevasa',
        'Shevgaon',
        'Pathardi',
        'Parner',
        'Shrigonda',
        'Karjat',
        'Jamkhed',
        'Akole',
        'Nagar',
      ],
      'Pune': [
        'Baramati',
        'Indapur',
        'Daund',
        'Shirur',
        'Junnar',
        'Ambegaon',
        'Khed',
        'Maval',
        'Mulshi',
        'Haveli',
        'Purandar',
        'Bhor',
        'Velhe',
        'Pune City',
      ],
      'Nashik': [
        'Niphad',
        'Sinnar',
        'Dindori',
        'Yeola',
        'Malegaon',
        'Baglan',
        'Kalwan',
        'Chandwad',
        'Nandgaon',
        'Igatpuri',
        'Trimbakeshwar',
        'Deola',
        'Peth',
        'Surgana',
        'Nashik',
      ],
      'Kolhapur': [
        'Karveer',
        'Hatkanangale',
        'Shirol',
        'Kagal',
        'Panhala',
        'Shahuwadi',
        'Gadhinglaj',
        'Chandgad',
        'Bhudargad',
        'Radhanagari',
        'Ajra',
        'Gaganbawada',
      ],
      'Satara': [
        'Satara',
        'Karad',
        'Phaltan',
        'Wai',
        'Koregaon',
        'Khatav',
        'Man',
        'Patan',
        'Jaoli',
        'Khandala',
        'Mahabaleshwar',
      ],
      'Sangli': [
        'Miraj',
        'Tasgaon',
        'Walwa',
        'Shirala',
        'Khanapur',
        'Atpadi',
        'Jat',
        'Kavathe Mahankal',
        'Palus',
        'Kadegaon',
      ],
      'Solapur': [
        'Barshi',
        'Pandharpur',
        'Malshiras',
        'Akkalkot',
        'Madha',
        'Karmala',
        'Mohol',
        'Sangola',
        'Mangalwedha',
        'Solapur North',
        'Solapur South',
      ],
      'Chhatrapati Sambhajinagar': [
        'Paithan',
        'Gangapur',
        'Vaijapur',
        'Kannad',
        'Sillod',
        'Phulambri',
        'Khuldabad',
        'Soegaon',
        'Aurangabad',
      ],
      'Jalgaon': [
        'Jalgaon',
        'Bhusawal',
        'Chalisgaon',
        'Chopda',
        'Jamner',
        'Pachora',
        'Raver',
        'Yawal',
        'Amalner',
        'Parola',
      ],
      'Nagpur': [
        'Nagpur Rural',
        'Kamptee',
        'Hingna',
        'Kalmeshwar',
        'Katol',
        'Narkhed',
        'Savner',
        'Ramtek',
        'Parseoni',
        'Umred',
      ],
      'Amravati': [
        'Amravati',
        'Achalpur',
        'Anjangaon Surji',
        'Chandur Bazar',
        'Daryapur',
        'Morshi',
        'Warud',
        'Tiwasa',
      ],
      'Latur': [
        'Latur',
        'Ausa',
        'Udgir',
        'Nilanga',
        'Ahmadpur',
        'Chakur',
        'Renapur',
      ],
      'Nanded': [
        'Nanded',
        'Bhokar',
        'Deglur',
        'Hadgaon',
        'Kinwat',
        'Loha',
        'Mukhed',
        'Kandhar',
      ],
      'Akola': ['Akola', 'Akot', 'Balapur', 'Murtijapur', 'Patur', 'Telhara'],
      'Beed': ['Beed', 'Ambajogai', 'Georai', 'Majalgaon', 'Parli', 'Patoda'],
      'Buldhana': ['Buldhana', 'Chikhli', 'Khamgaon', 'Malkapur', 'Mehkar', 'Shegaon'],
      'Dhule': ['Dhule', 'Sakri', 'Shirpur', 'Sindkheda'],
      'Jalna': ['Jalna', 'Ambad', 'Bhokardan', 'Partur', 'Ghansawangi'],
      'Parbhani': ['Parbhani', 'Gangakhed', 'Jintur', 'Pathri', 'Sailu'],
      'Yavatmal': ['Yavatmal', 'Darwha', 'Digras', 'Pusad', 'Umarkhed', 'Wani'],
      'Wardha': ['Wardha', 'Arvi', 'Deoli', 'Hinganghat', 'Samudrapur'],
    },
    'Karnataka': {
      'Belagavi': ['Belagavi', 'Athani', 'Bailhongal', 'Chikkodi', 'Gokak', 'Saundatti'],
      'Dharwad': ['Dharwad', 'Hubballi', 'Kalghatgi', 'Kundgol', 'Navalgund'],
      'Mysuru': ['Mysuru', 'Hunsur', 'Nanjangud', 'Periyapatna', 'T. Narasipura'],
      'Mandya': ['Mandya', 'Maddur', 'Malavalli', 'Pandavapura', 'Srirangapatna'],
      'Vijayapura': ['Vijayapura', 'Basavana Bagewadi', 'Indi', 'Muddebihal', 'Sindgi'],
    },
    'Madhya Pradesh': {
      'Indore': ['Indore', 'Depalpur', 'Mhow', 'Sanwer'],
      'Ujjain': ['Ujjain', 'Barnagar', 'Khachrod', 'Mahidpur', 'Nagda', 'Tarana'],
      'Sehore': ['Sehore', 'Ashta', 'Budhni', 'Ichhawar', 'Nasrullaganj'],
      'Jabalpur': ['Jabalpur', 'Patan', 'Sihora', 'Shahpura'],
    },
    'Gujarat': {
      'Anand': ['Anand', 'Borsad', 'Khambhat', 'Petlad', 'Umreth'],
      'Rajkot': ['Rajkot', 'Gondal', 'Jasdan', 'Jetpur', 'Dhoraji'],
      'Surat': ['Surat', 'Bardoli', 'Kamrej', 'Mandvi', 'Olpad'],
      'Banaskantha': ['Palanpur', 'Deesa', 'Dhanera', 'Tharad', 'Vadgam'],
    },
    'Uttar Pradesh': {
      'Lucknow': ['Lucknow', 'Bakshi Ka Talab', 'Malihabad', 'Mohanlalganj'],
      'Meerut': ['Meerut', 'Mawana', 'Sardhana'],
      'Varanasi': ['Varanasi', 'Pindra', 'Raja Talab'],
      'Agra': ['Agra', 'Etmadpur', 'Fatehabad', 'Kiraoli'],
    },
    'Punjab': {
      'Ludhiana': ['Ludhiana East', 'Ludhiana West', 'Jagraon', 'Khanna', 'Samrala'],
      'Amritsar': ['Amritsar', 'Ajnala', 'Baba Bakala', 'Majitha'],
      'Patiala': ['Patiala', 'Nabha', 'Rajpura', 'Samana'],
    },
    'Haryana': {
      'Karnal': ['Karnal', 'Assandh', 'Gharaunda', 'Indri', 'Nilokheri'],
      'Hisar': ['Hisar', 'Adampur', 'Barwala', 'Hansi', 'Narnaund'],
      'Kurukshetra': ['Thanesar', 'Ladwa', 'Pehowa', 'Shahabad'],
    },
    'Rajasthan': {
      'Jaipur': ['Jaipur', 'Amber', 'Chomu', 'Sanganer', 'Shahpura'],
      'Jodhpur': ['Jodhpur', 'Bilara', 'Luni', 'Osian', 'Phalodi'],
      'Udaipur': ['Udaipur', 'Girwa', 'Mavli', 'Salumber', 'Vallabhnagar'],
    },
    'Telangana': {
      'Warangal': ['Warangal', 'Hanamkonda', 'Narsampet', 'Wardhannapet'],
      'Nizamabad': ['Nizamabad', 'Armoor', 'Bodhan', 'Kamareddy'],
      'Karimnagar': ['Karimnagar', 'Huzurabad', 'Jagtial', 'Sircilla'],
    },
    'Andhra Pradesh': {
      'Guntur': ['Guntur', 'Mangalagiri', 'Tenali', 'Ponnur'],
      'Krishna': ['Machilipatnam', 'Gudivada', 'Vijayawada', 'Vuyyuru'],
      'Anantapur': ['Anantapur', 'Dharmavaram', 'Hindupur', 'Kadiri'],
    },
    'Tamil Nadu': {
      'Coimbatore': ['Coimbatore North', 'Coimbatore South', 'Pollachi', 'Mettupalayam'],
      'Thanjavur': ['Thanjavur', 'Kumbakonam', 'Orathanadu', 'Pattukkottai'],
      'Madurai': ['Madurai North', 'Madurai South', 'Melur', 'Usilampatti'],
    },
  };

  static const Map<String, String> districtAliases = {
    'ahmednagar': 'Ahilyanagar',
    'ahmadnagar': 'Ahilyanagar',
    'aurangabad': 'Chhatrapati Sambhajinagar',
    'sambhajinagar': 'Chhatrapati Sambhajinagar',
  };

  static List<String> get states => hierarchy.keys.toList();

  static List<String> districtsFor(String? state) {
    final normalized = matchState(state);
    if (normalized == null) return const [];
    return hierarchy[normalized]!.keys.toList();
  }

  static List<String> talukasFor(String? state, String? district) {
    final s = matchState(state);
    if (s == null) return const [];
    final d = matchDistrict(s, district);
    if (d == null) return const [];
    return hierarchy[s]![d] ?? const [];
  }

  static String? matchState(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final clean = input.trim().toLowerCase();
    for (final s in hierarchy.keys) {
      if (s.toLowerCase() == clean) return s;
    }
    return null;
  }

  static String? matchDistrict(String? state, String? input) {
    final s = matchState(state);
    if (s == null || input == null || input.trim().isEmpty) return null;
    final clean = input
        .trim()
        .toLowerCase()
        .replaceAll(' district', '')
        .trim();
    final aliased = districtAliases[clean] ?? clean;
    for (final d in hierarchy[s]!.keys) {
      if (d.toLowerCase() == aliased.toLowerCase() ||
          d.toLowerCase() == clean) {
        return d;
      }
    }
    return null;
  }

  static String? matchTaluka(String? state, String? district, String? input) {
    final list = talukasFor(state, district);
    if (list.isEmpty || input == null || input.trim().isEmpty) return null;
    final clean = input
        .trim()
        .toLowerCase()
        .replaceAll(' taluka', '')
        .replaceAll(' tehsil', '')
        .trim();
    for (final t in list) {
      if (t.toLowerCase() == clean) return t;
    }
    return null;
  }
}
