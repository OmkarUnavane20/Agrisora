import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../navigation/auth_router.dart';
import '../providers/locale_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checkingSaved = true;

  @override
  void initState() {
    super.initState();
    _checkInitialLanguage();
  }

  Future<void> _checkInitialLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(AppConstants.keyLanguage);
    if (savedLang != null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthRouter()),
        );
      }
    } else {
      if (mounted) {
        setState(() {
          _checkingSaved = false;
        });
      }
    }
  }

  void _selectLanguage(String code) async {
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    await localeProvider.setLocale(Locale(code));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthRouter()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    if (_checkingSaved) {
      return Scaffold(
        backgroundColor: isDark ? colors.background : Theme.of(context).appBarTheme.backgroundColor,
        body: Center(
          child: CircularProgressIndicator(color: isDark ? colors.primary : Colors.white),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: Container(
                  width: 112,
                  height: 112,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? colors.border : colors.secondary.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/app_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Agrisora',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: isDark ? colors.primaryText : colors.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppLocalizations.of(context)?.appTagline ?? 'An Intelligent Agriculture Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: colors.secondaryText,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                'Choose Your Preferred Language\nकृपया तुमची भाषा निवडा • अपनी भाषा चुनें',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.primaryText),
              ),
              const SizedBox(height: 20),
              _buildLanguageButton(
                title: 'English',
                subtitle: 'English Language',
                code: 'en',
              ),
              const SizedBox(height: 14),
              _buildLanguageButton(
                title: 'मराठी',
                subtitle: 'Marathi',
                code: 'mr',
              ),
              const SizedBox(height: 14),
              _buildLanguageButton(
                title: 'हिन्दी',
                subtitle: 'Hindi',
                code: 'hi',
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageButton({required String title, required String subtitle, required String code}) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.primary,
        minimumSize: const Size.fromHeight(60),
        elevation: isDark ? 0 : 2,
        side: BorderSide(color: isDark ? colors.border : colors.primary, width: isDark ? 1.2 : 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: () => _selectLanguage(code),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: isDark ? colors.primaryText : colors.primary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: isDark ? colors.mutedText : colors.secondaryText),
              ),
            ],
          ),
          Icon(Icons.arrow_forward_ios, size: 18, color: isDark ? colors.secondary : colors.primary),
        ],
      ),
    );
  }
}
