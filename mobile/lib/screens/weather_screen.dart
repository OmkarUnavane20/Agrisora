import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/weather_provider.dart';
import '../widgets/error_view.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  String? _loadedLang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = _currentLang(listen: true);
    if (_loadedLang != lang) {
      _loadedLang = lang;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Provider.of<WeatherProvider>(context, listen: false).fetchWeather(
          lang: lang,
          requestGps: true,
        );
      });
    }
  }

  String _currentLang({bool listen = false}) {
    try {
      return Provider.of<LocaleProvider>(context, listen: listen).languageCode;
    } catch (_) {
      return Localizations.localeOf(context).languageCode;
    }
  }

  IconData _weatherIconFromCode(dynamic iconCode, dynamic condCode) {
    final wmo = (condCode is num) ? condCode.toInt() : -1;
    if (wmo == 0 || wmo == 1) return Icons.wb_sunny_rounded;
    if (wmo == 2) return Icons.wb_cloudy_rounded;
    if (wmo == 3) return Icons.cloud_rounded;
    if (wmo == 45 || wmo == 48) return Icons.foggy;
    if (wmo >= 51 && wmo <= 67) return Icons.grain_rounded;
    if (wmo >= 80 && wmo <= 82) return Icons.water_drop_rounded;
    if (wmo >= 95) return Icons.thunderstorm_rounded;

    final icon = (iconCode ?? '').toString();
    if (icon.startsWith('01')) return Icons.wb_sunny_rounded;
    if (icon.startsWith('02') || icon.startsWith('03')) return Icons.wb_cloudy_rounded;
    if (icon.startsWith('04')) return Icons.cloud_rounded;
    if (icon.startsWith('09') || icon.startsWith('10')) return Icons.water_drop_rounded;
    if (icon.startsWith('11')) return Icons.thunderstorm_rounded;
    if (icon.startsWith('50')) return Icons.foggy;
    return Icons.wb_sunny_rounded;
  }

  String _localizedLocationMessage(AppLocalizations l10n, WeatherLocationIssue issue) {
    switch (issue) {
      case WeatherLocationIssue.gpsDisabled:
        return l10n.gpsDisabledMsg;
      case WeatherLocationIssue.permissionDenied:
        return l10n.permissionDeniedMsg;
      case WeatherLocationIssue.permissionDeniedForever:
        return l10n.permissionDeniedForeverMsg;
      case WeatherLocationIssue.locationTimeout:
        return l10n.locationTimeoutMsg;
      case WeatherLocationIssue.none:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wp = Provider.of<WeatherProvider>(context);
    final lang = _currentLang(listen: true);
    final colors = AppTheme.colors(context);

    Widget body;
    if (wp.isLoading && wp.weatherData == null) {
      body = Center(child: CircularProgressIndicator(color: colors.primary));
    } else if (wp.weatherData == null && wp.hasLocationIssue) {
      body = _buildGpsBlockedState(context, wp, l10n, lang);
    } else if (wp.errorMessage != null && wp.weatherData == null) {
      body = ErrorView(
        message: '${l10n.weatherUnavailable}\n${wp.errorMessage ?? l10n.weatherUnavailableHint}',
        onRetry: () => wp.refreshLocationAndWeather(lang: lang),
        retryLabel: l10n.refreshLocationButton,
      );
    } else if (wp.weatherData == null) {
      body = _buildGpsBlockedState(context, wp, l10n, lang);
    } else {
      body = _buildWeatherDashboard(context, wp, l10n, lang);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weatherTitle),
        actions: [
          IconButton(
            icon: wp.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.my_location),
            tooltip: l10n.refreshLocationButton,
            onPressed: wp.isLoading ? null : () => wp.refreshLocationAndWeather(lang: lang),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildGpsBlockedState(
    BuildContext context,
    WeatherProvider wp,
    AppLocalizations l10n,
    String lang,
  ) {
    final colors = AppTheme.colors(context);
    final issue = wp.hasLocationIssue ? wp.locationIssue : WeatherLocationIssue.locationTimeout;
    final msg = _localizedLocationMessage(l10n, issue);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: colors.warningBg,
                  child: Icon(Icons.location_off_rounded, size: 34, color: colors.warningText),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.detectedLocationLabel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  msg,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: colors.secondaryText, height: 1.4),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    if (issue == WeatherLocationIssue.gpsDisabled)
                      ElevatedButton.icon(
                        onPressed: () async {
                          await wp.openGpsSettings();
                          if (context.mounted) {
                            await wp.refreshLocationAndWeather(lang: lang);
                          }
                        },
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(l10n.enableGpsButton),
                      ),
                    if (issue == WeatherLocationIssue.permissionDeniedForever)
                      ElevatedButton.icon(
                        onPressed: () async {
                          await wp.openPermissionSettings();
                          if (context.mounted) {
                            await wp.refreshLocationAndWeather(lang: lang);
                          }
                        },
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(l10n.openSettingsButton),
                      ),
                    ElevatedButton.icon(
                      onPressed: () => wp.refreshLocationAndWeather(lang: lang),
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        issue == WeatherLocationIssue.permissionDenied
                            ? l10n.grantPermissionButton
                            : l10n.refreshLocationButton,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherDashboard(
    BuildContext context,
    WeatherProvider wp,
    AppLocalizations l10n,
    String lang,
  ) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final data = wp.weatherData ?? {};
    final locationMap = (data['location'] is Map)
        ? Map<String, dynamic>.from(data['location'] as Map)
        : <String, dynamic>{};

    final locality = (locationMap['locality']?.toString().trim().isNotEmpty ?? false)
        ? locationMap['locality'].toString()
        : (data['city']?.toString() ?? '');
    final taluka = locationMap['taluka']?.toString().trim() ?? '';
    final district = locationMap['district']?.toString().trim() ?? '';
    final state = locationMap['state']?.toString().trim() ?? '';
    final lat = (data['lat'] as num?)?.toDouble() ?? wp.currentLat;
    final lon = (data['lon'] as num?)?.toDouble() ?? wp.currentLon;

    final adminSubtitle = [
      if (taluka.isNotEmpty && taluka.toLowerCase() != locality.toLowerCase())
        '${l10n.talukaPrefix}: $taluka',
      if (district.isNotEmpty) '${l10n.districtPrefix}: $district',
      if (state.isNotEmpty) state,
    ].join(' • ');

    final updatedAt = wp.lastUpdated ?? DateTime.tryParse(data['updated_at']?.toString() ?? '');
    final updatedText = updatedAt != null
        ? '${l10n.lastUpdatedLabel}: ${DateFormat('dd MMM, hh:mm a').format(updatedAt.toLocal())}'
        : '';

    final temp = data['temp'] ?? '--';
    final feelsLike = data['feels_like'] ?? temp;
    final condition = (data['condition'] ?? '').toString();
    final humidity = data['humidity'] ?? '--';
    final wind = data['wind_speed'] ?? '--';
    final windDir = (data['wind_direction'] ?? '').toString();
    final pressure = data['pressure'] ?? '--';
    final rainfall = data['rainfall_mm'] ?? 0.0;
    final clouds = data['clouds'] ?? 0;
    final sunrise = (data['sunrise'] ?? '').toString();
    final sunset = (data['sunset'] ?? '').toString();
    final uvIndex = data['uv_index'];

    final rainInfo = (data['rain_forecast_24h'] is Map)
        ? Map<String, dynamic>.from(data['rain_forecast_24h'] as Map)
        : <String, dynamic>{};
    final bool rainExpected = rainInfo['expected'] == true;
    final int rainProb = (rainInfo['probability'] as num?)?.toInt() ?? 0;
    final double rainAmount = (rainInfo['amount_mm'] as num?)?.toDouble() ?? 0.0;

    final List<dynamic> hourly = (data['hourly_forecast'] as List<dynamic>?) ?? const [];
    final List<dynamic> forecast = (data['daily_forecast'] as List<dynamic>?) ??
        (data['forecast'] as List<dynamic>?) ??
        const [];
    final List<dynamic> warnings = (data['warnings'] as List<dynamic>?) ?? const [];
    final List<dynamic> insights = (data['agri_insights'] as List<dynamic>?) ?? const [];

    return RefreshIndicator(
      onRefresh: () => wp.refreshLocationAndWeather(lang: lang),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Detected GPS Location & Refresh Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: colors.softGreen,
                          child: Icon(Icons.location_on, color: colors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.detectedLocationLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                locality.isNotEmpty
                                    ? locality
                                    : (lat != null && lon != null
                                        ? '${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}'
                                        : ''),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: colors.primaryText,
                                ),
                              ),
                              if (adminSubtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  adminSubtitle,
                                  style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                                ),
                              ],
                              if (lat != null && lon != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'GPS: ${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}',
                                  style: TextStyle(fontSize: 11, color: colors.mutedText),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (updatedText.isNotEmpty)
                          Text(
                            updatedText,
                            style: TextStyle(fontSize: 11.5, color: colors.secondaryText),
                          ),
                        OutlinedButton.icon(
                          onPressed: wp.isLoading ? null : () => wp.refreshLocationAndWeather(lang: lang),
                          icon: const Icon(Icons.my_location, size: 16),
                          label: Text(l10n.refreshLocationButton, style: const TextStyle(fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            if (wp.hasLocationIssue) ...[
              const SizedBox(height: 10),
              _buildNoticeCard(
                context,
                icon: Icons.location_off_outlined,
                bg: colors.warningBg,
                border: colors.warningBorder,
                fg: colors.warningText,
                text: _localizedLocationMessage(l10n, wp.locationIssue),
                actionLabel: wp.locationIssue == WeatherLocationIssue.gpsDisabled
                    ? l10n.enableGpsButton
                    : (wp.locationIssue == WeatherLocationIssue.permissionDeniedForever
                        ? l10n.openSettingsButton
                        : l10n.grantPermissionButton),
                onAction: () {
                  if (wp.locationIssue == WeatherLocationIssue.gpsDisabled) {
                    wp.openGpsSettings();
                  } else if (wp.locationIssue == WeatherLocationIssue.permissionDeniedForever) {
                    wp.openPermissionSettings();
                  } else {
                    wp.refreshLocationAndWeather(lang: lang);
                  }
                },
              ),
            ],

            if (wp.errorMessage != null) ...[
              const SizedBox(height: 10),
              _buildNoticeCard(
                context,
                icon: Icons.error_outline,
                bg: colors.errorBg,
                border: colors.errorBorder,
                fg: colors.errorText,
                text: l10n.refreshFailedPrefix(wp.errorMessage!),
              ),
            ],

            const SizedBox(height: 12),

            // 2. Hero Current Weather Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF1E293B), Color(0xFF263B50)]
                      : const [Color(0xFF2E7D32), Color(0xFF388E3C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: isDark ? Border.all(color: colors.border) : null,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$temp°C',
                            style: const TextStyle(
                              fontSize: 44,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            condition,
                            style: TextStyle(
                              fontSize: 17,
                              color: isDark ? colors.secondary : Colors.white.withValues(alpha: 0.95),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${l10n.feelsLike}: $feelsLike°C',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark ? colors.mutedText : Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      Icon(
                        _weatherIconFromCode(data['icon'], data['condition_code']),
                        size: 56,
                        color: isDark ? colors.warningText : Colors.amberAccent,
                      ),
                    ],
                  ),
                  Divider(color: isDark ? colors.divider : Colors.white24, height: 24),
                  Row(
                    children: [
                      Expanded(child: _buildHeroMetric(Icons.water_drop, '$humidity%', l10n.humidity)),
                      Expanded(
                        child: _buildHeroMetric(
                          Icons.air,
                          '$wind km/h ${windDir.isNotEmpty ? windDir : ''}'.trim(),
                          l10n.windLabel,
                        ),
                      ),
                      Expanded(child: _buildHeroMetric(Icons.grain, '$rainfall mm', l10n.rainfallLabelShort)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildHeroMetric(Icons.speed, '$pressure hPa', l10n.airPressure)),
                      Expanded(child: _buildHeroMetric(Icons.cloud, '$clouds%', l10n.cloudCover)),
                      if (uvIndex != null)
                        Expanded(child: _buildHeroMetric(Icons.wb_sunny_outlined, '$uvIndex', l10n.uvIndexLabel))
                      else
                        Expanded(
                          child: _buildHeroMetric(
                            Icons.wb_twilight,
                            sunrise.isNotEmpty ? '$sunrise / $sunset' : '--',
                            l10n.sunriseLabel,
                          ),
                        ),
                    ],
                  ),
                  if (sunrise.isNotEmpty && sunset.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Text(
                          '☀️ ${l10n.sunriseLabel}: $sunrise',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          '🌇 ${l10n.sunsetLabel}: $sunset',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. 24h Rain Status Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: rainExpected
                    ? (isDark ? colors.infoBg : Colors.blue.shade50)
                    : colors.softGreen,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: rainExpected
                      ? (isDark ? colors.infoBorder : Colors.blue.shade300)
                      : (isDark ? colors.border : colors.primary.withValues(alpha: 0.45)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    rainExpected ? Icons.thunderstorm : Icons.check_circle_outline,
                    color: rainExpected ? (isDark ? colors.info : Colors.blue.shade800) : colors.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rainExpected ? l10n.rainExpected : l10n.noRainExpected,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: rainExpected
                                ? (isDark ? colors.infoText : Colors.blue.shade900)
                                : colors.primaryText,
                          ),
                        ),
                        Text(
                          '${l10n.rainProbabilityLabel}: $rainProb% • ~${rainAmount.toStringAsFixed(1)} mm',
                          style: TextStyle(fontSize: 12, color: colors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 4. Severe Weather Warnings (if any)
            if (warnings.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                l10n.weatherWarningsTitle,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              const SizedBox(height: 8),
              ...warnings.whereType<Map>().map((w) {
                final sev = (w['severity'] ?? 'info').toString();
                final isHigh = sev == 'high';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isHigh ? colors.errorBg : colors.warningBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isHigh ? colors.errorBorder : colors.warningBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: isHigh ? colors.errorText : colors.warningText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w['title']?.toString() ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isHigh ? colors.errorText : colors.warningText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              w['message']?.toString() ?? '',
                              style: TextStyle(fontSize: 12.5, color: colors.primaryText),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],

            // 5. Hourly 24h Forecast
            if (hourly.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                l10n.hourlyForecast24h,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 128,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: hourly.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final h = hourly[idx] as Map;
                    return Container(
                      width: 88,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            h['hour_label']?.toString() ?? '--:--',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colors.secondaryText,
                            ),
                          ),
                          Icon(
                            _weatherIconFromCode(h['icon'], h['condition_code']),
                            color: colors.primary,
                            size: 24,
                          ),
                          Text(
                            '${h['temp'] ?? '--'}°',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: colors.primaryText,
                            ),
                          ),
                          Text(
                            '💧 ${h['rain_prob'] ?? 0}%',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? colors.info : Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],

            // 6. 7-Day Daily Forecast
            if (forecast.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                l10n.sevenDayForecast,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              const SizedBox(height: 8),
              ...forecast.map((f) => _buildDailyRow(context, f, l10n)),
            ],

            // 7. Agriculture-Specific Weather Intelligence
            if (insights.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                l10n.agriWeatherIntelligence,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.forecastVsAdvisoryNote,
                style: TextStyle(fontSize: 12, color: colors.secondaryText),
              ),
              const SizedBox(height: 8),
              ...insights.whereType<Map>().map((item) => _buildAgriInsightCard(context, item)),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeCard(
    BuildContext context, {
    required IconData icon,
    required Color bg,
    required Color border,
    required Color fg,
    required String text,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 12.5, color: fg)),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }

  Widget _buildHeroMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 19),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDailyRow(BuildContext context, dynamic raw, AppLocalizations l10n) {
    final f = raw is Map ? raw : const {};
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final day = (f['day_name'] ?? '').toString();
    final date = (f['date'] ?? '').toString();
    final condition = (f['condition'] ?? '').toString();
    final maxT = f['temp_max'] ?? '--';
    final minT = f['temp_min'] ?? '--';
    final rainMm = (f['rain_mm'] as num?)?.toDouble() ?? 0.0;
    final rainProb = (f['rain_prob'] as num?)?.toInt() ?? 0;
    final wind = f['wind_speed'];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.14),
          child: Icon(_weatherIconFromCode(f['icon'], f['condition_code']), color: colors.primary, size: 22),
        ),
        title: Text(
          '$day ($date)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: colors.primaryText),
        ),
        subtitle: Text(
          [
            condition,
            if (wind != null) '$wind km/h',
            if (rainProb > 0) '$rainProb%',
          ].where((e) => e.isNotEmpty).join(' • '),
          style: TextStyle(color: colors.secondaryText, fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$maxT° / $minT°',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: colors.primaryText),
            ),
            if (rainMm > 0)
              Text(
                '🌧️ ${rainMm}mm',
                style: TextStyle(color: isDark ? colors.info : Colors.blue, fontSize: 11),
              )
            else
              Text('☀️ ${l10n.noRainShort}', style: TextStyle(color: colors.secondaryText, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildAgriInsightCard(BuildContext context, Map item) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final status = (item['status'] ?? 'info').toString();

    final Color accent;
    final IconData icon;
    switch (status) {
      case 'alert':
        accent = colors.errorText;
        icon = Icons.warning_rounded;
        break;
      case 'caution':
        accent = isDark ? colors.warningText : Colors.orange.shade800;
        icon = Icons.info_outline;
        break;
      case 'good':
        accent = colors.primary;
        icon = Icons.check_circle_outline;
        break;
      default:
        accent = isDark ? colors.info : Colors.blue.shade700;
        icon = Icons.eco_outlined;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: accent.withValues(alpha: 0.14),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title']?.toString() ?? '',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['recommendation']?.toString() ?? '',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: colors.primaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['reason']?.toString() ?? '',
                    style: TextStyle(fontSize: 12.5, color: colors.secondaryText, height: 1.35),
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
