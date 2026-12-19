import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/legal_policies_data.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';

class LegalPolicyViewerScreen extends StatelessWidget {
  final LegalDocumentType documentType;
  final Map<String, dynamic>? serverPolicyPayload;

  const LegalPolicyViewerScreen({
    super.key,
    required this.documentType,
    this.serverPolicyPayload,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final lang = Provider.of<LocaleProvider>(context).languageCode;

    final doc = LegalPoliciesRepository.getDocument(
      documentType,
      lang,
      serverPolicyPayload: serverPolicyPayload,
    );

    final accent = isDark ? colors.secondary : colors.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(doc.title),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? colors.selectedSurface : colors.softGreen,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.policy_outlined, color: accent),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                doc.title,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _MetaBadge(
                              label: l10n.policyVersionBadge(doc.version),
                              color: colors.primary,
                            ),
                            _MetaBadge(
                              label: l10n.effectiveDateBadge(doc.effectiveDate),
                              color: accent,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (doc.serverOverrideBody != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        doc.serverOverrideBody!,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    for (final section in doc.sections)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.heading,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                section.body,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.5,
                                  color: colors.primaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.support_agent_outlined, size: 20, color: accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.grievanceContactLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colors.secondaryText,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                LegalPoliciesRepository.grievanceEmail,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: colors.primaryText,
                                ),
                              ),
                            ],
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
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
