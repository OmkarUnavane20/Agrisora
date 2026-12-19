import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/legal_policies_data.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../utils/notification_helper.dart';
import '../legal/legal_policy_viewer_screen.dart';

class LegalConsentScreen extends StatefulWidget {
  const LegalConsentScreen({super.key});

  @override
  State<LegalConsentScreen> createState() => _LegalConsentScreenState();
}

class _LegalConsentScreenState extends State<LegalConsentScreen> {
  // Checkboxes must NEVER be preselected
  bool _termsAccepted = false;
  bool _privacyAccepted = false;
  bool _isSubmitting = false;

  String _termsVersion = LegalPoliciesRepository.defaultVersion;
  String _privacyVersion = LegalPoliciesRepository.defaultVersion;
  final Map<String, Map<String, dynamic>> _policyPayloads = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchLatestPolicyMetadata();
    });
  }

  Future<void> _fetchLatestPolicyMetadata() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final consent = auth.consentStatus;
    if (consent != null) {
      setState(() {
        _termsVersion = consent.requiredTermsVersion;
        _privacyVersion = consent.requiredPrivacyPolicyVersion;
      });
    }
    try {
      final data = await auth.loadActivePoliciesPayload();
      if (!mounted) return;
      final list = data['policies'] as List<dynamic>? ?? const [];
      setState(() {
        _termsVersion = data['termsVersion']?.toString() ?? _termsVersion;
        _privacyVersion = data['privacyPolicyVersion']?.toString() ?? _privacyVersion;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final pid = item['policyId']?.toString();
            if (pid != null) {
              _policyPayloads[pid] = item;
            }
          }
        }
      });
    } catch (_) {
      // Fallback safely to bundled policy metadata/versions when offline
    }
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

  Future<void> _submitConsent() async {
    if (!(_termsAccepted && _privacyAccepted) || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await auth.acceptLegalConsent(
      termsAccepted: _termsAccepted,
      privacyAccepted: _privacyAccepted,
      termsVersion: _termsVersion,
      privacyPolicyVersion: _privacyVersion,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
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
    final auth = Provider.of<AuthProvider>(context);
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final accent = isDark ? colors.secondary : colors.primary;
    final isRenewal = auth.consentStatus?.needsRenewal ?? false;
    final canContinue = _termsAccepted && _privacyAccepted && !_isSubmitting;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.consentScreenTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: l10n.logout,
            onPressed: _isSubmitting ? null : () => auth.logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? colors.selectedSurface : colors.softGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      child: Icon(Icons.gavel_rounded, size: 38, color: accent),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.consentHeading,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.consentDesc,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: colors.secondaryText,
                      height: 1.4,
                    ),
                  ),
                  if (isRenewal) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.warningBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.warningBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.update_rounded, color: colors.warningText),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.consentRenewalNotice,
                              style: TextStyle(
                                color: colors.warningText,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // 1. Terms & Conditions Mandatory Checkbox Card
                  _ConsentCheckboxCard(
                    key: const ValueKey('consent_terms_card'),
                    checkboxKey: const ValueKey('consent_terms_checkbox'),
                    value: _termsAccepted,
                    title: l10n.acceptTermsCheckbox,
                    versionLabel: l10n.policyVersionBadge(_termsVersion),
                    linkLabel: '${l10n.termsAndConditionsTitle} • ${l10n.viewDocumentLink}',
                    onChanged: (val) => setState(() => _termsAccepted = val ?? false),
                    onOpenDocument: () => _openPolicy(LegalDocumentType.termsAndConditions),
                  ),
                  const SizedBox(height: 12),

                  // 2. Privacy Policy Mandatory Checkbox Card
                  _ConsentCheckboxCard(
                    key: const ValueKey('consent_privacy_card'),
                    checkboxKey: const ValueKey('consent_privacy_checkbox'),
                    value: _privacyAccepted,
                    title: l10n.acceptPrivacyCheckbox,
                    versionLabel: l10n.policyVersionBadge(_privacyVersion),
                    linkLabel: '${l10n.privacyPolicyTitle} • ${l10n.viewDocumentLink}',
                    onChanged: (val) => setState(() => _privacyAccepted = val ?? false),
                    onOpenDocument: () => _openPolicy(LegalDocumentType.privacyPolicy),
                  ),
                  const SizedBox(height: 16),

                  // Reference Notices (AI Disclaimer & Farmer Guidelines)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.referenceDocumentsHeading,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: colors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              avatar: Icon(Icons.auto_awesome_outlined, size: 16, color: accent),
                              label: Text(l10n.aiDisclaimerTitle),
                              onPressed: () => _openPolicy(LegalDocumentType.aiDisclaimer),
                            ),
                            ActionChip(
                              avatar: Icon(Icons.menu_book_outlined, size: 16, color: accent),
                              label: Text(l10n.farmerGuidelinesTitle),
                              onPressed: () => _openPolicy(LegalDocumentType.farmerGuidelines),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.privacy_tip_outlined, size: 16, color: colors.mutedText),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                l10n.optionalPermissionsNote,
                                style: TextStyle(fontSize: 12, color: colors.mutedText, height: 1.35),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  ElevatedButton(
                    key: const ValueKey('consent_continue_button'),
                    onPressed: canContinue ? _submitConsent : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Theme.of(context).colorScheme.onPrimary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.savingConsentMsg,
                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          )
                        : Text(
                            l10n.acceptAndContinueBtn,
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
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

class _ConsentCheckboxCard extends StatelessWidget {
  final Key checkboxKey;
  final bool value;
  final String title;
  final String versionLabel;
  final String linkLabel;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onOpenDocument;

  const _ConsentCheckboxCard({
    super.key,
    required this.checkboxKey,
    required this.value,
    required this.title,
    required this.versionLabel,
    required this.linkLabel,
    required this.onChanged,
    required this.onOpenDocument,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final accent = isDark ? colors.secondary : colors.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 12, 10),
      decoration: BoxDecoration(
        color: value ? colors.selectedSurface : colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value ? colors.primary : colors.border,
          width: value ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CheckboxListTile(
            key: checkboxKey,
            value: value,
            onChanged: onChanged,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: colors.primary,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            title: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                versionLabel,
                style: TextStyle(fontSize: 11.5, color: colors.mutedText),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 48),
            child: InkWell(
              onTap: onOpenDocument,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.open_in_new, size: 14, color: accent),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        linkLabel,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: accent,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
