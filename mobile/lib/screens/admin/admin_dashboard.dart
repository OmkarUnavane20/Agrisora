import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../utils/notification_helper.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  List<UserModel> _allFarmers = [];
  List<UserModel> _filteredFarmers = [];
  Map<String, int> _metrics = {
    'total_farmers': 0,
    'active_farmers': 0,
    'disabled_farmers': 0,
  };

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredFarmers = List.from(_allFarmers);
      } else {
        _filteredFarmers = _allFarmers.where((farmer) {
          final name = farmer.name.toLowerCase();
          final email = farmer.email.toLowerCase();
          final mobile = (farmer.mobile ?? '').toLowerCase();
          final district = (farmer.district ?? '').toLowerCase();
          return name.contains(query) ||
              email.contains(query) ||
              mobile.contains(query) ||
              district.contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final farmers = await _authService.fetchFarmers();
      final metrics = await _authService.fetchAdminMetrics();

      if (!mounted) return;
      setState(() {
        _allFarmers = farmers;
        _filteredFarmers = List.from(farmers);
        _metrics = metrics;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFarmerStatus(UserModel farmer) async {
    final l10n = AppLocalizations.of(context)!;
    final newStatus = farmer.isActive ? 'disabled' : 'active';
    final actionName = farmer.isActive ? l10n.disabledLabel : l10n.activeLabel;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(actionName),
        content: Text(
          farmer.isActive
              ? l10n.confirmDisableAccount(farmer.name)
              : l10n.confirmEnableAccount(farmer.name),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: farmer.isActive ? Colors.red.shade700 : AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.okLabel),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _authService.updateFarmerStatus(farmer.uid, newStatus);
      if (!mounted) return;
      NotificationHelper.show(
        context,
        farmer.isActive ? l10n.farmerDisabledMsg : l10n.farmerEnabledMsg,
        isError: false,
      );
      _loadDashboardData();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = Provider.of<AuthProvider>(context);
    final admin = auth.currentUser;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminDashboardTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refreshData,
            onPressed: _loadDashboardData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.logout,
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l10n.confirmLogoutTitle),
                  content: Text(l10n.adminConfirmLogout),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.logout),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await auth.logout();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Admin Greeting Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: colors.primary.withValues(alpha: 0.14),
                        child: Icon(Icons.shield, color: colors.primary, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              admin?.name ?? 'Agrisora Admin',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: colors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              admin?.email ?? 'admin@agrisora.app',
                              style: TextStyle(fontSize: 12, color: colors.secondaryText),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.softGreen,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.primary.withValues(alpha: 0.6)),
                        ),
                        child: Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Metrics Row
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        title: l10n.totalFarmers,
                        value: _metrics['total_farmers']?.toString() ?? '0',
                        icon: Icons.people_outline,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        title: l10n.activeLabel,
                        value: _metrics['active_farmers']?.toString() ?? '0',
                        icon: Icons.check_circle_outline,
                        color: colors.secondary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        title: l10n.disabledLabel,
                        value: _metrics['disabled_farmers']?.toString() ?? '0',
                        icon: Icons.pause_circle_outline,
                        color: isDark ? colors.accent : Colors.orange.shade800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l10n.searchFarmersHint,
                    prefixIcon: Icon(Icons.search, color: colors.primary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: colors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Farmers Section Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.registeredFarmersCount(_filteredFarmers.length),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                    if (_isLoading)
                      SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Farmer List
                if (_isLoading && _allFarmers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator(color: colors.primary)),
                  )
                else if (_error != null && _allFarmers.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.errorBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.errorBorder),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.error_outline, color: colors.errorText, size: 36),
                        const SizedBox(height: 8),
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colors.errorText)),
                        const SizedBox(height: 12),
                        ElevatedButton(onPressed: _loadDashboardData, child: Text(l10n.retry)),
                      ],
                    ),
                  )
                else if (_filteredFarmers.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(Icons.person_search_outlined, size: 48, color: colors.secondaryText.withValues(alpha: 0.7)),
                        const SizedBox(height: 12),
                        Text(
                          l10n.noFarmersMatch,
                          style: TextStyle(color: colors.secondaryText),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _filteredFarmers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, index) {
                      final farmer = _filteredFarmers[index];
                      return _FarmerItemCard(
                        farmer: farmer,
                        onToggleStatus: () => _toggleFarmerStatus(farmer),
                      );
                    },
                  ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(fontSize: 11, color: colors.secondaryText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _FarmerItemCard extends StatelessWidget {
  final UserModel farmer;
  final VoidCallback onToggleStatus;

  const _FarmerItemCard({
    required this.farmer,
    required this.onToggleStatus,
  });

  Widget _buildToggleButton(BuildContext context, AgroColors colors, bool isActive) {
    final l10n = AppLocalizations.of(context)!;
    return InkWell(
      onTap: onToggleStatus,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? colors.errorBg : colors.softGreen,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? colors.errorBorder : colors.primary.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          isActive ? l10n.disabledLabel : l10n.activeLabel,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isActive ? colors.errorText : colors.primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isActive = farmer.isActive;
    final colors = AppTheme.colors(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? colors.border : colors.errorBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: isActive
                    ? colors.primary.withValues(alpha: 0.14)
                    : colors.errorBg,
                child: Icon(
                  Icons.person,
                  color: isActive ? colors.primary : colors.errorText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farmer.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      farmer.email,
                      style: TextStyle(fontSize: 12, color: colors.secondaryText),
                    ),
                    if (farmer.mobile != null && farmer.mobile!.isNotEmpty)
                      Text(
                        'Mobile: ${farmer.mobile}',
                        style: TextStyle(fontSize: 12, color: colors.secondaryText),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isActive ? colors.softGreen : colors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive ? colors.primary.withValues(alpha: 0.6) : colors.errorBorder,
                  ),
                ),
                child: Text(
                  isActive ? l10n.activeLabel : l10n.disabledLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isActive ? colors.primary : colors.errorText,
                  ),
                ),
              ),
            ],
          ),
          if ((farmer.village?.isNotEmpty == true) || (farmer.district?.isNotEmpty == true)) ...[
            const Divider(height: 18),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: colors.secondaryText),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    [farmer.village, farmer.district, farmer.state]
                        .where((s) => s != null && s.isNotEmpty)
                        .join(', '),
                    style: TextStyle(fontSize: 11.5, color: colors.secondaryText),
                  ),
                ),
                _buildToggleButton(context, colors, isActive),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: _buildToggleButton(context, colors, isActive),
            ),
          ],
        ],
      ),
    );
  }
}
