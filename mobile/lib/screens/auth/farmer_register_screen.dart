import 'package:flutter/material.dart';
import 'farmer_login_screen.dart';

/// Registration now flows directly through passwordless Email OTP -> CompleteProfileScreen.
/// Kept only as a safe route forwarder to prevent broken navigation references.
class FarmerRegisterScreen extends StatelessWidget {
  const FarmerRegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const FarmerLoginScreen();
  }
}
