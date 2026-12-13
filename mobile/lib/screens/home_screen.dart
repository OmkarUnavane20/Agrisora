import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/weather_provider.dart';
import 'chatbot_screen.dart';
import 'crop_screen.dart';
import 'disease_screen.dart';
import 'expenses_screen.dart';
import 'irrigation_screen.dart';
import 'marketplace_screen.dart';
import 'notifications_screen.dart';
import 'price_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'weather_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenDrawer;

  const HomeScreen({super.key, this.onOpenDrawer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _lastLang;
  int _unreadNotifications = 0;
  int _savedCropsCount = 0;
  int _activeSchedulesCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshDashboard();
    });
  }

  Future<void> _refreshDashboard() async {
    if (!mounted) return;
    final loc = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    _lastLang = loc;
    final weatherFuture = Provider.of<WeatherProvider>(context, listen: false)
        .fetchWeather(lang: loc, requestGps: true);
    final summaryFuture = _loadQuickCounts();
    await Future.wait([weatherFuture, summaryFuture]);
  }

  Future<void> _loadQuickCounts() async {
    try {
      final results = await Future.wait([
        ApiClient.get('/api/notifications').catchError((_) => <String, dynamic>{}),
        ApiClient.get('/api/crop/saved').catchError((_) => <String, dynamic>{}),
        ApiClient.get('/api/irrigation/schedules').catchError((_) => <String, dynamic>{}),
      ]);
      if (!mounted) return;
      final notifData = results[0]['data'] as Map<String, dynamic>?;
      final cropsList = results[1]['data'] as List<dynamic>?;
      final schedList = results[2]['data'] as List<dynamic>?;
      setState(() {
        _unreadNotifications = (notifData?['unread_count'] as num?)?.toInt() ?? 0;
        _savedCropsCount = cropsList?.length ?? 0;
        _activeSchedulesCount =
            schedList?.where((s) => (s as Map?)?['is_completed'] != true).length ?? 0;
      });
    } catch (_) {
      // Non-fatal dashboard counts
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final weatherProv = Provider.of<WeatherProvider>(context);
    final authProv = Provider.of<AuthProvider>(context);
    final currentLang = Provider.of<LocaleProvider>(context).languageCode;
    final colors = AppTheme.colors(context);
    final user = authProv.currentUser;

    if (_lastLang != null && _lastLang != currentLang) {
      _lastLang = currentLang;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Provider.of<WeatherProvider>(context, listen: false).fetchWeather(lang: currentLang);
        }
      });
    }

    final locationParts = [user?.village, user?.district, user?.state]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(', ');

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: widget.onOpenDrawer != null
            ? IconButton(
                icon: const Icon(Icons.menu, size: 26),
                onPressed: widget.onOpenDrawer,
              )
            : IconButton(
                icon: const Icon(Icons.person_outline, size: 26),
                tooltip: l10n.profileTitle,
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  );
                  _loadQuickCounts();
                },
              ),
        title: Text(
          l10n.appTitle,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.4,
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, size: 25),
                tooltip: l10n.notifications,
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  );
                  _loadQuickCounts();
                },
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.isDark(context) ? colors.errorText : Colors.red.shade600,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _unreadNotifications > 9 ? '9+' : '$_unreadNotifications',
                      style: TextStyle(
                        color: AppTheme.isDark(context) ? const Color(0xFF0F172A) : Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.settings, size: 25),
            tooltip: l10n.settings,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshDashboard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Personalized Farmer Welcome Header
              Text(
                user != null && user.name.isNotEmpty
                    ? '${l10n.welcomeFarmer}, ${user.name}'
                    : l10n.welcomeFarmer,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              if (locationParts.isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 14, color: colors.secondaryText),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locationParts,
                        style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              // Weather Summary Card
              _buildWeatherSummary(context, l10n, weatherProv),

              const SizedBox(height: 12),

              // Quick Status Strip (Saved Crops & Watering Reminders)
              Row(
                children: [
                  Expanded(
                    child: _QuickStatTile(
                      icon: Icons.spa_outlined,
                      label: l10n.savedCrops,
                      value: '$_savedCropsCount',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CropScreen(initialTab: 1)),
                        );
                        _loadQuickCounts();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickStatTile(
                      icon: Icons.schedule,
                      label: l10n.wateringTasks,
                      value: '$_activeSchedulesCount',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const IrrigationScreen()),
                        );
                        _loadQuickCounts();
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              Text(
                l10n.exploreModules,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(height: 12),

              // All AgroSmart Modules Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.0,
                children: [
                  _buildModuleCard(
                    title: l10n.cropRecommendation,
                    icon: Icons.grass,
                    color: AppTheme.isDark(context)
                        ? colors.primary
                        : const Color(0xFF2E7D32),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CropScreen()),
                      );
                      _loadQuickCounts();
                    },
                  ),
                  _buildModuleCard(
                    title: l10n.diseaseDetection,
                    icon: Icons.camera_alt,
                    color: AppTheme.isDark(context)
                        ? colors.errorText
                        : const Color(0xFFC62828),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DiseaseScreen()),
                    ),
                  ),
                  _buildModuleCard(
                    title: l10n.aiChatbot,
                    icon: Icons.chat,
                    color: AppTheme.isDark(context)
                        ? colors.secondary
                        : const Color(0xFF6A1B9A),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ChatbotScreen()),
                    ),
                  ),
                  _buildModuleCard(
                    title: l10n.irrigationAssistance,
                    icon: Icons.water_drop,
                    color: AppTheme.isDark(context)
                        ? colors.info
                        : const Color(0xFF0277BD),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const IrrigationScreen()),
                      );
                      _loadQuickCounts();
                    },
                  ),
                  _buildModuleCard(
                    title: l10n.weatherForecast,
                    icon: Icons.wb_sunny,
                    color: AppTheme.isDark(context)
                        ? colors.warningText
                        : const Color(0xFFF9A825),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WeatherScreen()),
                    ),
                  ),
                  _buildModuleCard(
                    title: l10n.pricePrediction,
                    icon: Icons.trending_up,
                    color: AppTheme.isDark(context)
                        ? const Color(0xFFFB923C)
                        : const Color(0xFFE65100),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PriceScreen()),
                    ),
                  ),
                  _buildModuleCard(
                    title: l10n.expensesProfit,
                    icon: Icons.account_balance_wallet,
                    color: AppTheme.isDark(context)
                        ? colors.softEmerald
                        : const Color(0xFF00695C),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ExpensesScreen()),
                    ),
                  ),
                  _buildModuleCard(
                    title: l10n.farmerMarketplace,
                    icon: Icons.storefront,
                    color: AppTheme.isDark(context)
                        ? colors.lightAccent
                        : const Color(0xFF4E342E),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const MarketplaceScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherSummary(
    BuildContext context,
    AppLocalizations l10n,
    WeatherProvider wp,
  ) {
    final colors = AppTheme.colors(context);
    if (wp.isLoading && wp.weatherData == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Text(l10n.loading, style: TextStyle(color: colors.primaryText)),
            ],
          ),
        ),
      );
    }

    final data = wp.weatherData;
    if (data == null) {
      String detail;
      if (wp.locationIssue == WeatherLocationIssue.gpsDisabled) {
        detail = l10n.gpsDisabledMsg;
      } else if (wp.locationIssue == WeatherLocationIssue.permissionDenied) {
        detail = l10n.permissionDeniedMsg;
      } else if (wp.locationIssue == WeatherLocationIssue.permissionDeniedForever) {
        detail = l10n.permissionDeniedForeverMsg;
      } else if (wp.locationIssue == WeatherLocationIssue.locationTimeout) {
        detail = l10n.locationTimeoutMsg;
      } else {
        detail = wp.errorMessage ?? l10n.weatherUnavailableHint;
      }
      return Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherScreen())),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(
                  wp.hasLocationIssue ? Icons.location_off_outlined : Icons.cloud_off_outlined,
                  color: wp.hasLocationIssue ? colors.warningText : colors.errorText,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wp.hasLocationIssue ? l10n.detectedLocationLabel : l10n.weatherUnavailable,
                        style: TextStyle(fontWeight: FontWeight.bold, color: colors.primaryText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        style: TextStyle(fontSize: 12, color: colors.secondaryText),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _refreshDashboard,
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final locationMap = data['location'] is Map ? data['location'] as Map : const {};
    final temp = "${data['temp']}°C";
    final condition = data['condition'] ?? "";
    final humidity = "${data['humidity']}%";
    final city = (locationMap['display_name']?.toString().trim().isNotEmpty ?? false)
        ? locationMap['display_name']
        : (data['city'] ?? '');
    final rainInfo = data['rain_forecast_24h'];
    final bool rainExpected = rainInfo != null && rainInfo['expected'] == true;

    final isDark = AppTheme.isDark(context);
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WeatherScreen())),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF1E293B), Color(0xFF263B50)]
                : const [Color(0xFF2E7D32), Color(0xFF43A047)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: isDark ? Border.all(color: colors.border, width: 1) : null,
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.28)
                  : Colors.green.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        city.toString(),
                        style: TextStyle(
                          color: isDark ? colors.secondaryText : Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        temp,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        condition.toString(),
                        style: TextStyle(
                          color: isDark ? colors.secondary : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.cloud_queue,
                      size: 48,
                      color: isDark ? colors.info : Colors.white,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${l10n.humidity}: $humidity",
                      style: TextStyle(
                        color: isDark ? colors.mutedText : Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Divider(color: isDark ? colors.divider : Colors.white24, height: 20),
            Row(
              children: [
                Icon(
                  rainExpected ? Icons.umbrella : Icons.wb_sunny_outlined,
                  size: 18,
                  color: rainExpected
                      ? (isDark ? colors.info : Colors.lightBlueAccent)
                      : (isDark ? colors.warningText : Colors.amberAccent),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rainExpected ? l10n.rainExpected : l10n.noRainExpected,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: isDark ? colors.secondary : Colors.white70,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colors = AppTheme.colors(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 34, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _QuickStatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: colors.softGreen,
              child: Icon(icon, size: 20, color: colors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(fontSize: 11.5, color: colors.secondaryText),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
