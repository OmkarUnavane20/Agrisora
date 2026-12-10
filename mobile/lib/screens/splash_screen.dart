import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/theme.dart';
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

    if (_checkingSaved) {
      return Scaffold(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.white),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/app_logo.png',
                  width: 110,
                  height: 110,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Agrisora',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'An Intelligent Agriculture Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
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
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.primary,
        minimumSize: const Size.fromHeight(60),
        elevation: 2,
        side: BorderSide(color: colors.primary, width: 2),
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
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: colors.primary),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: colors.secondaryText),
              ),
            ],
          ),
          Icon(Icons.arrow_forward_ios, size: 18, color: colors.primary),
        ],
      ),
    );
  }
}
