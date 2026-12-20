import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../utils/notification_helper.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final int initialResendSeconds;
  final int expiresInSeconds;
  final String? devNotice;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    this.initialResendSeconds = 60,
    this.expiresInSeconds = 300,
    this.devNotice,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  static const int _otpLength = 6;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  late final List<FocusNode> _keyFocusNodes;

  Timer? _resendTimer;
  late int _resendSecondsLeft;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _inlineError;
  String? _devNotice;

  @override
  void initState() {
    super.initState();
    _devNotice = widget.devNotice;
    _controllers = List.generate(_otpLength, (_) => TextEditingController());
    _focusNodes = List.generate(_otpLength, (_) => FocusNode());
    _keyFocusNodes = List.generate(_otpLength, (_) => FocusNode(skipTraversal: true));
    _resendSecondsLeft = widget.initialResendSeconds > 0 ? widget.initialResendSeconds : 0;
    _startResendCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    for (final kf in _keyFocusNodes) {
      kf.dispose();
    }
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    if (_resendSecondsLeft <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _resendSecondsLeft = 0);
      } else {
        setState(() => _resendSecondsLeft -= 1);
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  void _clearOtpBoxes() {
    for (final c in _controllers) {
      c.clear();
    }
    if (mounted) _focusNodes[0].requestFocus();
  }

  void _handleDigitChange(int index, String value) {
    setState(() => _inlineError = null);
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');

    // Support pasting full or partial multi-digit OTP into any box
    if (digitsOnly.length > 1) {
      for (int i = 0; i < _otpLength; i++) {
        _controllers[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final nextIndex = digitsOnly.length >= _otpLength ? _otpLength - 1 : digitsOnly.length;
      _focusNodes[nextIndex].requestFocus();
      if (_otpCode.length == _otpLength) {
        _verifyOtp();
      }
      return;
    }

    if (digitsOnly.isEmpty) {
      _controllers[index].clear();
      return;
    }

    _controllers[index].text = digitsOnly;
    _controllers[index].selection = const TextSelection.collapsed(offset: 1);

    if (index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
      if (_otpCode.length == _otpLength) {
        _verifyOtp();
      }
    }
  }

  Future<void> _verifyOtp() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _otpCode;
    if (code.length != _otpLength || !RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _inlineError = l10n.enterCompleteOtpError);
      return;
    }

    setState(() {
      _isVerifying = true;
      _inlineError = null;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;

    final result = await auth.verifyFarmerOtp(
      email: widget.email,
      otp: code,
      lang: lang,
    );

    if (!mounted) return;
    setState(() => _isVerifying = false);

    if (result != null || auth.isAccountDisabled) {
      // AuthRouter at root immediately directs to FarmerShell, CompleteProfileScreen, or AccountDisabledScreen
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final errMsg = auth.errorMessage ?? l10n.error;
    setState(() => _inlineError = errMsg);
    if (auth.errorCode == 'otp_attempts_exceeded' || auth.errorCode == 'otp_expired') {
      _clearOtpBoxes();
    }
  }

  Future<void> _resendOtp() async {
    if (_resendSecondsLeft > 0 || _isResending) return;

    setState(() {
      _isResending = true;
      _inlineError = null;
    });

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    final result = await auth.sendFarmerOtp(email: widget.email, lang: lang);

    if (!mounted) return;
    setState(() => _isResending = false);

    if (result != null) {
      _clearOtpBoxes();
      setState(() {
        _resendSecondsLeft = result.resendCooldownSeconds;
        _devNotice = result.isDevConsoleMode ? result.serverMessage : null;
      });
      _startResendCountdown();
      NotificationHelper.show(
        context,
        result.isDevConsoleMode && result.serverMessage != null
            ? result.serverMessage!
            : AppLocalizations.of(context)!.otpResentSuccess,
      );
    } else {
      if (auth.errorCode == 'otp_cooldown' && auth.retryAfterSeconds != null) {
        setState(() => _resendSecondsLeft = auth.retryAfterSeconds!);
        _startResendCountdown();
      }
      setState(() => _inlineError = auth.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final accent = isDark ? colors.secondary : colors.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.verifyOtpTitle,
          style: TextStyle(fontWeight: FontWeight.bold, color: colors.primaryText),
        ),
        backgroundColor: Colors.transparent,
        shape: const Border(),
        foregroundColor: colors.primaryText,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: isDark ? colors.selectedSurface : colors.softGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      child: Icon(Icons.mark_email_read_outlined, size: 42, color: accent),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l10n.verifyOtpTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.otpSentSubtitle(widget.email),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.secondaryText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.schedule, size: 15, color: colors.mutedText),
                      const SizedBox(width: 6),
                      Text(
                        l10n.otpExpiryNote,
                        style: TextStyle(fontSize: 12.5, color: colors.mutedText),
                      ),
                    ],
                  ),
                  if (_devNotice != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.infoBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.infoBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.terminal, size: 18, color: colors.infoText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _devNotice!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.infoText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  // 6 Individual OTP Digit Boxes
                  LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 8.0;
                      final boxWidth = ((constraints.maxWidth - gap * (_otpLength - 1)) / _otpLength)
                          .clamp(40.0, 56.0);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_otpLength, (i) {
                          return Padding(
                            padding: EdgeInsets.only(right: i < _otpLength - 1 ? gap : 0),
                            child: SizedBox(
                              width: boxWidth,
                              height: 56,
                              child: KeyboardListener(
                                focusNode: _keyFocusNodes[i],
                                onKeyEvent: (event) {
                                  if (event is KeyDownEvent &&
                                      event.logicalKey == LogicalKeyboardKey.backspace &&
                                      _controllers[i].text.isEmpty &&
                                      i > 0) {
                                    _controllers[i - 1].clear();
                                    _focusNodes[i - 1].requestFocus();
                                  }
                                },
                                child: TextField(
                                  key: ValueKey('otp_box_$i'),
                                  controller: _controllers[i],
                                  focusNode: _focusNodes[i],
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  textInputAction: i < _otpLength - 1
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(6),
                                  ],
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: colors.primaryText,
                                  ),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                    filled: true,
                                    fillColor: colors.surface,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: colors.border),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: _inlineError != null ? colors.errorBorder : colors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: colors.primary, width: 2),
                                    ),
                                  ),
                                  onChanged: (val) => _handleDigitChange(i, val),
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                  if (_inlineError != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.errorBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.errorBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, size: 18, color: colors.errorText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineError!,
                              style: TextStyle(
                                color: colors.errorText,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isVerifying ? null : _verifyOtp,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isVerifying
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.verifyingOtpLabel,
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          )
                        : Text(
                            l10n.verifyAndContinueButton,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_resendSecondsLeft > 0)
                        Text(
                          l10n.resendOtpIn('$_resendSecondsLeft'),
                          style: TextStyle(
                            color: colors.mutedText,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        )
                      else
                        TextButton.icon(
                          onPressed: _isResending ? null : _resendOtp,
                          icon: _isResending
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            l10n.resendOtpButton,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: _isVerifying ? null : () => Navigator.pop(context),
                    child: Text(
                      l10n.changeEmailLink,
                      style: TextStyle(
                        color: colors.secondaryText,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
