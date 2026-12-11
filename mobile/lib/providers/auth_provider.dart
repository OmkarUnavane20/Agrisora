import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  initial,
  authenticating,
  authenticated,
  unauthenticated,
  accountDisabled,
  error,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  StreamSubscription<User?>? _authSubscription;

  UserModel? _currentUser;
  AuthStatus _status = AuthStatus.initial;
  String? _errorMessage;
  bool _isManualAuthFlow = false;

  UserModel? get currentUser => _currentUser;
  AuthStatus get status => _status;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _status == AuthStatus.authenticated && _currentUser != null;
  bool get isFarmer => _currentUser?.isFarmer ?? false;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  bool get isAccountDisabled => _status == AuthStatus.accountDisabled || (_currentUser?.isDisabled ?? false);

  AuthProvider() {
    _initAuthStateListener();
  }

  void _initAuthStateListener() {
    if (!_authService.firebase.isAvailable) {
      _status = AuthStatus.unauthenticated;
      return;
    }
    _authSubscription = _authService.firebase.authStateChanges.listen((User? user) async {
      // Ignore intermediate authStateChanges emitted while explicit login/register/logout runs
      if (_isManualAuthFlow) return;
      if (user == null) {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      } else {
        await checkCurrentUser();
      }
    });
  }

  /// Verifies current user profile from backend
  Future<void> checkCurrentUser() async {
    if (!_authService.firebase.isAvailable) {
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      final profile = await _authService.getCurrentUser();
      if (profile == null) {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
      } else if (profile.isDisabled) {
        _currentUser = profile;
        _status = AuthStatus.accountDisabled;
      } else if (profile.isFarmer || profile.isAdmin) {
        _currentUser = profile;
        _status = AuthStatus.authenticated;
      } else {
        // Missing or invalid role -> deny access
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
      }
    } catch (e) {
      debugPrint('[AuthProvider] checkCurrentUser error: $e');
      _status = AuthStatus.unauthenticated;
    } finally {
      notifyListeners();
    }
  }

  /// Farmer Sign In
  Future<bool> loginFarmer({required String email, required String password}) async {
    _isManualAuthFlow = true;
    _errorMessage = null;

    try {
      final user = await _authService.loginFarmer(email: email, password: password);
      _currentUser = user;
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

  /// Farmer Registration
  Future<bool> registerFarmer({
    required String fullName,
    required String email,
    required String mobileNumber,
    required String password,
    String? village,
    String? district,
    String? state,
  }) async {
    _isManualAuthFlow = true;
    _errorMessage = null;

    try {
      final user = await _authService.registerFarmer(
        fullName: fullName,
        email: email,
        mobileNumber: mobileNumber,
        password: password,
        village: village,
        district: district,
        state: state,
      );
      _currentUser = user;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _status = AuthStatus.error;
      notifyListeners();
      return false;
    } finally {
      _isManualAuthFlow = false;
    }
  }

  /// Administrator Sign In
  Future<bool> loginAdmin({required String email, required String password}) async {
    _isManualAuthFlow = true;
    _errorMessage = null;

    try {
      final admin = await _authService.loginAdmin(email: email, password: password);
      _currentUser = admin;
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
    String? district,
    String? state,
  }) async {
    final updated = await _authService.updateProfile(
      name: name,
      mobile: mobile,
      village: village,
      district: district,
      state: state,
    );
    _currentUser = updated;
    notifyListeners();
    return updated;
  }

  /// Upload Profile Photo
  Future<UserModel> uploadProfilePhoto(File imageFile) async {
    final updated = await _authService.uploadProfilePhoto(imageFile);
    _currentUser = updated;
    notifyListeners();
    return updated;
  }

  /// Password Reset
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
      _status = AuthStatus.unauthenticated;
      _errorMessage = null;
      notifyListeners();
    } finally {
      _isManualAuthFlow = false;
    }
  }

  void clearError() {
    _errorMessage = null;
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
