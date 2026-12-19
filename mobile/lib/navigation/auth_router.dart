import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/welcome_screen.dart';
import '../screens/auth/complete_profile_screen.dart';
import '../screens/auth/legal_consent_screen.dart';
import '../screens/auth/account_disabled_screen.dart';
import '../screens/admin/admin_dashboard.dart';
import 'farmer_shell.dart';

class AuthRouter extends StatelessWidget {
  const AuthRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    switch (auth.status) {
      case AuthStatus.initial:
      case AuthStatus.authenticating:
        return Scaffold(
          backgroundColor: isDark ? colors.background : Theme.of(context).appBarTheme.backgroundColor,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: isDark ? colors.primary : Colors.white),
                const SizedBox(height: 16),
                Text(
                  'Agrisora',
                  style: TextStyle(
                    color: isDark ? colors.primaryText : Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
        );

      case AuthStatus.accountDisabled:
        return const AccountDisabledScreen();

      case AuthStatus.needsProfileCompletion:
        return CompleteProfileScreen(
          verifiedEmail: auth.currentUser?.email ?? auth.pendingEmail ?? '',
          existingProfile: auth.currentUser,
        );

      case AuthStatus.needsConsent:
        return const LegalConsentScreen();

      case AuthStatus.authenticated:
        final user = auth.currentUser;
        if (user == null || user.isDisabled) {
          return const AccountDisabledScreen();
        }
        if (user.isAdmin) {
          return const AdminDashboard();
        }
        if (user.isFarmer) {
          if (!user.isRegistrationComplete) {
            return CompleteProfileScreen(
              verifiedEmail: user.email,
              existingProfile: user,
            );
          }
          if (!(auth.consentStatus?.hasValidConsent ?? user.hasAcceptedMandatoryPolicies)) {
            return const LegalConsentScreen();
          }
          return const FarmerShell();
        }
        // Unknown or invalid role
        return const WelcomeScreen();

      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        return const WelcomeScreen();
    }
  }
}
