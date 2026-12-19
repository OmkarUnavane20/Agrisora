import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/server_provider.dart';
import '../utils/notification_helper.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;

  const ProfileScreen({super.key, this.onOpenDrawer});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isRefreshing = false;
  bool _isUploadingPhoto = false;
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProfile();
    });
  }

  Future<void> _refreshProfile() async {
    setState(() => _isRefreshing = true);
    try {
      await Provider.of<AuthProvider>(context, listen: false).checkCurrentUser();
      final notifRes = await ApiClient.get('/api/notifications').catchError((_) => <String, dynamic>{});
      if (!mounted) return;
      final notifData = notifRes['data'] as Map<String, dynamic>?;
      setState(() {
        _unreadNotifications = (notifData?['unread_count'] as num?)?.toInt() ?? 0;
      });
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final l10n = AppLocalizations.of(context)!;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(l10n.takeProfilePhoto),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.chooseFromGallery),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _isUploadingPhoto = true);
      await Provider.of<AuthProvider>(context, listen: false)
          .uploadProfilePhoto(File(picked.path));
      if (!mounted) return;
      NotificationHelper.show(context, l10n.profilePhotoUpdatedMsg);
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _showEditProfileDialog(UserModel user) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );

    if (updated == true && mounted) {
      NotificationHelper.show(context, AppLocalizations.of(context)!.profileUpdatedMsg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final auth = Provider.of<AuthProvider>(context);
    final baseUrl = Provider.of<ServerProvider>(context).baseUrl;
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: widget.onOpenDrawer,
              )
            : null,
        title: Text(l10n.profileTitle),
        actions: [
          if (user != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editProfile,
              onPressed: () => _showEditProfileDialog(user),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refreshLabel,
            onPressed: _refreshProfile,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _isRefreshing && user == null
                  ? Center(child: CircularProgressIndicator(color: colors.primary))
                  : user == null
                      ? _message(Icons.person_off_outlined, l10n.profileUnavailable)
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 24,
                                        horizontal: 20,
                                      ),
                                      child: Column(
                                        children: [
                                          Stack(
                                            alignment: Alignment.bottomRight,
                                            children: [
                                              CircleAvatar(
                                                radius: 46,
                                                backgroundColor:
                                                    colors.primary.withValues(alpha: 0.14),
                                                backgroundImage: (user.photoUrl != null &&
                                                        user.photoUrl!.isNotEmpty)
                                                    ? NetworkImage(
                                                        user.photoUrl!.startsWith('http')
                                                            ? user.photoUrl!
                                                            : '$baseUrl${user.photoUrl}',
                                                      )
                                                    : null,
                                                child: _isUploadingPhoto
                                                    ? CircularProgressIndicator(
                                                        color: colors.primary,
                                                        strokeWidth: 2,
                                                      )
                                                    : (user.photoUrl == null ||
                                                            user.photoUrl!.isEmpty)
                                                        ? Icon(
                                                            Icons.person,
                                                            size: 48,
                                                            color: colors.primary,
                                                          )
                                                        : null,
                                              ),
                                              Material(
                                                color: colors.primary,
                                                shape: const CircleBorder(),
                                                child: InkWell(
                                                  customBorder: const CircleBorder(),
                                                  onTap: _isUploadingPhoto
                                                      ? null
                                                      : _pickAndUploadPhoto,
                                                  child: Padding(
                                                    padding: const EdgeInsets.all(6),
                                                    child: Icon(
                                                      Icons.camera_alt,
                                                      size: 16,
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onPrimary,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            user.name,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: colors.primaryText,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            user.email,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: colors.secondaryText,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colors.softGreen,
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(
                                                color: colors.primary.withValues(alpha: 0.6),
                                              ),
                                            ),
                                            child: Text(
                                              user.role.toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: colors.primary,
                                                letterSpacing: 0.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Card(
                                    elevation: 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                l10n.accountInformation,
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              TextButton.icon(
                                                onPressed: () => _showEditProfileDialog(user),
                                                icon: const Icon(Icons.edit, size: 16),
                                                label: Text(l10n.editLabel),
                                              ),
                                            ],
                                          ),
                                          _detail(Icons.badge_outlined, l10n.fullNameLabel, user.name),
                                          _detail(Icons.email_outlined, l10n.emailLabel, user.email),
                                          _detail(
                                            Icons.phone_outlined,
                                            l10n.mobileLabel,
                                            (user.mobile != null && user.mobile!.isNotEmpty)
                                                ? user.mobile!
                                                : l10n.notProvided,
                                          ),
                                          _detail(
                                            Icons.location_on_outlined,
                                            l10n.locationLabel,
                                            [
                                              user.village,
                                              user.taluka,
                                              user.district,
                                              user.state,
                                            ]
                                                .where((s) => s != null && s.isNotEmpty)
                                                .join(', '),
                                          ),
                                          if (user.farmAreaAcres != null)
                                            _detail(
                                              Icons.landscape_outlined,
                                              l10n.farmAreaLabel,
                                              '${user.farmAreaAcres}',
                                            ),
                                          _detail(
                                            Icons.verified_user_outlined,
                                            l10n.statusLabel,
                                            user.status.toUpperCase(),
                                          ),
                                          _detail(Icons.fingerprint, l10n.accountId, user.uid),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Card(
                                    child: Column(
                                      children: [
                                        ListTile(
                                          leading: Icon(
                                            Icons.notifications_outlined,
                                            color: colors.primary,
                                          ),
                                          title: Text(l10n.notificationsAndReminders),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (_unreadNotifications > 0)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: colors.primary,
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Text(
                                                    '$_unreadNotifications',
                                                    style: TextStyle(
                                                      color: Theme.of(context)
                                                          .colorScheme
                                                          .onPrimary,
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              const SizedBox(width: 4),
                                              const Icon(Icons.chevron_right),
                                            ],
                                          ),
                                          onTap: () async {
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) => const NotificationsScreen(),
                                              ),
                                            );
                                            _refreshProfile();
                                          },
                                        ),
                                        const Divider(height: 1),
                                        ListTile(
                                          leading: Icon(Icons.settings_outlined, color: colors.primary),
                                          title: Text(l10n.settingsTitle),
                                          trailing: const Icon(Icons.chevron_right),
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => const SettingsScreen(),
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
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _confirmLogout,
                    icon: const Icon(Icons.logout),
                    label: Text(l10n.logout),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.isDark(context) ? colors.errorText : Colors.red.shade700,
                      foregroundColor: AppTheme.isDark(context) ? const Color(0xFF0F172A) : Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final l10n = AppLocalizations.of(context)!;
    final isDark = AppTheme.isDark(context);
    final colors = AppTheme.colors(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? colors.errorText : Colors.red.shade700,
              foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            ),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.logout();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Widget _detail(IconData icon, String label, String value) {
    final colors = AppTheme.colors(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: colors.secondaryText)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colors.primaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(IconData icon, String message) {
    final colors = AppTheme.colors(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: colors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: colors.primaryText)),
          ],
        ),
      ),
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  final UserModel user;

  const _EditProfileDialog({required this.user});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _villageCtrl;
  late final TextEditingController _talukaCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _farmAreaCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user.name);
    _mobileCtrl = TextEditingController(text: widget.user.mobile ?? '');
    _villageCtrl = TextEditingController(text: widget.user.village ?? '');
    _talukaCtrl = TextEditingController(text: widget.user.taluka ?? '');
    _districtCtrl = TextEditingController(text: widget.user.district ?? '');
    _stateCtrl = TextEditingController(text: widget.user.state);
    _farmAreaCtrl = TextEditingController(
      text: widget.user.farmAreaAcres != null ? '${widget.user.farmAreaAcres}' : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _villageCtrl.dispose();
    _talukaCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    _farmAreaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final rawArea = _farmAreaCtrl.text.trim();
    final farmArea = rawArea.isNotEmpty ? double.tryParse(rawArea) : null;
    try {
      await Provider.of<AuthProvider>(context, listen: false).updateProfile(
        name: _nameCtrl.text.trim(),
        mobile: _mobileCtrl.text.replaceAll(RegExp(r'[\s\-]'), '').trim(),
        village: _villageCtrl.text.trim(),
        taluka: _talukaCtrl.text.trim(),
        district: _districtCtrl.text.trim(),
        state: _stateCtrl.text.trim(),
        farmAreaAcres: farmArea,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        NotificationHelper.show(context, e.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.editProfile),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.fullNameRequiredLabel),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return l10n.requiredField;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _mobileCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: l10n.mobileRequiredLabel),
                validator: (v) {
                  final cleaned = (v ?? '').replaceAll(RegExp(r'[\s\-]'), '').trim();
                  if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(cleaned)) {
                    return l10n.mobileInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _villageCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.villageRequiredLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _talukaCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.talukaLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _districtCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.districtLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _stateCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: l10n.stateLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _farmAreaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.farmAreaLabel),
                validator: (v) {
                  final txt = (v ?? '').trim();
                  if (txt.isEmpty) return null;
                  final val = double.tryParse(txt);
                  if (val == null || val <= 0 || val > 100000) {
                    return l10n.invalidFarmAreaErr;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.save),
        ),
      ],
    );
  }
}
