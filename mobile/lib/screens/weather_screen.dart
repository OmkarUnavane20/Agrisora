import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/weather_provider.dart';
import '../widgets/error_view.dart';

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wp = Provider.of<WeatherProvider>(context);
    final lang = Provider.of<LocaleProvider>(context).languageCode;
    final colors = AppTheme.colors(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weatherTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: l10n.useMyLocation,
            onPressed: () => wp.fetchWeather(lang: lang, requestGps: true),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refreshWeather,
            onPressed: () => wp.fetchWeather(lang: lang),
          ),
        ],
      ),
      body: wp.isLoading && wp.weatherData == null
          ? Center(child: CircularProgressIndicator(color: colors.primary))
          : wp.errorMessage != null && wp.weatherData == null
              ? ErrorView(
                  message: wp.errorMessage!,
                  onRetry: () => wp.fetchWeather(lang: lang),
                  retryLabel: l10n.retry,
                )
              : _buildWeatherBody(context, wp, l10n),
    );
  }

  Widget _buildWeatherBody(BuildContext context, WeatherProvider wp, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final data = wp.weatherData ?? {};
    final city = data['city'] ?? 'Local Field';
    final temp = data['temp'] ?? 28.5;
    final feelsLike = data['feels_like'] ?? 30.0;
    final condition = data['condition'] ?? 'Clear';
    final humidity = data['humidity'] ?? 65;
    final wind = data['wind_speed'] ?? 12.0;
    final pressure = data['pressure'] ?? 1012;
    final clouds = data['clouds'] ?? 40;
    final rainInfo = data['rain_forecast_24h'] ?? {};
    final bool rainExpected = rainInfo['expected'] == true;
    final int rainProb = rainInfo['probability'] ?? 20;
    final double rainAmount = (rainInfo['amount_mm'] as num?)?.toDouble() ?? 0.0;
    final List<dynamic> forecast = data['forecast'] ?? [];

    return RefreshIndicator(
      onRefresh: () async {
        final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
        await Provider.of<WeatherProvider>(context, listen: false).fetchWeather(lang: lang);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wp.locationNotice != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.warningBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.warningBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_off_outlined, color: colors.warningText, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        wp.locationNotice!,
                        style: TextStyle(fontSize: 12.5, color: colors.warningText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (wp.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.errorBorder),
                ),
                child: Text(
                  'Refresh failed: ${wp.errorMessage}',
                  style: TextStyle(fontSize: 12.5, color: colors.errorText),
                ),
              ),
            ],

            // Current Weather Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF388E3C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            city.toString(),
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.wb_sunny_rounded, size: 36, color: Colors.amberAccent),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "$temp°C",
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      condition.toString(),
                      style: const TextStyle(fontSize: 18, color: Colors.white70, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "${l10n.feelsLike}: $feelsLike°C",
                      style: const TextStyle(fontSize: 13, color: Colors.white60),
                    ),
                    const Divider(color: Colors.white24, height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Expanded(child: _buildMetric(Icons.water_drop, "$humidity%", l10n.humidity)),
                        Expanded(child: _buildMetric(Icons.air, "$wind km/h", l10n.windSpeed)),
                        Expanded(child: _buildMetric(Icons.speed, "$pressure hPa", l10n.airPressure)),
                        Expanded(child: _buildMetric(Icons.cloud, "$clouds%", l10n.cloudCover)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 24h Rain Warning Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: rainExpected
                    ? (AppTheme.isDark(context) ? const Color(0xFF1A2E3B) : Colors.blue.shade50)
                    : colors.softGreen,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: rainExpected
                      ? (AppTheme.isDark(context) ? const Color(0xFF39617D) : Colors.blue.shade300)
                      : colors.primary.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    rainExpected ? Icons.thunderstorm : Icons.check_circle_outline,
                    color: rainExpected
                        ? (AppTheme.isDark(context) ? const Color(0xFF64B5F6) : Colors.blue.shade800)
                        : colors.primary,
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
                                ? (AppTheme.isDark(context) ? const Color(0xFF90CAF9) : Colors.blue.shade900)
                                : colors.primaryText,
                          ),
                        ),
                        Text(
                          "${l10n.rainProbabilityLabel}: $rainProb% • ~$rainAmount mm",
                          style: TextStyle(fontSize: 12, color: colors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Text(
              l10n.fiveDayForecast,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 8),

            ...forecast.map((f) => _buildForecastRow(context, f, l10n)),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          textAlign: TextAlign.center,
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

  Widget _buildForecastRow(BuildContext context, dynamic f, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final day = f['day_name'] ?? '';
    final date = f['date'] ?? '';
    final condition = f['condition'] ?? 'Clear';
    final maxT = f['temp_max'] ?? 30.0;
    final minT = f['temp_min'] ?? 20.0;
    final rain = (f['rain_mm'] as num?)?.toDouble() ?? 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.14),
          child: Icon(Icons.wb_sunny_outlined, color: colors.primary, size: 22),
        ),
        title: Text(
          "$day ($date)",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: colors.primaryText,
          ),
        ),
        subtitle: Text(condition.toString(), style: TextStyle(color: colors.secondaryText, fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              "$maxT° / $minT°",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: colors.primaryText,
              ),
            ),
            if (rain > 0)
              Text(
                "🌧️ ${rain}mm",
                style: TextStyle(
                  color: AppTheme.isDark(context) ? const Color(0xFF64B5F6) : Colors.blue,
                  fontSize: 11,
                ),
              )
            else
              Text("☀️ ${l10n.noRainShort}", style: TextStyle(color: colors.secondaryText, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
