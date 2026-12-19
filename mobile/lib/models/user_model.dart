class UserModel {
  final String uid;
  final String email;
  final String name;
  final String? mobile;
  final String role; // 'farmer' or 'admin'
  final String status; // 'active' or 'disabled'
  final String? village;
  final String? taluka;
  final String? district;
  final String state;
  final double? farmAreaAcres;
  final bool registrationCompleted;
  final bool termsAccepted;
  final bool privacyAccepted;
  final String? termsVersion;
  final String? privacyPolicyVersion;
  final String? consentStatus;
  final String? consentAcceptedAt;
  final String? photoUrl;
  final String? createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.name,
    this.mobile,
    required this.role,
    this.status = 'active',
    this.village,
    this.taluka,
    this.district,
    this.state = 'Maharashtra',
    this.farmAreaAcres,
    this.registrationCompleted = true,
    this.termsAccepted = false,
    this.privacyAccepted = false,
    this.termsVersion,
    this.privacyPolicyVersion,
    this.consentStatus,
    this.consentAcceptedAt,
    this.photoUrl,
    this.createdAt,
  });

  bool get isFarmer => role.toLowerCase() == 'farmer';
  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isActive => status.toLowerCase() == 'active';
  bool get isDisabled => status.toLowerCase() == 'disabled';
  bool get isRegistrationComplete {
    if (isAdmin) return true;
    if (role.toLowerCase() == 'pending') return false;
    return registrationCompleted && name.trim().isNotEmpty && (mobile ?? '').trim().isNotEmpty;
  }
  bool get hasAcceptedMandatoryPolicies => termsAccepted && privacyAccepted;

  factory UserModel.fromMap(Map<String, dynamic> map, {String? fallbackUid}) {
    final role = (map['role'] as String? ?? 'farmer').toLowerCase();
    final rawName = map['name'] as String? ?? map['full_name'] as String? ?? 'User';
    final rawMobile = map['mobile'] as String? ?? map['mobile_number'] as String?;
    final rawCompleted = map['registration_completed'];
    final inferredCompleted = rawCompleted is bool
        ? rawCompleted
        : (role == 'admin' ||
            (role == 'farmer' &&
                rawName.trim().isNotEmpty &&
                rawName.trim().toLowerCase() != 'user' &&
                (rawMobile ?? '').trim().isNotEmpty));
    final rawArea = map['farm_area_acres'] ?? map['farmAreaAcres'];
    final parsedArea = rawArea is num
        ? rawArea.toDouble()
        : double.tryParse(rawArea?.toString() ?? '');

    return UserModel(
      uid: map['uid'] as String? ?? fallbackUid ?? '',
      email: map['email'] as String? ?? '',
      name: rawName,
      mobile: rawMobile,
      role: map['role'] as String? ?? 'farmer',
      status: map['status'] as String? ?? 'active',
      village: map['village'] as String?,
      taluka: map['taluka'] as String?,
      district: map['district'] as String?,
      state: map['state'] as String? ?? 'Maharashtra',
      farmAreaAcres: parsedArea,
      registrationCompleted: inferredCompleted,
      termsAccepted: map['termsAccepted'] as bool? ?? false,
      privacyAccepted: map['privacyAccepted'] as bool? ?? false,
      termsVersion: map['termsVersion'] as String?,
      privacyPolicyVersion: map['privacyPolicyVersion'] as String?,
      consentStatus: map['consentStatus'] as String?,
      consentAcceptedAt: map['consentAcceptedAt']?.toString(),
      photoUrl: map['photo_url'] as String? ?? map['photoUrl'] as String?,
      createdAt: map['createdAt']?.toString() ?? map['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      if (mobile != null) 'mobile': mobile,
      'role': role,
      'status': status,
      if (village != null) 'village': village,
      if (taluka != null) 'taluka': taluka,
      if (district != null) 'district': district,
      'state': state,
      if (farmAreaAcres != null) 'farm_area_acres': farmAreaAcres,
      'registration_completed': registrationCompleted,
      'termsAccepted': termsAccepted,
      'privacyAccepted': privacyAccepted,
      if (termsVersion != null) 'termsVersion': termsVersion,
      if (privacyPolicyVersion != null) 'privacyPolicyVersion': privacyPolicyVersion,
      if (consentStatus != null) 'consentStatus': consentStatus,
      if (consentAcceptedAt != null) 'consentAcceptedAt': consentAcceptedAt,
      if (photoUrl != null) 'photo_url': photoUrl,
      if (createdAt != null) 'createdAt': createdAt,
    };
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? mobile,
    String? role,
    String? status,
    String? village,
    String? taluka,
    String? district,
    String? state,
    double? farmAreaAcres,
    bool? registrationCompleted,
    bool? termsAccepted,
    bool? privacyAccepted,
    String? termsVersion,
    String? privacyPolicyVersion,
    String? consentStatus,
    String? consentAcceptedAt,
    String? photoUrl,
    String? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      role: role ?? this.role,
      status: status ?? this.status,
      village: village ?? this.village,
      taluka: taluka ?? this.taluka,
      district: district ?? this.district,
      state: state ?? this.state,
      farmAreaAcres: farmAreaAcres ?? this.farmAreaAcres,
      registrationCompleted: registrationCompleted ?? this.registrationCompleted,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      privacyAccepted: privacyAccepted ?? this.privacyAccepted,
      termsVersion: termsVersion ?? this.termsVersion,
      privacyPolicyVersion: privacyPolicyVersion ?? this.privacyPolicyVersion,
      consentStatus: consentStatus ?? this.consentStatus,
      consentAcceptedAt: consentAcceptedAt ?? this.consentAcceptedAt,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
