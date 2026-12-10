import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../providers/locale_provider.dart';
import '../providers/weather_provider.dart';
import '../widgets/disclaimer_banner.dart';

class CropScreen extends StatefulWidget {
  const CropScreen({super.key});

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  double _n = 80;
  double _p = 45;
  double _k = 40;
  double _temp = 26.0;
  double _hum = 75.0;
  double _ph = 6.5;
  double _rain = 150.0;

  bool _isLoading = false;
  String? _errorMessage;
  List<dynamic>? _topCrops;
  String? _disclaimer;

  void _autoFillFromWeather() {
    final wp = Provider.of<WeatherProvider>(context, listen: false);
    final data = wp.weatherData;
    if (data != null) {
      setState(() {
        _temp = (data['temp'] as num).toDouble();
        _hum = (data['humidity'] as num).toDouble();
        final rainInfo = data['rain_forecast_24h'];
        if (rainInfo != null && rainInfo['amount_mm'] != null) {
          _rain = (rainInfo['amount_mm'] as num).toDouble() * 10;
          if (_rain < 20) _rain = 90; // Agronomic sensible season baseline
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Auto-filled weather: Temp: $_temp°C, Humidity: $_hum%"),
          backgroundColor: AppTheme.primaryGreen,
        ),
      );
    } else {
      wp.fetchWeather().then((_) {
        _autoFillFromWeather();
      });
    }
  }

  Future<void> _submitRecommendation() async {
    final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _topCrops = null;
    });

    try {
      final res = await ApiClient.post('/api/crop/recommend', {
        'N': _n,
        'P': _p,
        'K': _k,
        'temperature': _temp,
        'humidity': _hum,
        'ph': _ph,
        'rainfall': _rain,
        'lang': lang,
      });

      if (res['success'] == true) {
        setState(() {
          _topCrops = res['data']['top_crops'];
          _disclaimer = res['data']['disclaimer'];
        });
      } else {
        setState(() {
          _errorMessage = res['error'] ?? 'Failed to get recommendation';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.cropRecTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.cropRecSubtitle,
              style: TextStyle(fontSize: 14, color: colors.secondaryText),
            ),
            const SizedBox(height: 12),

            // Soil Nutrients Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.science, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.soilNutrients,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    _buildSlider(
                      label: l10n.nitrogen,
                      value: _n,
                      min: 0,
                      max: 200,
                      unit: "kg/ha",
                      onChanged: (v) => setState(() => _n = v),
                    ),
                    _buildSlider(
                      label: l10n.phosphorus,
                      value: _p,
                      min: 5,
                      max: 150,
                      unit: "kg/ha",
                      onChanged: (v) => setState(() => _p = v),
                    ),
                    _buildSlider(
                      label: l10n.potassium,
                      value: _k,
                      min: 5,
                      max: 210,
                      unit: "kg/ha",
                      onChanged: (v) => setState(() => _k = v),
                    ),
                    _buildSlider(
                      label: l10n.soilPh,
                      value: _ph,
                      min: 3.5,
                      max: 9.5,
                      divisions: 60,
                      unit: "pH",
                      onChanged: (v) => setState(() => _ph = v),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Climate Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final title = Row(
                          children: [
                            const Icon(Icons.wb_sunny, color: Colors.amber),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.environmentalFactors,
                                maxLines: constraints.maxWidth < 420 ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        );
                        final weatherButton = TextButton.icon(
                          onPressed: _autoFillFromWeather,
                          icon: const Icon(Icons.cloud_download, size: 18),
                          label: Text(
                            l10n.autoFillWeather,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        );

                        if (constraints.maxWidth < 420) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              title,
                              Align(alignment: Alignment.centerRight, child: weatherButton),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(child: title),
                            const SizedBox(width: 8),
                            weatherButton,
                          ],
                        );
                      },
                    ),
                    const Divider(height: 16),
                    _buildSlider(
                      label: l10n.tempLabel,
                      value: _temp,
                      min: 8,
                      max: 45,
                      unit: "°C",
                      onChanged: (v) => setState(() => _temp = v),
                    ),
                    _buildSlider(
                      label: l10n.humidityLabel,
                      value: _hum,
                      min: 10,
                      max: 100,
                      unit: "%",
                      onChanged: (v) => setState(() => _hum = v),
                    ),
                    _buildSlider(
                      label: l10n.rainfallLabel,
                      value: _rain,
                      min: 20,
                      max: 300,
                      unit: "mm",
                      onChanged: (v) => setState(() => _rain = v),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submitRecommendation,
              child: _isLoading
                  ? SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.onPrimary,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(l10n.recommendButton),
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.errorBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.errorBorder),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: colors.errorText, fontWeight: FontWeight.w500),
                ),
              ),
            ],

            // Results Section
            if (_topCrops != null && _topCrops!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                l10n.topRecommendedCrops,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primary),
              ),
              const SizedBox(height: 8),
              ..._topCrops!.map((c) => _buildCropResultCard(c, l10n)),
              if (_disclaimer != null) DisclaimerBanner(text: _disclaimer!),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String unit,
    int? divisions,
    required ValueChanged<double> onChanged,
  }) {
    final colors = AppTheme.colors(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                "${value.toStringAsFixed(1)} $unit",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: colors.primary),
              ),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions ?? (max - min).toInt(),
            activeColor: colors.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  static const Map<String, String> _cropImageAssets = {
    'apple': 'assets/crops/apple.jpg',
    'banana': 'assets/crops/banana.jpg',
    'blackgram': 'assets/crops/blackgram.jpg',
    'chickpea': 'assets/crops/chickpea.jpg',
    'coconut': 'assets/crops/coconut.jpg',
    'coffee': 'assets/crops/coffee.jpg',
    'cotton': 'assets/crops/cotton.jpg',
    'grapes': 'assets/crops/grapes.jpg',
    'jute': 'assets/crops/jute.jpg',
    'kidneybeans': 'assets/crops/kidneybeans.jpg',
    'lentil': 'assets/crops/lentil.jpg',
    'maize': 'assets/crops/maize.jpg',
    'mango': 'assets/crops/mango.jpg',
    'mothbeans': 'assets/crops/mothbeans.jpg',
    'mungbean': 'assets/crops/mungbean.jpg',
    'muskmelon': 'assets/crops/muskmelon.jpg',
    'orange': 'assets/crops/orange.jpg',
    'papaya': 'assets/crops/papaya.jpg',
    'pigeonpeas': 'assets/crops/pigeonpeas.jpg',
    'pomegranate': 'assets/crops/pomegranate.jpg',
    'rice': 'assets/crops/rice.jpg',
    'watermelon': 'assets/crops/watermelon.jpg',
  };

  Widget _buildCropResultCard(dynamic crop, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final name = crop['crop_name'] ?? crop['key'];
    final cropKey = (crop['key'] ?? crop['crop_name'] ?? '')
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final imagePath = _cropImageAssets[cropKey];
    final confidence = crop['confidence'] ?? 0.0;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: imagePath == null
              ? Icon(Icons.eco, color: colors.primary, size: 28)
              : ClipOval(
                  child: Image.asset(
                    imagePath,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.eco,
                      color: colors.primary,
                      size: 28,
                    ),
                  ),
                ),
        ),
        title: Text(
          name,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText),
        ),
        subtitle: Text(
          "${l10n.confidence}: $confidence%",
          style: TextStyle(fontSize: 13, color: colors.secondaryText),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            "$confidence%",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ),
    );
  }
}
