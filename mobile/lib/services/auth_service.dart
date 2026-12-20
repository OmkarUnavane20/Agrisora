import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

class OtpSendResult {
  final String email;
  final int expiresInSeconds;
  final int resendCooldownSeconds;
  final String deliveryChannel;
  final String? serverMessage;

  const OtpSendResult({
    required this.email,
    required this.expiresInSeconds,
    required this.resendCooldownSeconds,
    this.deliveryChannel = 'smtp',
    this.serverMessage,
  });

  bool get isDevConsoleMode => deliveryChannel == 'dev_log';
}

class ConsentStatus {
  final bool hasValidConsent;
  final bool needsRenewal;
  final String requiredTermsVersion;
  final String requiredPrivacyPolicyVersion;
  final String? acceptedTermsVersion;
  final String? acceptedPrivacyPolicyVersion;

  const ConsentStatus({
    required this.hasValidConsent,
    required this.needsRenewal,
    required this.requiredTermsVersion,
    required this.requiredPrivacyPolicyVersion,
    this.acceptedTermsVersion,
    this.acceptedPrivacyPolicyVersion,
  });

  factory ConsentStatus.fromMap(Map<String, dynamic> map) {
    return ConsentStatus(
      hasValidConsent: map['hasValidConsent'] as bool? ?? false,
      needsRenewal: map['needsRenewal'] as bool? ?? false,
      requiredTermsVersion: map['requiredTermsVersion']?.toString() ?? '1.0',
      requiredPrivacyPolicyVersion: map['requiredPrivacyPolicyVersion']?.toString() ?? '1.0',
      acceptedTermsVersion: map['acceptedTermsVersion']?.toString(),
      acceptedPrivacyPolicyVersion: map['acceptedPrivacyPolicyVersion']?.toString(),
    );
  }
}

class OtpVerifyResult {
  final String uid;
  final String email;
  final String sessionToken;
  final String? firebaseCustomToken;
  final bool isNewUser;
  final bool registrationCompleted;
  final ConsentStatus? consentStatus;
  final UserModel? user;

  const OtpVerifyResult({
    required this.uid,
    required this.email,
    required this.sessionToken,
    this.firebaseCustomToken,
    required this.isNewUser,
    required this.registrationCompleted,
    this.consentStatus,
    this.user,
  });
}

class ProfileSessionSnapshot {
  final UserModel user;
  final ConsentStatus? consentStatus;

  const ProfileSessionSnapshot({
    required this.user,
    this.consentStatus,
  });
}

class AuthService {
  final FirebaseService _firebase = FirebaseService();

  FirebaseService get firebase => _firebase;

  /// Sends a 6-digit passwordless login/registration OTP to the farmer's email.
  Future<OtpSendResult> sendFarmerEmailOtp({
    required String email,
    String lang = 'en',
  }) async {
    final response = await ApiClient.post('/api/auth/otp/send', {
      'email': email.trim().toLowerCase(),
      'lang': lang,
    });
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return OtpSendResult(
      email: data['email'] as String? ?? email.trim().toLowerCase(),
      expiresInSeconds: (data['expires_in_seconds'] as num?)?.toInt() ?? 300,
      resendCooldownSeconds: (data['resend_cooldown_seconds'] as num?)?.toInt() ?? 60,
      deliveryChannel: data['delivery_channel'] as String? ?? 'smtp',
      serverMessage: response['message'] as String?,
    );
  }

  /// Verifies the 6-digit OTP and stores the authenticated session token securely.
  Future<OtpVerifyResult> verifyFarmerEmailOtp({
    required String email,
    required String otp,
    String lang = 'en',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final response = await ApiClient.post('/api/auth/otp/verify', {
      'email': normalizedEmail,
      'otp': otp.trim(),
      'lang': lang,
    });

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final uid = data['uid'] as String? ?? '';
    final sessionToken = data['session_token'] as String? ?? '';
    final customToken = data['firebase_custom_token'] as String?;

    if (sessionToken.isNotEmpty) {
      await TokenStorage.write(sessionToken);
    }

    // Ensure any previous stale FirebaseAuth session does not mask the newly verified user
    if (_firebase.isAvailable) {
      final previousFbUser = _firebase.currentUser;
      if (previousFbUser != null && previousFbUser.uid != uid) {
        try {
          await _firebase.signOut();
        } catch (_) {}
      }

      if (customToken != null && customToken.isNotEmpty) {
        try {
          final cred = await _firebase.signInWithCustomToken(customToken);
          final fbToken = await cred.user?.getIdToken();
          if (fbToken != null && fbToken.isNotEmpty) {
            await TokenStorage.write(fbToken);
          }
        } catch (e) {
          debugPrint('[AuthService] Firebase custom token sign-in fallback to session JWT: $e');
        }
      }
    }

    final userMap = data['user'] as Map<String, dynamic>?;
    final profile = userMap != null ? UserModel.fromMap(userMap, fallbackUid: uid) : null;
    final registrationCompleted = data['registration_completed'] as bool? ??
        (profile?.isRegistrationComplete ?? false);
    final consentMap = data['consent'] as Map<String, dynamic>?;
    final consentStatus = consentMap != null ? ConsentStatus.fromMap(consentMap) : null;

    return OtpVerifyResult(
      uid: uid,
      email: data['email'] as String? ?? normalizedEmail,
      sessionToken: sessionToken,
      firebaseCustomToken: customToken,
      isNewUser: data['is_new_user'] as bool? ?? (profile == null),
      registrationCompleted: registrationCompleted,
      consentStatus: consentStatus,
      user: profile,
    );
  }

  /// Completes a newly verified farmer's profile in the backend database & Firestore.
  Future<UserModel> completeFarmerProfile({
    required String fullName,
    required String mobileNumber,
    required String state,
    required String district,
    required String taluka,
    required String village,
    double? farmAreaAcres,
  }) async {
    final response = await ApiClient.post('/api/auth/complete-profile', {
      'name': fullName.trim(),
      'mobile': mobileNumber.trim(),
      'state': state.trim(),
      'district': district.trim(),
      'taluka': taluka.trim(),
      'village': village.trim(),
      if (farmAreaAcres != null) 'farm_area_acres': farmAreaAcres,
    });

    final userData = response['data']?['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw ApiException('Could not save farmer profile on the server.');
    }

    final profile = UserModel.fromMap(
      userData,
      fallbackUid: _firebase.currentUser?.uid ?? '',
    );
    await _firebase.saveUserProfile(profile);
    return profile;
  }

  /// Fetches active legal policy metadata and versions.
  Future<Map<String, dynamic>> fetchActiveLegalPolicies() async {
    final response = await ApiClient.get('/api/legal/policies');
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Fetches authenticated farmer's consent validity status against active policy versions.
  Future<ConsentStatus> fetchConsentStatus() async {
    final response = await ApiClient.get('/api/legal/consent/status');
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return ConsentStatus.fromMap(data);
  }

  /// Records explicit Terms & Privacy consent (append-only on backend & Firestore).
  Future<ProfileSessionSnapshot> submitFarmerConsent({
    required bool termsAccepted,
    required bool privacyAccepted,
    required String termsVersion,
    required String privacyPolicyVersion,
  }) async {
    final response = await ApiClient.post('/api/legal/consent', {
      'termsAccepted': termsAccepted,
      'privacyAccepted': privacyAccepted,
      'termsVersion': termsVersion,
      'privacyPolicyVersion': privacyPolicyVersion,
    });

    final data = response['data'] as Map<String, dynamic>? ?? {};
    final userData = data['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw ApiException('Updated user profile could not be loaded.');
    }
    final consentMap = data['consentStatus'] as Map<String, dynamic>?;
    return ProfileSessionSnapshot(
      user: UserModel.fromMap(userData, fallbackUid: _firebase.currentUser?.uid ?? ''),
      consentStatus: consentMap != null ? ConsentStatus.fromMap(consentMap) : null,
    );
  }

  /// Submits a formal DPDP Act personal data deletion request.
  Future<void> submitDataDeletionRequest({String reason = ''}) async {
    await ApiClient.post('/api/auth/data-deletion-request', {
      'reason': reason.trim(),
    });
  }

  /// Sends a 6-digit OTP to reauthenticate before permanent account deletion.
  Future<OtpSendResult> sendAccountDeletionOtp({String lang = 'en'}) async {
    final response = await ApiClient.post('/api/auth/account/delete/send-otp', {
      'lang': lang,
    });
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return OtpSendResult(
      email: data['email'] as String? ?? '',
      expiresInSeconds: (data['expires_in_seconds'] as num?)?.toInt() ?? 300,
      resendCooldownSeconds: (data['resend_cooldown_seconds'] as num?)?.toInt() ?? 60,
    );
  }

  /// Permanently deletes the authenticated farmer account after OTP verification.
  Future<void> deleteFarmerAccount({
    required String otp,
    String lang = 'en',
  }) async {
    await ApiClient.post('/api/auth/account/delete', {
      'otp': otp.trim(),
      'lang': lang,
    });
    await logout();
  }

  /// Resolves village, taluka, district, and state from GPS coordinates.
  Future<Map<String, dynamic>> reverseGeocodeLocation({
    required double lat,
    required double lon,
    String lang = 'en',
  }) async {
    final response = await ApiClient.get(
      '/api/location/reverse',
      queryParams: {
        'lat': lat.toStringAsFixed(5),
        'lon': lon.toStringAsFixed(5),
        'lang': lang,
      },
    );
    return response['data'] as Map<String, dynamic>? ?? {};
  }

  /// Administrator Login (Preserved untouched for Admin Portal)
  Future<UserModel> loginAdmin({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _firebase.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = cred.user;
      if (user == null) {
        throw ApiException('Admin authentication failed.');
      }

      final idToken = await user.getIdToken(true);
      if (idToken != null) {
        await TokenStorage.write(idToken);
      }

      final verifyRes = await ApiClient.get('/api/auth/admin/verify');
      if (verifyRes['data']?['admin'] != true) {
        await logout();
        throw ApiException('Access Denied. You do not possess administrator privileges.', 403);
      }

      final profileRes = await ApiClient.get('/api/auth/profile');
      final userData = profileRes['data']?['user'] as Map<String, dynamic>?;

      final profile = userData != null
          ? UserModel.fromMap(userData, fallbackUid: user.uid)
          : UserModel(
              uid: user.uid,
              email: email,
              name: user.displayName ?? 'Administrator',
              role: 'admin',
              status: 'active',
            );

      if (profile.isDisabled) {
        await logout();
        throw ApiException('Administrator account is deactivated.', 403);
      }

      return profile;
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Firebase admin login error: ${e.code} - ${e.message}');
      throw ApiException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Admin sign-in error: $e');
    }
  }

  /// Sends password reset email via Firebase Authentication (used by Admin Portal)
  Future<void> sendPasswordReset(String email) async {
    try {
      await _firebase.sendPasswordResetEmail(email);
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Password reset notice: ${e.code}');
      if (e.code == 'user-not-found') {
        return;
      }
      throw ApiException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Could not send password reset email: $e');
    }
  }

  /// Retrieves active user profile and consent status from backend/Firebase/TokenStorage
  Future<ProfileSessionSnapshot?> getCurrentSession() async {
    final fbUser = _firebase.currentUser;
    if (fbUser != null) {
      try {
        final idToken = await fbUser.getIdToken();
        if (idToken != null && idToken.isNotEmpty) {
          await TokenStorage.write(idToken);
        }
      } catch (e) {
        debugPrint('[AuthService] Could not refresh Firebase token: $e');
      }
    }

    final storedToken = await TokenStorage.read();
    if (fbUser == null && (storedToken == null || storedToken.isEmpty)) {
      return null;
    }

    try {
      final response = await ApiClient.get('/api/auth/profile');
      final data = response['data'] as Map<String, dynamic>?;
      final userData = data?['user'] as Map<String, dynamic>?;
      final consentData = data?['consent'] as Map<String, dynamic>?;
      if (userData != null) {
        return ProfileSessionSnapshot(
          user: UserModel.fromMap(userData, fallbackUid: fbUser?.uid ?? ''),
          consentStatus: consentData != null ? ConsentStatus.fromMap(consentData) : null,
        );
      }

      if (fbUser != null) {
        final local = await _firebase.getUserProfile(fbUser.uid);
        if (local != null) return ProfileSessionSnapshot(user: local);
      }
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await logout();
        return null;
      }
      if (fbUser != null) {
        final local = await _firebase.getUserProfile(fbUser.uid);
        if (local != null) return ProfileSessionSnapshot(user: local);
      }
      rethrow;
    } catch (e) {
      if (fbUser != null) {
        final local = await _firebase.getUserProfile(fbUser.uid);
        if (local != null) return ProfileSessionSnapshot(user: local);
      }
      return null;
    }
  }

  /// Backward-compatible helper returning only UserModel
  Future<UserModel?> getCurrentUser() async {
    final snap = await getCurrentSession();
    return snap?.user;
  }

  /// Updates authenticated user's editable profile fields
  Future<UserModel> updateProfile({
    required String name,
    required String mobile,
    String? village,
    String? taluka,
    String? district,
    String? state,
    double? farmAreaAcres,
  }) async {
    final response = await ApiClient.patch('/api/auth/profile', {
      'name': name.trim(),
      'mobile': mobile.trim(),
      'village': village?.trim() ?? '',
      if (taluka != null) 'taluka': taluka.trim(),
      'district': district?.trim() ?? '',
      'state': (state == null || state.trim().isEmpty) ? 'Maharashtra' : state.trim(),
      if (farmAreaAcres != null) 'farm_area_acres': farmAreaAcres,
    });
    final userData = response['data']?['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw ApiException('Updated profile could not be parsed.');
    }
    final updated = UserModel.fromMap(
      userData,
      fallbackUid: _firebase.currentUser?.uid ?? '',
    );
    await _firebase.saveUserProfile(updated);
    return updated;
  }

  /// Uploads and updates the authenticated user's profile photo
  Future<UserModel> uploadProfilePhoto(File imageFile) async {
    final response = await ApiClient.postMultipart('/api/auth/profile/photo', 'image', imageFile);
    final userData = response['data']?['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw ApiException('Updated profile could not be parsed.');
    }
    return UserModel.fromMap(userData, fallbackUid: _firebase.currentUser?.uid ?? '');
  }

  /// Logout from Firebase & clear secure storage
  Future<void> logout() async {
    try {
      await _firebase.signOut();
    } catch (e) {
      debugPrint('[AuthService] Firebase signOut notice: $e');
    }
    await TokenStorage.clear();
  }

  // ===================================================================
  // Admin Operations
  // ===================================================================

  Future<List<UserModel>> fetchFarmers({int limit = 100}) async {
    final response = await ApiClient.get('/api/admin/farmers', queryParams: {'limit': limit.toString()});
    final list = response['data']?['farmers'] as List<dynamic>? ?? [];
    return list.map((item) => UserModel.fromMap(item as Map<String, dynamic>)).toList();
  }

  Future<void> updateFarmerStatus(String uid, String status) async {
    await ApiClient.patch('/api/admin/farmers/$uid/status', {'status': status});
  }

  Future<Map<String, int>> fetchAdminMetrics() async {
    final response = await ApiClient.get('/api/admin/metrics');
    final data = response['data'] as Map<String, dynamic>? ?? {};
    return {
      'total_farmers': data['total_farmers'] as int? ?? 0,
      'active_farmers': data['active_farmers'] as int? ?? 0,
      'disabled_farmers': data['disabled_farmers'] as int? ?? 0,
    };
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    final msg = e.message ?? '';
    if (msg.contains('CONFIGURATION_NOT_FOUND')) {
      return 'Firebase Authentication is not enabled yet. In Firebase Console (agrosmart-1d7b1), open Build -> Authentication -> click "Get started" and enable Email/Password.';
    }
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email address or password.';
      case 'email-already-in-use':
        return 'An account with this email address already exists.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Please use at least 8 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact support.';
      case 'operation-not-allowed':
        return 'Email/Password sign-in is disabled in Firebase Console. Enable it under Authentication -> Sign-in method.';
      case 'invalid-api-key':
        return 'Firebase API key is invalid. Check google-services.json and rebuild the app.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'network-request-failed':
        return 'Network connection failed. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication failed. Please verify credentials.';
    }
  }
}
