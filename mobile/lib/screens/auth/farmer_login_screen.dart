import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../utils/notification_helper.dart';
import 'otp_verification_screen.dart';

class FarmerLoginScreen extends StatefulWidget {
  const FarmerLoginScreen({super.key});

  @override
  State<FarmerLoginScreen> createState() => _FarmerLoginScreenState();
}

class _FarmerLoginScreenState extends State<FarmerLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSending = false;

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    final cleanEmail = _emailController.text.trim().toLowerCase();

    final result = await auth.sendFarmerOtp(email: cleanEmail, lang: lang);

    if (!mounted) return;
    setState(() => _isSending = false);

    if (result != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            email: result.email,
            initialResendSeconds: result.resendCooldownSeconds,
            expiresInSeconds: result.expiresInSeconds,
            devNotice: result.isDevConsoleMode ? result.serverMessage : null,
          ),
        ),
      );
    } else if (auth.errorCode == 'otp_cooldown' && auth.retryAfterSeconds != null) {
      // Allow jumping back to the active challenge screen with the remaining timer
      NotificationHelper.show(
        context,
        auth.errorMessage ?? AppLocalizations.of(context)!.error,
        isError: true,
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            email: cleanEmail,
            initialResendSeconds: auth.retryAfterSeconds!,
            expiresInSeconds: 300,
          ),
        ),
      );
    } else {
      final l10n = AppLocalizations.of(context)!;
      NotificationHelper.show(context, auth.errorMessage ?? l10n.error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final iconAccent = isDark ? colors.secondary : colors.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.farmerPortal,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        backgroundColor: Colors.transparent,
        shape: const Border(),
        foregroundColor: colors.primaryText,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isDark ? colors.elevatedCard : colors.softGreen,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.secondary.withValues(alpha: 0.4),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.3)
                                      : Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Container(
                                width: 100,
                                height: 100,
                                color: Colors.white,
                                alignment: Alignment.center,
                                child: Image.asset(
                                  'assets/app_logo.png',
                                  width: 84,
                                  height: 84,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.farmerOtpLoginHeading,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isDark ? colors.primaryText : colors.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.farmerOtpLoginDesc,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: isDark ? colors.mutedText : colors.secondaryText,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!_isSending) _handleSendOtp();
                            },
                            decoration: InputDecoration(
                              labelText: l10n.emailRequiredLabel,
                              hintText: l10n.emailPlaceholder,
                              prefixIcon: Icon(Icons.email_outlined, color: iconAccent),
                            ),
                            validator: (val) {
                              final email = val?.trim() ?? '';
                              if (email.isEmpty || !_emailRegex.hasMatch(email)) {
                                return l10n.invalidEmailErr;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(Icons.timer_outlined, size: 16, color: colors.mutedText),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l10n.otpExpiryNote,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colors.mutedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _isSending ? null : _handleSendOtp,
                            icon: _isSending
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Theme.of(context).colorScheme.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            label: Text(
                              _isSending ? l10n.sendingOtpLabel : l10n.sendOtpButton,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
