import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/api_client.dart';
import 'package:mobile/core/theme.dart';
import 'package:mobile/data/india_locations.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/models/user_model.dart';
import 'package:mobile/navigation/auth_router.dart';
import 'package:mobile/providers/auth_provider.dart';
import 'package:mobile/providers/locale_provider.dart';
import 'package:mobile/providers/server_provider.dart';
import 'package:mobile/providers/theme_provider.dart';
import 'package:mobile/screens/auth/complete_profile_screen.dart';
import 'package:mobile/screens/auth/farmer_login_screen.dart';
import 'package:mobile/screens/auth/legal_consent_screen.dart';
import 'package:mobile/screens/auth/otp_verification_screen.dart';
import 'package:mobile/screens/auth/welcome_screen.dart';
import 'package:mobile/screens/legal/legal_policy_viewer_screen.dart';
import 'package:mobile/screens/settings_screen.dart';
import 'package:mobile/services/auth_service.dart';

class _FakeAuthService extends AuthService {
  OtpSendResult? nextSendResult;
  ApiException? sendError;
  OtpVerifyResult? nextVerifyResult;
  ApiException? verifyError;
  UserModel? completedProfile;
  UserModel? restoredUser;
  ConsentStatus? fakeConsentStatus;
  bool deletionRequested = false;
  bool accountDeleted = false;
  int sendCount = 0;

  @override
  Future<OtpSendResult> sendFarmerEmailOtp({
    required String email,
    String lang = 'en',
  }) async {
    sendCount++;
    if (sendError != null) throw sendError!;
    return nextSendResult ??
        OtpSendResult(
          email: email.trim().toLowerCase(),
          expiresInSeconds: 300,
          resendCooldownSeconds: 60,
        );
  }

  @override
  Future<OtpVerifyResult> verifyFarmerEmailOtp({
    required String email,
    required String otp,
    String lang = 'en',
  }) async {
    if (verifyError != null) throw verifyError!;
    return nextVerifyResult ??
        OtpVerifyResult(
          uid: 'farmer_new_uid',
          email: email.trim().toLowerCase(),
          sessionToken: 'signed_session_jwt',
          isNewUser: true,
          registrationCompleted: false,
        );
  }

  @override
  Future<UserModel> completeFarmerProfile({
    required String fullName,
    required String mobileNumber,
    required String state,
    required String district,
    required String taluka,
    required String village,
    double? farmAreaAcres,
  }) async {
    completedProfile = UserModel(
      uid: 'farmer_new_uid',
      email: 'new@agrisora.app',
      name: fullName,
      mobile: mobileNumber,
      role: 'farmer',
      status: 'active',
      village: village,
      taluka: taluka,
      district: district,
      state: state,
      farmAreaAcres: farmAreaAcres,
      registrationCompleted: true,
    );
    restoredUser = completedProfile;
    return completedProfile!;
  }

  @override
  Future<ConsentStatus> fetchConsentStatus() async {
    return fakeConsentStatus ??
        const ConsentStatus(
          hasValidConsent: false,
          needsRenewal: false,
          requiredTermsVersion: '1.0',
          requiredPrivacyPolicyVersion: '1.0',
        );
  }

  @override
  Future<Map<String, dynamic>> fetchActiveLegalPolicies() async {
    return {
      'termsVersion': '1.0',
      'privacyPolicyVersion': '1.0',
      'policies': const [],
    };
  }

  @override
  Future<ProfileSessionSnapshot> submitFarmerConsent({
    required bool termsAccepted,
    required bool privacyAccepted,
    required String termsVersion,
    required String privacyPolicyVersion,
  }) async {
    final base = restoredUser ??
        completedProfile ??
        const UserModel(
          uid: 'farmer_new_uid',
          email: 'new@agrisora.app',
          name: 'Suresh Patil',
          mobile: '9876543210',
          role: 'farmer',
          registrationCompleted: true,
        );
    final updated = base.copyWith(
      termsAccepted: termsAccepted,
      privacyAccepted: privacyAccepted,
      termsVersion: termsVersion,
      privacyPolicyVersion: privacyPolicyVersion,
      consentStatus: 'accepted',
    );
    restoredUser = updated;
    fakeConsentStatus = ConsentStatus(
      hasValidConsent: true,
      needsRenewal: false,
      requiredTermsVersion: termsVersion,
      requiredPrivacyPolicyVersion: privacyPolicyVersion,
      acceptedTermsVersion: termsVersion,
      acceptedPrivacyPolicyVersion: privacyPolicyVersion,
    );
    return ProfileSessionSnapshot(user: updated, consentStatus: fakeConsentStatus);
  }

  @override
  Future<void> submitDataDeletionRequest({String reason = ''}) async {
    deletionRequested = true;
  }

  @override
  Future<OtpSendResult> sendAccountDeletionOtp({String lang = 'en'}) async {
    return const OtpSendResult(
      email: 'farmer@agrisora.app',
      expiresInSeconds: 300,
      resendCooldownSeconds: 60,
    );
  }

  @override
  Future<void> deleteFarmerAccount({required String otp, String lang = 'en'}) async {
    accountDeleted = true;
    restoredUser = null;
  }

  @override
  Future<ProfileSessionSnapshot?> getCurrentSession() async {
    if (restoredUser == null) return null;
    return ProfileSessionSnapshot(user: restoredUser!, consentStatus: fakeConsentStatus);
  }

  @override
  Future<UserModel?> getCurrentUser() async => restoredUser;

  @override
  Future<void> logout() async {
    restoredUser = null;
  }
}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required Widget home,
  Locale locale = const Locale('en'),
  ThemeMode themeMode = ThemeMode.light,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<LocaleProvider>(
        create: (_) => LocaleProvider()..setLocale(locale),
      ),
      ChangeNotifierProvider<ServerProvider>(create: (_) => ServerProvider()),
      ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
    ],
    child: MaterialApp(
      locale: locale,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('UserModel completion status distinguishes new, incomplete, and legacy farmers', () {
    final pending = UserModel.fromMap({'uid': 'u1', 'email': 'a@b.com', 'role': 'pending'});
    expect(pending.isRegistrationComplete, isFalse);

    final incomplete = UserModel.fromMap({
      'uid': 'u2',
      'email': 'a@b.com',
      'name': 'Demo',
      'mobile': '9876543210',
      'role': 'farmer',
      'registration_completed': false,
    });
    expect(incomplete.isRegistrationComplete, isFalse);

    final legacy = UserModel.fromMap({
      'uid': 'u3',
      'email': 'a@b.com',
      'name': 'Ramesh Patil',
      'mobile': '9876543210',
      'role': 'farmer',
    });
    expect(legacy.isRegistrationComplete, isTrue);

    final completed = UserModel.fromMap({
      'uid': 'u4',
      'email': 'a@b.com',
      'name': 'Suresh',
      'mobile': '9876543210',
      'role': 'farmer',
      'taluka': 'Rahuri',
      'farm_area_acres': 5.5,
      'registration_completed': true,
    });
    expect(completed.taluka, 'Rahuri');
    expect(completed.farmAreaAcres, 5.5);
    expect(completed.isRegistrationComplete, isTrue);
  });

  test('IndiaLocations resolves dependent districts, talukas, and aliases', () {
    expect(IndiaLocations.districtsFor('Maharashtra'), contains('Ahilyanagar'));
    expect(IndiaLocations.matchDistrict('Maharashtra', 'Ahmednagar'), 'Ahilyanagar');
    expect(IndiaLocations.talukasFor('Maharashtra', 'Ahilyanagar'), contains('Rahuri'));
    expect(IndiaLocations.talukasFor('Maharashtra', 'Pune'), contains('Baramati'));
  });

  test('AuthProvider transitions through OTP verify, profile completion, restore, and logout', () async {
    final fake = _FakeAuthService();
    final provider = AuthProvider(authService: fake);

    final sent = await provider.sendFarmerOtp(email: 'Farmer@Example.com');
    expect(sent?.email, 'farmer@example.com');
    expect(provider.pendingEmail, 'farmer@example.com');

    // New farmer OTP verify -> needsProfileCompletion
    final verifyNew = await provider.verifyFarmerOtp(
      email: 'farmer@example.com',
      otp: '123456',
    );
    expect(verifyNew?.isNewUser, isTrue);
    expect(provider.status, AuthStatus.needsProfileCompletion);

    // Complete profile -> needsConsent
    final saved = await provider.completeFarmerProfile(
      fullName: 'Suresh Patil',
      mobileNumber: '9876543210',
      state: 'Maharashtra',
      district: 'Ahilyanagar',
      taluka: 'Rahuri',
      village: 'Deolali',
      farmAreaAcres: 4.5,
    );
    expect(saved, isTrue);
    expect(provider.status, AuthStatus.needsConsent);
    expect(provider.currentUser?.taluka, 'Rahuri');

    // Accept consent -> authenticated
    final accepted = await provider.acceptLegalConsent(
      termsAccepted: true,
      privacyAccepted: true,
    );
    expect(accepted, isTrue);
    expect(provider.status, AuthStatus.authenticated);

    // Existing completed farmer with outdated consent -> needsConsent
    fake.nextVerifyResult = const OtpVerifyResult(
      uid: 'existing_uid',
      email: 'existing@example.com',
      sessionToken: 'jwt_existing',
      isNewUser: false,
      registrationCompleted: true,
      consentStatus: ConsentStatus(
        hasValidConsent: false,
        needsRenewal: true,
        requiredTermsVersion: '2.0',
        requiredPrivacyPolicyVersion: '1.0',
        acceptedTermsVersion: '1.0',
      ),
      user: UserModel(
        uid: 'existing_uid',
        email: 'existing@example.com',
        name: 'Existing Farmer',
        mobile: '9123456789',
        role: 'farmer',
        taluka: 'Niphad',
        district: 'Nashik',
        state: 'Maharashtra',
        registrationCompleted: true,
      ),
    );
    await provider.verifyFarmerOtp(email: 'existing@example.com', otp: '654321');
    expect(provider.status, AuthStatus.needsConsent);

    // Existing completed farmer with valid consent skips directly to authenticated
    fake.nextVerifyResult = const OtpVerifyResult(
      uid: 'existing_uid',
      email: 'existing@example.com',
      sessionToken: 'jwt_existing',
      isNewUser: false,
      registrationCompleted: true,
      consentStatus: ConsentStatus(
        hasValidConsent: true,
        needsRenewal: false,
        requiredTermsVersion: '2.0',
        requiredPrivacyPolicyVersion: '1.0',
      ),
      user: UserModel(
        uid: 'existing_uid',
        email: 'existing@example.com',
        name: 'Existing Farmer',
        mobile: '9123456789',
        role: 'farmer',
        taluka: 'Niphad',
        district: 'Nashik',
        state: 'Maharashtra',
        registrationCompleted: true,
        termsAccepted: true,
        privacyAccepted: true,
      ),
    );
    await provider.verifyFarmerOtp(email: 'existing@example.com', otp: '654321');
    expect(provider.status, AuthStatus.authenticated);

    // Logout resets state
    await provider.logout();
    expect(provider.status, AuthStatus.unauthenticated);
    expect(provider.currentUser, isNull);
  });

  testWidgets('WelcomeScreen shows passwordless Email OTP button and Admin Portal', (tester) async {
    final auth = AuthProvider(authService: _FakeAuthService());
    await tester.pumpWidget(
      _wrapWithProviders(authProvider: auth, home: const WelcomeScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Continue with Email OTP'), findsOneWidget);
    expect(find.text('Admin Portal'), findsOneWidget);
  });

  testWidgets('FarmerLoginScreen validates email and navigates to 6-box OTP screen', (tester) async {
    final fake = _FakeAuthService();
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(authProvider: auth, home: const FarmerLoginScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send 6-Digit OTP'));
    await tester.pump();
    expect(find.text('Please enter a valid email address.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'farmer@agrisora.app');
    await tester.tap(find.text('Send 6-Digit OTP'));
    await tester.pumpAndSettle();

    expect(fake.sendCount, 1);
    expect(find.byType(OtpVerificationScreen), findsOneWidget);
    for (int i = 0; i < 6; i++) {
      expect(find.byKey(ValueKey('otp_box_$i')), findsOneWidget);
    }
    expect(find.textContaining('60s'), findsOneWidget);
  });

  testWidgets('OtpVerificationScreen works in Marathi and shows invalid OTP error', (tester) async {
    final fake = _FakeAuthService()
      ..verifyError = ApiException('चुकीचा OTP. आणखी 4 प्रयत्न शिल्लक आहेत.', 401, 'otp_invalid');
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(
        authProvider: auth,
        locale: const Locale('mr'),
        themeMode: ThemeMode.dark,
        home: const OtpVerificationScreen(
          email: 'farmer@agrisora.app',
          initialResendSeconds: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap verify with empty code -> Marathi validation shown
    await tester.tap(find.text('तपासा आणि पुढे जा'));
    await tester.pump();
    expect(find.text('कृपया संपूर्ण ६-अंकी OTP टाका.'), findsOneWidget);

    // Fill 6 digits across the boxes
    for (int i = 0; i < 6; i++) {
      await tester.enterText(find.byKey(ValueKey('otp_box_$i')), '${i + 1}');
    }
    await tester.pumpAndSettle();
    expect(find.text('चुकीचा OTP. आणखी 4 प्रयत्न शिल्लक आहेत.'), findsOneWidget);
    expect(find.text('पुन्हा OTP पाठवा'), findsOneWidget);
  });

  testWidgets('CompleteProfileScreen shows verified email, dependent dropdowns, and submits profile',
      (tester) async {
    final fake = _FakeAuthService();
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(
        authProvider: auth,
        home: const CompleteProfileScreen(verifiedEmail: 'new@agrisora.app'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('new@agrisora.app'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);

    final fields = find.byType(TextFormField);
    // Field 0: Name, Field 1: Read-only email, Field 2: Mobile
    await tester.enterText(fields.at(0), 'Suresh Patil');
    await tester.enterText(fields.at(2), '9876543210');

    // Select District: Ahilyanagar
    await tester.tap(find.byKey(const ValueKey('cp_dist_Maharashtra_none')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahilyanagar').last);
    await tester.pumpAndSettle();

    // Select Taluka: Rahuri
    await tester.tap(find.byKey(const ValueKey('cp_taluka_Maharashtra_Ahilyanagar_none')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rahuri').last);
    await tester.pumpAndSettle();

    // Village & Farm Area
    final updatedFields = find.byType(TextFormField);
    await tester.enterText(updatedFields.at(3), 'Deolali Pravara');
    await tester.enterText(updatedFields.at(4), '4.5');

    await tester.ensureVisible(find.text('Save & Go to Dashboard'));
    await tester.tap(find.text('Save & Go to Dashboard'));
    await tester.pumpAndSettle();

    expect(fake.completedProfile?.name, 'Suresh Patil');
    expect(fake.completedProfile?.taluka, 'Rahuri');
    expect(fake.completedProfile?.farmAreaAcres, 4.5);
  });

  testWidgets('AuthRouter renders CompleteProfileScreen when registration is incomplete',
      (tester) async {
    final fake = _FakeAuthService()
      ..restoredUser = const UserModel(
        uid: 'partial_uid',
        email: 'partial@agrisora.app',
        name: 'Partial Farmer',
        mobile: '9876543210',
        role: 'farmer',
        registrationCompleted: false,
      );
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(authProvider: auth, home: const AuthRouter()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CompleteProfileScreen), findsOneWidget);
    expect(find.text('partial@agrisora.app'), findsOneWidget);
  });

  testWidgets('LegalConsentScreen requires both unchecked checkboxes before enabling continue',
      (tester) async {
    final fake = _FakeAuthService()
      ..restoredUser = const UserModel(
        uid: 'new_uid',
        email: 'consent@agrisora.app',
        name: 'Farmer User',
        mobile: '9876543210',
        role: 'farmer',
        registrationCompleted: true,
      );
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(authProvider: auth, home: const LegalConsentScreen()),
    );
    await tester.pumpAndSettle();

    final continueBtn = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('consent_continue_button')),
    );
    expect(continueBtn.onPressed, isNull);

    // Select only Terms -> still disabled
    await tester.tap(find.byKey(const ValueKey('consent_terms_checkbox')));
    await tester.pump();
    final midBtn = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('consent_continue_button')),
    );
    expect(midBtn.onPressed, isNull);

    // Open full Privacy Policy viewer and go back
    await tester.tap(find.text('Privacy Policy • Read full document'));
    await tester.pumpAndSettle();
    expect(find.byType(LegalPolicyViewerScreen), findsOneWidget);
    expect(find.textContaining('DPDP Act'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Check Privacy Policy -> Continue enables and submits
    await tester.tap(find.byKey(const ValueKey('consent_privacy_checkbox')));
    await tester.pump();
    final enabledBtn = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('consent_continue_button')),
    );
    expect(enabledBtn.onPressed, isNotNull);

    await tester.tap(find.byKey(const ValueKey('consent_continue_button')));
    await tester.pumpAndSettle();
    expect(auth.status, AuthStatus.authenticated);
  });

  testWidgets('SettingsScreen displays Legal & Policies and OTP-verified Account Deletion',
      (tester) async {
    final fake = _FakeAuthService()
      ..restoredUser = const UserModel(
        uid: 'farmer_del_uid',
        email: 'farmer@agrisora.app',
        name: 'Farmer Test',
        mobile: '9876543210',
        role: 'farmer',
        registrationCompleted: true,
        termsAccepted: true,
        privacyAccepted: true,
        termsVersion: '1.0',
        privacyPolicyVersion: '1.0',
      )
      ..fakeConsentStatus = const ConsentStatus(
        hasValidConsent: true,
        needsRenewal: false,
        requiredTermsVersion: '1.0',
        requiredPrivacyPolicyVersion: '1.0',
        acceptedTermsVersion: '1.0',
        acceptedPrivacyPolicyVersion: '1.0',
      );
    final auth = AuthProvider(authService: fake);

    await tester.pumpWidget(
      _wrapWithProviders(authProvider: auth, home: const SettingsScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Legal & Policies'), findsOneWidget);
    expect(find.text('AI Disclaimer'), findsOneWidget);
    expect(find.text('Farmer Usage Guidelines'), findsOneWidget);
    expect(find.text('Request Data Deletion'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Delete Account'), 200);
    await tester.tap(find.text('Delete Account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send Verification OTP'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('delete_account_otp_field')), '123456');
    await tester.tap(find.text('Permanently Delete Account'));
    await tester.pumpAndSettle();

    expect(fake.accountDeleted, isTrue);
    expect(auth.status, AuthStatus.unauthenticated);
  });
}
