class UserModel {
  final String uid;
  final String email;
  final String name;
  final String? mobile;
  final String role; // 'farmer' or 'admin'
  final String status; // 'active' or 'disabled'
  final String? village;
  final String? district;
  final String state;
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
    this.district,
    this.state = 'Maharashtra',
    this.photoUrl,
    this.createdAt,
  });

  bool get isFarmer => role.toLowerCase() == 'farmer';
  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isActive => status.toLowerCase() == 'active';
  bool get isDisabled => status.toLowerCase() == 'disabled';

  factory UserModel.fromMap(Map<String, dynamic> map, {String? fallbackUid}) {
    return UserModel(
      uid: map['uid'] as String? ?? fallbackUid ?? '',
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? map['full_name'] as String? ?? 'User',
      mobile: map['mobile'] as String? ?? map['mobile_number'] as String?,
      role: map['role'] as String? ?? 'farmer',
      status: map['status'] as String? ?? 'active',
      village: map['village'] as String?,
      district: map['district'] as String?,
      state: map['state'] as String? ?? 'Maharashtra',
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
      if (district != null) 'district': district,
      'state': state,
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
    String? district,
    String? state,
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
      district: district ?? this.district,
      state: state ?? this.state,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
