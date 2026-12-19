import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/legal_policies_data.dart';
import '../l10n/app_localizations.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/server_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/notification_helper.dart';
import 'legal/legal_policy_viewer_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlController;
  String _lastSyncedProviderUrl = '';
  final Map<String, Map<String, dynamic>> _policyPayloads = {};

  @override
  void initState() {
    super.initState();
    final currentUrl = Provider.of<ServerProvider>(context, listen: false).baseUrl;
    _lastSyncedProviderUrl = currentUrl;
    _urlController = TextEditingController(text: currentUrl);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPoliciesMetadata();
    });
  }

  Future<void> _loadPoliciesMetadata() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final data = await auth.loadActivePoliciesPayload();
      if (!mounted) return;
      final list = data['policies'] as List<dynamic>? ?? const [];
      setState(() {
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final pid = item['policyId']?.toString();
            if (pid != null) _policyPayloads[pid] = item;
          }
        }
      });
    } catch (_) {}
  }

  void _openPolicy(LegalDocumentType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LegalPolicyViewerScreen(
          documentType: type,
          serverPolicyPayload: _policyPayloads[type.policyId],
        ),
      ),
    );
  }

  Future<void> _showAccountInfoDialog(UserModel user, AuthProvider auth) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => _AccountInfoDialog(user: user, consentStatus: auth.consentStatus),
    );
  }

  Future<void> _showDataDeletionDialog() async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => const _DataDeletionRequestDialog(),
    );
    if (submitted == true && mounted) {
      NotificationHelper.show(
        context,
        AppLocalizations.of(context)!.deletionRequestSuccessMsg,
      );
    }
  }

  Future<void> _showDeleteAccountDialog(UserModel user) async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountOtpDialog(email: user.email),
    );
    if (deleted == true && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = Provider.of<LocaleProvider>(context);
    final serverProvider = Provider.of<ServerProvider>(context);
    if (serverProvider.baseUrl != _lastSyncedProviderUrl) {
      _lastSyncedProviderUrl = serverProvider.baseUrl;
      if (_urlController.text != serverProvider.baseUrl) {
        _urlController.text = serverProvider.baseUrl;
      }
    }
    final themeProvider = Provider.of<ThemeProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final colors = AppTheme.colors(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Appearance / Theme Selection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.palette_outlined, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.appTheme,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      l10n.appThemeSubtitle,
                      style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ThemeOptionCard(
                            title: l10n.themeLight,
                            emoji: '☀️',
                            icon: Icons.light_mode_rounded,
                            selected: themeProvider.themeMode == ThemeMode.light,
                            onTap: () => themeProvider.setThemeMode(ThemeMode.light),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeOptionCard(
                            title: l10n.themeDark,
                            emoji: '🌙',
                            icon: Icons.dark_mode_rounded,
                            selected: themeProvider.themeMode == ThemeMode.dark,
                            onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ThemeOptionCard(
                            title: l10n.themeSystem,
                            emoji: '⚙️',
                            icon: Icons.settings_suggest_rounded,
                            selected: themeProvider.themeMode == ThemeMode.system,
                            onTap: () => themeProvider.setThemeMode(ThemeMode.system),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 2. Language Selection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.language, color: colors.primary),
                        const SizedBox(width: 8),
                        Text(l10n.selectLanguage, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 20),
                    RadioGroup<String>(
                      groupValue: localeProvider.languageCode,
                      onChanged: (val) {
                        if (val != null) localeProvider.setLocale(Locale(val));
                      },
                      child: Column(
                        children: [
                          RadioListTile<String>(
                            title: const Text('English (English)'),
                            value: 'en',
                            activeColor: colors.primary,
                          ),
                          RadioListTile<String>(
                            title: const Text('मराठी (Marathi)'),
                            value: 'mr',
                            activeColor: colors.primary,
                          ),
                          RadioListTile<String>(
                            title: const Text('हिन्दी (Hindi)'),
                            value: 'hi',
                            activeColor: colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 3. Backend Server Configuration Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.dns, color: colors.primary),
                        const SizedBox(width: 8),
                        Text(l10n.serverConfig, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(l10n.serverUrl, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _urlController,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        hintText: l10n.serverHint,
                        suffixIcon: IconButton(
                          icon: Icon(Icons.save, color: colors.primary),
                          onPressed: () async {
                            final saved = await serverProvider.updateBaseUrl(_urlController.text);
                            if (!context.mounted) return;
                            if (saved) {
                              _urlController.text = serverProvider.baseUrl;
                              await serverProvider.testConnection();
                            }
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  saved ? l10n.save : (serverProvider.lastErrorDetail ?? l10n.error),
                                  style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
                                ),
                                backgroundColor: saved ? colors.primary : colors.errorText,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          label: Text(l10n.emulatorChip),
                          onPressed: () async {
                            _urlController.text = 'http://10.0.2.2:5000';
                            await serverProvider.updateBaseUrl('http://10.0.2.2:5000');
                            await serverProvider.testConnection();
                          },
                        ),
                        ActionChip(
                          label: Text(l10n.localhostChip),
                          onPressed: () async {
                            _urlController.text = 'http://127.0.0.1:5000';
                            await serverProvider.updateBaseUrl('http://127.0.0.1:5000');
                            await serverProvider.testConnection();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: serverProvider.isConnecting
                              ? null
                              : () async {
                                  await serverProvider.testConnection(_urlController.text);
                                  if (mounted && ServerProvider.isValidServerUrl(_urlController.text)) {
                                    _urlController.text = serverProvider.baseUrl;
                                  }
                                },
                          icon: serverProvider.isConnecting
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.network_check),
                          label: Text(l10n.testConnection),
                        ),
                        OutlinedButton.icon(
                          onPressed: serverProvider.isConnecting
                              ? null
                              : () async {
                                  final detected = await serverProvider.autoDetectConnection(_urlController.text);
                                  if (mounted && detected != null) {
                                    _urlController.text = detected;
                                  }
                                },
                          icon: const Icon(Icons.radar),
                          label: const Text('Auto-Detect'),
                        ),
                      ],
                    ),
                    if (serverProvider.lastCheckSuccess != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: serverProvider.lastCheckSuccess! ? colors.softGreen : colors.errorBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: serverProvider.lastCheckSuccess! ? colors.primary : colors.errorBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              serverProvider.lastCheckSuccess! ? Icons.check_circle : Icons.error,
                              color: serverProvider.lastCheckSuccess! ? colors.primary : colors.errorText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                serverProvider.lastCheckSuccess!
                                    ? l10n.connectionSuccess
                                    : (serverProvider.lastErrorDetail ?? l10n.connectionFailed),
                                style: TextStyle(
                                  color: serverProvider.lastCheckSuccess! ? colors.primaryText : colors.errorText,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 4. Legal & Policies Section Card
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Row(
                        children: [
                          Icon(Icons.policy_outlined, color: colors.primary),
                          const SizedBox(width: 8),
                          Text(
                            l10n.legalAndPoliciesTitle,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: Icon(Icons.description_outlined, color: colors.primary),
                      title: Text(l10n.termsAndConditionsTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openPolicy(LegalDocumentType.termsAndConditions),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.privacy_tip_outlined, color: colors.primary),
                      title: Text(l10n.privacyPolicyTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openPolicy(LegalDocumentType.privacyPolicy),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
                      title: Text(l10n.aiDisclaimerTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openPolicy(LegalDocumentType.aiDisclaimer),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.menu_book_outlined, color: colors.primary),
                      title: Text(l10n.farmerGuidelinesTitle),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openPolicy(LegalDocumentType.farmerGuidelines),
                    ),
                  ],
                ),
              ),
            ),

            if (user != null && user.isFarmer) ...[
              const SizedBox(height: 14),
              // 5. Farmer Account & Data Controls (DPDP Act)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Row(
                          children: [
                            Icon(Icons.manage_accounts_outlined, color: colors.primary),
                            const SizedBox(width: 8),
                            Text(
                              l10n.accountDeletionSectionTitle,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: Icon(Icons.badge_outlined, color: colors.primary),
                        title: Text(l10n.accountInformation),
                        subtitle: Text(
                          user.email,
                          style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showAccountInfoDialog(user, auth),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.cleaning_services_outlined, color: colors.warningText),
                        title: Text(l10n.requestDataDeletionTitle),
                        subtitle: Text(
                          l10n.requestDataDeletionSubtitle,
                          style: TextStyle(fontSize: 12, color: colors.secondaryText),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _showDataDeletionDialog,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: Icon(Icons.delete_forever_outlined, color: colors.errorText),
                        title: Text(
                          l10n.deleteAccountTitle,
                          style: TextStyle(
                            color: colors.errorText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          l10n.deleteAccountSubtitle,
                          style: TextStyle(fontSize: 12, color: colors.secondaryText),
                        ),
                        trailing: Icon(Icons.chevron_right, color: colors.errorText),
                        onTap: () => _showDeleteAccountDialog(user),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),

            // 6. About Section Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: colors.primary),
                        const SizedBox(width: 8),
                        Text(l10n.aboutApp, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      l10n.aboutDescription,
                      style: TextStyle(fontSize: 13.5, color: colors.primaryText, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.aboutVersionFooter,
                      style: TextStyle(fontSize: 12, color: colors.secondaryText),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  final String title;
  final String emoji;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    required this.title,
    required this.emoji,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);

    return Material(
      color: selected ? colors.selectedSurface : colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? colors.primary : colors.mutedText,
                size: 26,
              ),
              const SizedBox(height: 6),
              Text(
                '$title $emoji',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? colors.primaryText : colors.secondaryText,
                ),
              ),
              const SizedBox(height: 4),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 16,
                color: selected ? colors.primary : colors.border,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountInfoDialog extends StatelessWidget {
  final UserModel user;
  final dynamic consentStatus;

  const _AccountInfoDialog({required this.user, this.consentStatus});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final termsVer = consentStatus?.acceptedTermsVersion ?? user.termsVersion ?? '-';
    final privacyVer = consentStatus?.acceptedPrivacyPolicyVersion ?? user.privacyPolicyVersion ?? '-';

    return AlertDialog(
      title: Text(l10n.accountInformation),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoLine(label: l10n.fullNameLabel, value: user.name),
          _InfoLine(label: l10n.emailLabel, value: user.email),
          _InfoLine(label: l10n.mobileLabel, value: user.mobile ?? l10n.notProvided),
          _InfoLine(
            label: l10n.locationLabel,
            value: [user.village, user.taluka, user.district, user.state]
                .where((s) => s != null && s.isNotEmpty)
                .join(', '),
          ),
          _InfoLine(label: l10n.accountId, value: user.uid),
          const Divider(height: 18),
          Text(
            l10n.consentHistorySummary(termsVer, privacyVer),
            style: TextStyle(fontSize: 12.5, color: colors.secondaryText, fontWeight: FontWeight.w500),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, color: colors.mutedText)),
          Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: colors.primaryText)),
        ],
      ),
    );
  }
}

class _DataDeletionRequestDialog extends StatefulWidget {
  const _DataDeletionRequestDialog();

  @override
  State<_DataDeletionRequestDialog> createState() => _DataDeletionRequestDialogState();
}

class _DataDeletionRequestDialogState extends State<_DataDeletionRequestDialog> {
  final _reasonCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await auth.requestDataDeletion(reason: _reasonCtrl.text);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.pop(context, true);
    } else {
      NotificationHelper.show(
        context,
        auth.errorMessage ?? AppLocalizations.of(context)!.error,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    return AlertDialog(
      title: Text(l10n.requestDataDeletionTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.dataDeletionDialogDesc,
            style: TextStyle(fontSize: 13, color: colors.secondaryText, height: 1.4),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(labelText: l10n.deletionReasonLabel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l10n.submit),
        ),
      ],
    );
  }
}

class _DeleteAccountOtpDialog extends StatefulWidget {
  final String email;
  const _DeleteAccountOtpDialog({required this.email});

  @override
  State<_DeleteAccountOtpDialog> createState() => _DeleteAccountOtpDialogState();
}

class _DeleteAccountOtpDialogState extends State<_DeleteAccountOtpDialog> {
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _sendingOtp = false;
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _sendingOtp = true;
      _error = null;
    });
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    final res = await auth.sendAccountDeletionOtp(lang: lang);
    if (!mounted) return;
    setState(() {
      _sendingOtp = false;
      if (res != null || auth.errorCode == 'otp_cooldown') {
        _otpSent = true;
      }
      if (res == null) {
        _error = auth.errorMessage;
      }
    });
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _otpCtrl.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l10n.enterCompleteOtpError);
      return;
    }

    setState(() {
      _deleting = true;
      _error = null;
    });
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    final ok = await auth.deleteFarmerAccount(otp: code, lang: lang);
    if (!mounted) return;
    setState(() => _deleting = false);

    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = auth.errorMessage ?? l10n.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    return AlertDialog(
      title: Text(
        l10n.deleteAccountTitle,
        style: TextStyle(color: colors.errorText, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.errorBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.errorBorder),
              ),
              child: Text(
                l10n.deleteAccountWarning,
                style: TextStyle(fontSize: 12.5, color: colors.errorText, height: 1.4),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.email,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: colors.secondaryText),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: (_sendingOtp || _deleting) ? null : _sendOtp,
              icon: _sendingOtp
                  ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.mark_email_read_outlined, size: 18),
              label: Text(l10n.sendDeletionOtpBtn),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('delete_account_otp_field'),
                controller: _otpCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l10n.enterDeletionOtpLabel,
                  counterText: '',
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: colors.errorText, fontSize: 12.5)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: (_sendingOtp || _deleting) ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: (_otpSent && !_deleting) ? _confirmDelete : null,
          style: ElevatedButton.styleFrom(backgroundColor: colors.errorText),
          child: _deleting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(l10n.confirmDeleteAccountBtn),
        ),
      ],
    );
  }
}
