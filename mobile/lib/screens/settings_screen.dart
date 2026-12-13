import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/server_provider.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    final currentUrl = Provider.of<ServerProvider>(context, listen: false).baseUrl;
    _urlController = TextEditingController(text: currentUrl);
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
    final themeProvider = Provider.of<ThemeProvider>(context);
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
                      decoration: InputDecoration(
                        hintText: l10n.serverHint,
                        suffixIcon: IconButton(
                          icon: Icon(Icons.save, color: colors.primary),
                          onPressed: () {
                            serverProvider.updateBaseUrl(_urlController.text);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  l10n.save,
                                  style: TextStyle(color: Theme.of(context).colorScheme.onPrimary),
                                ),
                                backgroundColor: colors.primary,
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
                          onPressed: () {
                            _urlController.text = 'http://10.0.2.2:5000';
                            serverProvider.updateBaseUrl('http://10.0.2.2:5000');
                          },
                        ),
                        ActionChip(
                          label: Text(l10n.localhostChip),
                          onPressed: () {
                            _urlController.text = 'http://127.0.0.1:5000';
                            serverProvider.updateBaseUrl('http://127.0.0.1:5000');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: serverProvider.isConnecting ? null : () => serverProvider.testConnection(),
                      icon: serverProvider.isConnecting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.network_check),
                      label: Text(l10n.testConnection),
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
                                serverProvider.lastCheckSuccess! ? l10n.connectionSuccess : l10n.connectionFailed,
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

            // 4. About Section Card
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
