import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

class AuthService {
  final FirebaseService _firebase = FirebaseService();

  FirebaseService get firebase => _firebase;

  /// Farmer Registration
  /// 1. Registers in Firebase Auth (Email/Password)
  /// 2. Obtains Firebase ID token
  /// 3. Registers profile via Flask POST /api/auth/register
  /// 4. Backend enforces role='farmer' and status='active'
  Future<UserModel> registerFarmer({
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
    String? village,
    String? district,
    String? state,
  }) async {
    try {
      final cred = await _firebase.registerWithEmailAndPassword(
        email: email,
        password: password,
        displayName: fullName,
      );

      final user = cred.user;
      if (user == null) {
        throw ApiException('Registration failed. Could not create Firebase credentials.');
      }

      final idToken = await user.getIdToken();
      if (idToken != null) {
        await TokenStorage.write(idToken);
      }

      // Call Flask backend to verify token and store profile in Firestore.
      // If backend registration fails, roll back the new Firebase Auth account
      // so the user isn't stuck with 'email-already-in-use' on retry.
      final Map<String, dynamic> response;
      try {
        response = await ApiClient.post('/api/auth/register', {
          'name': fullName.trim(),
          'email': email.trim().toLowerCase(),
          'mobile': mobileNumber.trim(),
          'village': village?.trim() ?? '',
          'district': district?.trim() ?? '',
          'state': (state == null || state.trim().isEmpty) ? 'Maharashtra' : state.trim(),
        });
      } catch (backendError) {
        try {
          await user.delete();
        } catch (rollbackErr) {
          debugPrint('[AuthService] Rollback delete warning: $rollbackErr');
        }
        await TokenStorage.clear();
        rethrow;
      }

      final userData = response['data']?['user'] as Map<String, dynamic>?;
      if (userData != null) {
        return UserModel.fromMap(userData, fallbackUid: user.uid);
      }

      return UserModel(
        uid: user.uid,
        email: email,
        name: fullName,
        mobile: mobileNumber,
        role: 'farmer',
        status: 'active',
        village: village,
        district: district,
        state: state ?? 'Maharashtra',
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Firebase register error: ${e.code} - ${e.message}');
      throw ApiException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Registration error: $e');
    }
  }

  /// Farmer Login
  /// 1. Authenticates through Firebase Auth
  /// 2. Obtains Firebase ID token and stores it
  /// 3. Verifies token with Flask GET /api/auth/profile
  /// 4. Verifies role is 'farmer' and status is 'active'
  Future<UserModel> loginFarmer({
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
        throw ApiException('Authentication failed. No user returned.');
      }

      final idToken = await user.getIdToken();
      if (idToken != null) {
        await TokenStorage.write(idToken);
      }

      // Verify token with Flask backend and retrieve Firestore profile
      final Map<String, dynamic> response;
      try {
        response = await ApiClient.get('/api/auth/profile');
      } on ApiException catch (e) {
        if (e.statusCode == 401 || e.statusCode == 403) {
          await logout();
        }
        rethrow;
      }
      final userData = response['data']?['user'] as Map<String, dynamic>?;
      if (userData == null) {
        throw ApiException('Account profile could not be retrieved from the server.');
      }

      final profile = UserModel.fromMap(userData, fallbackUid: user.uid);

      if (profile.isDisabled) {
        await logout();
        throw ApiException('Your account has been deactivated. Please contact the administrator.', 403);
      }

      if (!profile.isFarmer) {
        await logout();
        if (profile.role == 'pending') {
          throw ApiException('Account profile was not completed. Please register your account again.', 403);
        }
        throw ApiException('This account is registered with role "${profile.role}". Please use the Admin Portal.', 403);
      }

      return profile;
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Firebase login error: ${e.code} - ${e.message}');
      throw ApiException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Sign-in failed: $e');
    }
  }

  /// Administrator Login
  /// 1. Authenticates through Firebase Auth
  /// 2. Obtains Firebase ID token
  /// 3. Verifies admin custom claim on Flask GET /api/auth/admin/verify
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

      // Force refresh token to ensure newest custom claims (admin: true) are present
      final idToken = await user.getIdToken(true);
      if (idToken != null) {
        await TokenStorage.write(idToken);
      }

      // Verify on Flask backend that admin custom claims are valid
      final verifyRes = await ApiClient.get('/api/auth/admin/verify');
      if (verifyRes['data']?['admin'] != true) {
        await logout();
        throw ApiException('Access Denied. You do not possess administrator privileges.', 403);
      }

      // Fetch full profile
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

  /// Sends password reset email via Firebase Authentication
  Future<void> sendPasswordReset(String email) async {
    try {
      await _firebase.sendPasswordResetEmail(email);
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Password reset notice: ${e.code}');
      // Security: Do not reveal whether an email address belongs to an existing account
      if (e.code == 'user-not-found') {
        return;
      }
      throw ApiException(_mapFirebaseAuthError(e));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Could not send password reset email: $e');
    }
  }

  /// Retrieves the current active user profile
  Future<UserModel?> getCurrentUser() async {
    final user = _firebase.currentUser;
    if (user == null) {
      await TokenStorage.clear();
      return null;
    }

    try {
      final idToken = await user.getIdToken();
      if (idToken != null) {
        await TokenStorage.write(idToken);
      }

      final response = await ApiClient.get('/api/auth/profile');
      final userData = response['data']?['user'] as Map<String, dynamic>?;
      if (userData != null) {
        return UserModel.fromMap(userData, fallbackUid: user.uid);
      }

      // Fallback directly to Firestore if backend is offline
      final localProfile = await _firebase.getUserProfile(user.uid);
      return localProfile;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await logout();
        return null;
      }
      // Return local cached user if network temporarily failed
      return await _firebase.getUserProfile(user.uid);
    } catch (e) {
      return await _firebase.getUserProfile(user.uid);
    }
  }

  /// Updates authenticated user's editable profile fields
  Future<UserModel> updateProfile({
    required String name,
    required String mobile,
    String? village,
    String? district,
    String? state,
  }) async {
    final response = await ApiClient.patch('/api/auth/profile', {
      'name': name.trim(),
      'mobile': mobile.trim(),
      'village': village?.trim() ?? '',
      'district': district?.trim() ?? '',
      'state': (state == null || state.trim().isEmpty) ? 'Maharashtra' : state.trim(),
    });
    final userData = response['data']?['user'] as Map<String, dynamic>?;
    if (userData == null) {
      throw ApiException('Updated profile could not be parsed.');
    }
    return UserModel.fromMap(userData, fallbackUid: _firebase.currentUser?.uid ?? '');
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
