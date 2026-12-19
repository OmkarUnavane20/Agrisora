import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/api_client.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  initial,
  authenticating,
  authenticated,
  needsProfileCompletion,
  needsConsent,
  unauthenticated,
  accountDisabled,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  StreamSubscription<User?>? _authSubscription;

  UserModel? _currentUser;
  ConsentStatus? _consentStatus;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;
  String? _errorCode;
  int? _retryAfterSeconds;
  String? _pendingEmail;
  String? _pendingUid;
  bool _isManualAuthFlow = false;

  UserModel? get currentUser => _currentUser;
  ConsentStatus? get consentStatus => _consentStatus;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;
  int? get retryAfterSeconds => _retryAfterSeconds;
  String? get pendingEmail => _pendingEmail;
  String? get pendingUid => _pendingUid;

  bool get isAuthenticated => _status == AuthStatus.authenticated && _currentUser != null;
  bool get isFarmer => _currentUser?.isFarmer ?? false;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isAccountDisabled => _status == AuthStatus.accountDisabled || (_currentUser?.isDisabled ?? false);

  AuthProvider({AuthService? authService}) : _authService = authService ?? AuthService() {
    _initAuthStateListener();
  }

  void _initAuthStateListener() {
    if (!_authService.firebase.isAvailable) {
      unawaited(checkCurrentUser());
      return;
    }
    _authSubscription = _authService.firebase.authStateChanges.listen((User? user) async {
      if (_isManualAuthFlow) return;
      await checkCurrentUser();
    });
  }

  bool _hasValidConsent(UserModel profile, ConsentStatus? serverConsent) {
    if (profile.isAdmin) return true;
    if (serverConsent != null) return serverConsent.hasValidConsent;
    return profile.hasAcceptedMandatoryPolicies;
  }

  /// Restores and verifies current user session + active legal consent compliance
  Future<void> checkCurrentUser() async {
    try {
      final session = await _authService.getCurrentSession();
      final profile = session?.user;
      if (profile == null) {
        _currentUser = null;
        _consentStatus = null;
        _pendingEmail = null;
        _pendingUid = null;
        _status = AuthStatus.unauthenticated;
      } else if (profile.isDisabled) {
        _currentUser = profile;
        _consentStatus = session?.consentStatus;
        _status = AuthStatus.accountDisabled;
      } else if (profile.isAdmin) {
        _currentUser = profile;
        _consentStatus = null;
        _status = AuthStatus.authenticated;
      } else if (profile.role == 'pending' || (profile.isFarmer && !profile.isRegistrationComplete)) {
        _currentUser = profile.role == 'pending' ? null : profile;
        _consentStatus = session?.consentStatus;
        _pendingEmail = profile.email;
        _pendingUid = profile.uid;
        _status = AuthStatus.needsProfileCompletion;
      } else if (profile.isFarmer) {
        _currentUser = profile;
        _consentStatus = session?.consentStatus;
        _pendingEmail = null;
        _pendingUid = null;
        _status = _hasValidConsent(profile, session?.consentStatus)
            ? AuthStatus.authenticated
            : AuthStatus.needsConsent;
      } else {
        _currentUser = null;
        _consentStatus = null;
        _status = AuthStatus.unauthenticated;
      }
    } catch (e) {
      debugPrint('[AuthProvider] checkCurrentUser error: $e');
      if (e is ApiException && (e.statusCode == 401 || e.statusCode == 403)) {
        _currentUser = null;
        _consentStatus = null;
        _status = AuthStatus.unauthenticated;
      } else if (_currentUser == null) {
        _status = AuthStatus.unauthenticated;
      }
    } finally {
      notifyListeners();
    }
  }

  /// Sends a 6-digit login/registration OTP to the farmer's email
  Future<OtpSendResult?> sendFarmerOtp({
    required String email,
    String lang = 'en',
  }) async {
    _errorMessage = null;
    _errorCode = null;
    _retryAfterSeconds = null;

    try {
      final res = await _authService.sendFarmerEmailOtp(email: email, lang: lang);
      _pendingEmail = res.email;
      notifyListeners();
      return res;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      _retryAfterSeconds = (e.data?['retry_after_seconds'] as num?)?.toInt();
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Verifies 6-digit OTP; routes existing completed farmers to Consent check / Dashboard,
  /// and new or incomplete farmers to Complete Profile -> Consent -> Dashboard.
  Future<OtpVerifyResult?> verifyFarmerOtp({
    required String email,
    required String otp,
    String lang = 'en',
  }) async {
    _isManualAuthFlow = true;
    _errorMessage = null;
    _errorCode = null;
    _retryAfterSeconds = null;

    try {
      final result = await _authService.verifyFarmerEmailOtp(
        email: email,
        otp: otp,
        lang: lang,
      );

      final user = result.user;
      if (user != null && user.isDisabled) {
        await _authService.logout();
        _currentUser = user;
        _status = AuthStatus.accountDisabled;
        notifyListeners();
        return null;
      }

      _consentStatus = result.consentStatus;

      if (result.registrationCompleted && user != null && user.isFarmer) {
        _currentUser = user;
        _pendingEmail = null;
        _pendingUid = null;
        _status = _hasValidConsent(user, result.consentStatus)
            ? AuthStatus.authenticated
            : AuthStatus.needsConsent;
      } else {
        _currentUser = user;
        _pendingEmail = result.email;
        _pendingUid = result.uid;
        _status = AuthStatus.needsProfileCompletion;
      }
      notifyListeners();
      return result;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      if (e.code == 'account_forbidden' || e.message.toLowerCase().contains('deactivated')) {
        _status = AuthStatus.accountDisabled;
      }
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Completes profile setup, then enforces mandatory legal consent if not yet valid
  Future<bool> completeFarmerProfile({
    required String fullName,
    required String mobileNumber,
    required String state,
    required String district,
    required String taluka,
    required String village,
    double? farmAreaAcres,
  }) async {
    _isManualAuthFlow = true;
    _errorMessage = null;
    _errorCode = null;

    try {
      final profile = await _authService.completeFarmerProfile(
        fullName: fullName,
        mobileNumber: mobileNumber,
        state: state,
        district: district,
        taluka: taluka,
        village: village,
        farmAreaAcres: farmAreaAcres,
      );
      ConsentStatus? latestConsent = _consentStatus;
      try {
        latestConsent = await _authService.fetchConsentStatus();
      } catch (_) {}

      _currentUser = profile;
      _consentStatus = latestConsent;
      _pendingEmail = null;
      _pendingUid = null;
      _status = _hasValidConsent(profile, latestConsent)
          ? AuthStatus.authenticated
          : AuthStatus.needsConsent;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
      _errorMessage = e.message;
      _errorCode = e.code;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Fetches active policy metadata keyed by policyId for policy viewer & consent screen
  Future<Map<String, dynamic>> loadActivePoliciesPayload() async {
    return await _authService.fetchActiveLegalPolicies();
  }

  /// Records mandatory Terms & Privacy consent and unlocks the Farmer Dashboard
  Future<bool> acceptLegalConsent({
    required bool termsAccepted,
    required bool privacyAccepted,
    String? termsVersion,
    String? privacyPolicyVersion,
  }) async {
    _isManualAuthFlow = true;
    _errorMessage = null;
    _errorCode = null;

    try {
      final reqTerms = termsVersion ?? _consentStatus?.requiredTermsVersion ?? '1.0';
      final reqPrivacy = privacyPolicyVersion ?? _consentStatus?.requiredPrivacyPolicyVersion ?? '1.0';
      final snap = await _authService.submitFarmerConsent(
        termsAccepted: termsAccepted,
        privacyAccepted: privacyAccepted,
        termsVersion: reqTerms,
        privacyPolicyVersion: reqPrivacy,
      );
      _currentUser = snap.user;
      _consentStatus = snap.consentStatus;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
      _errorMessage = e.message;
      _errorCode = e.code;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Logs a DPDP Act data deletion request without blocking immediate usage
  Future<bool> requestDataDeletion({String reason = ''}) async {
    _errorMessage = null;
    try {
      await _authService.submitDataDeletionRequest(reason: reason);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Sends a fresh 6-digit OTP to reauthenticate before permanent account deletion
  Future<OtpSendResult?> sendAccountDeletionOtp({String lang = 'en'}) async {
    _errorMessage = null;
    _errorCode = null;
    _retryAfterSeconds = null;
    try {
      return await _authService.sendAccountDeletionOtp(lang: lang);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      _retryAfterSeconds = (e.data?['retry_after_seconds'] as num?)?.toInt();
      notifyListeners();
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Permanently deletes farmer account & personal data after OTP reauthentication
  Future<bool> deleteFarmerAccount({
    required String otp,
    String lang = 'en',
  }) async {
    _isManualAuthFlow = true;
    _errorMessage = null;
    _errorCode = null;
    try {
      await _authService.deleteFarmerAccount(otp: otp, lang: lang);
      _currentUser = null;
      _consentStatus = null;
      _pendingEmail = null;
      _pendingUid = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _errorCode = e.code;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Reverse-geocodes GPS coordinates for farmer profile completion
  Future<Map<String, dynamic>> reverseGeocodeLocation({
    required double lat,
    required double lon,
    String lang = 'en',
  }) async {
    return await _authService.reverseGeocodeLocation(lat: lat, lon: lon, lang: lang);
  }

  /// Administrator Sign In (preserved untouched)
  Future<bool> loginAdmin({required String email, required String password}) async {
    _isManualAuthFlow = true;
    _errorMessage = null;
    _errorCode = null;

    try {
      final admin = await _authService.loginAdmin(email: email, password: password);
      _currentUser = admin;
      _consentStatus = null;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      if (_errorMessage?.contains('deactivated') == true || _errorMessage?.contains('disabled') == true) {
        _status = AuthStatus.accountDisabled;
      } else {
        _status = AuthStatus.error;
      }
      notifyListeners();
      return false;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Update Farmer/User Profile
  Future<UserModel> updateProfile({
    required String name,
    required String mobile,
    String? village,
    String? taluka,
    String? district,
    String? state,
    double? farmAreaAcres,
  }) async {
    try {
      final updated = await _authService.updateProfile(
        name: name,
        mobile: mobile,
        village: village,
        taluka: taluka,
        district: district,
        state: state,
        farmAreaAcres: farmAreaAcres,
      );
      _currentUser = updated;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
      rethrow;
    }
  }

  /// Upload Profile Photo
  Future<UserModel> uploadProfilePhoto(File imageFile) async {
    try {
      final updated = await _authService.uploadProfilePhoto(imageFile);
      _currentUser = updated;
      notifyListeners();
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
      rethrow;
    }
  }

  /// Password Reset (used by Admin Portal)
  Future<void> sendPasswordReset(String email) async {
    await _authService.sendPasswordReset(email);
  }

  /// Logout
  Future<void> logout() async {
    _isManualAuthFlow = true;
    _status = AuthStatus.authenticating;
    notifyListeners();
    try {
      await _authService.logout();
      _currentUser = null;
      _consentStatus = null;
      _pendingEmail = null;
      _pendingUid = null;
      _errorMessage = null;
      _errorCode = null;
      _retryAfterSeconds = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    } finally {
      _isManualAuthFlow = false;
    }
  }

  void clearError() {
    _errorMessage = null;
    _errorCode = null;
    _retryAfterSeconds = null;
    if (_status == AuthStatus.error) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
