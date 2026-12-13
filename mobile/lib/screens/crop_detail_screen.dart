import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../data/crop_catalog.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

class CropDetailScreen extends StatefulWidget {
  final Map<String, dynamic> cropData;
  final VoidCallback? onSaveToFarm;

  const CropDetailScreen({
    super.key,
    required this.cropData,
    this.onSaveToFarm,
  });

  @override
  State<CropDetailScreen> createState() => _CropDetailScreenState();
}

class _CropDetailScreenState extends State<CropDetailScreen> {
  late Map<String, dynamic> _data;
  bool _loadingProfile = false;
  String? _loadedLang;

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.cropData);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = _currentLang();
    if (_loadedLang != lang) {
      _loadedLang = lang;
      final existingDetails = _data['details'];
      if (existingDetails == null || existingDetails is! Map || existingDetails.isEmpty) {
        _fetchProfile(lang);
      } else {
        // Also refresh profile if user switches language while viewing details
        final key = CropCatalog.resolveKey((_data['key'] ?? _data['crop_name'])?.toString());
        if (key != null && _loadedLang != null) {
          _fetchProfile(lang, silent: true);
        }
      }
    }
  }

  String _currentLang() {
    try {
      return Provider.of<LocaleProvider>(context, listen: true).languageCode;
    } catch (_) {
      return Localizations.localeOf(context).languageCode;
    }
  }

  Future<void> _fetchProfile(String lang, {bool silent = false}) async {
    final key = CropCatalog.resolveKey((_data['key'] ?? _data['crop_name'])?.toString());
    if (key == null) return;
    if (!silent && mounted) {
      setState(() => _loadingProfile = true);
    }
    try {
      final res = await ApiClient.get(
        '/api/crop/profile/$key',
        queryParams: {'lang': lang},
      );
      if (res['success'] == true && res['data'] is Map && mounted) {
        final remote = Map<String, dynamic>.from(res['data'] as Map);
        setState(() {
          // Preserve confidence & personalized explanation from the prediction run when available
          final prevConf = _data['confidence'];
          final prevExplanation = _data['explanation'];
          _data = {..._data, ...remote};
          if (prevConf != null) _data['confidence'] = prevConf;
          if (prevExplanation != null && lang == widget.cropData['_lang']) {
            _data['explanation'] = prevExplanation;
          }
        });
      }
    } catch (_) {
      // Offline / server unavailable: keep existing or catalog fallback data cleanly
    } finally {
      if (mounted && _loadingProfile) {
        setState(() => _loadingProfile = false);
      }
    }
  }

  String? _field(String key) {
    final val = _data[key];
    if (val == null) return null;
    final text = val.toString().trim();
    return text.isEmpty ? null : text;
  }

  String _resolveTitle(String lang) {
    final key = (_data['key'] ?? '').toString();
    if (lang == 'mr' && (_data['crop_name_mr']?.toString().isNotEmpty ?? false)) {
      return _data['crop_name_mr'].toString();
    }
    if (lang == 'hi' && (_data['crop_name_hi']?.toString().isNotEmpty ?? false)) {
      return _data['crop_name_hi'].toString();
    }
    if (lang == 'en' && (_data['crop_name_en']?.toString().isNotEmpty ?? false)) {
      return _data['crop_name_en'].toString();
    }
    final fallback = CropCatalog.localizedCropName(key.isNotEmpty ? key : (_data['crop_name'] ?? '').toString(), lang);
    return fallback.isNotEmpty ? fallback : (_data['crop_name'] ?? '').toString();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final cs = Theme.of(context).colorScheme;
    final lang = _currentLang();

    final cropKey = (_data['key'] ?? _data['crop_name'] ?? '').toString();
    final title = _resolveTitle(lang);
    final confidence = (_data['confidence'] as num?)?.toDouble();
    final catalogFallback = CropCatalog.fallbackCrops[CropCatalog.resolveKey(cropKey)]?.section(lang) ?? const {};

    final category = _field('category') ?? catalogFallback['category'];
    final season = _field('season') ?? catalogFallback['season'];
    final soil = _field('soil_suitability') ?? catalogFallback['soil_suitability'];
    final water = _field('water_level') ?? catalogFallback['water_level'];
    final duration = _field('growing_duration') ?? catalogFallback['growing_duration'];
    final yieldEst = _field('expected_yield') ?? catalogFallback['expected_yield'];
    final marketEst = _field('estimated_market_price');
    final explanation = _field('explanation');
    final details = (_data['details'] is Map)
        ? Map<String, dynamic>.from(_data['details'] as Map)
        : <String, dynamic>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero crop photo + badge card
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      CropCatalog.buildCropImage(
                        context,
                        cropKeyOrName: cropKey,
                        width: double.infinity,
                        height: 200,
                        borderRadius: BorderRadius.zero,
                      ),
                      if (confidence != null)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${confidence.toStringAsFixed(1)}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: colors.primaryText,
                          ),
                        ),
                        if (category != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.secondarySurface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              category,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                        if (explanation != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.auto_awesome, color: cs.primary, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    explanation,
                                    style: TextStyle(fontSize: 13, color: colors.primaryText, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Key attributes card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (season != null) _metaRow(context, Icons.calendar_today, loc.suitableSeasonLabel, season),
                    if (soil != null) _metaRow(context, Icons.landscape, loc.soilSuitabilityLabel, soil),
                    if (water != null) _metaRow(context, Icons.water_drop_outlined, loc.waterLevelLabel, water),
                    if (duration != null) _metaRow(context, Icons.timelapse, loc.growingDurationLabel, duration),
                    if (yieldEst != null) _metaRow(context, Icons.agriculture, loc.expectedYieldLabel, yieldEst),
                    if (marketEst != null) _metaRow(context, Icons.currency_rupee, loc.estimatedPriceLabel, marketEst),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (_loadingProfile)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              _detailSection(context, Icons.info_outline, loc.cropOverview, details['overview']?.toString()),
              _detailSection(context, Icons.science_outlined, loc.growingRequirements, details['growing_requirements']?.toString()),
              _detailSection(context, Icons.terrain, loc.soilPreparation, details['soil_preparation']?.toString()),
              _detailSection(context, Icons.grain, loc.sowingInfo, details['sowing_info']?.toString()),
              _detailSection(context, Icons.opacity, loc.waterManagement, details['water_management']?.toString()),
              _detailSection(context, Icons.eco_outlined, loc.fertilizerRecommendations, details['fertilizer_recommendations']?.toString()),
              _detailSection(context, Icons.health_and_safety_outlined, loc.diseasesPrevention, details['diseases_prevention']?.toString()),
              _detailSection(context, Icons.content_cut, loc.harvestingInfo, details['harvesting_info']?.toString()),
            ],

            if (widget.onSaveToFarm != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onSaveToFarm!();
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: Text(loc.saveCropToFarm),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              loc.dataEstimateNote,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: colors.secondaryText),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _metaRow(BuildContext context, IconData icon, String label, String value) {
    final colors = AppTheme.colors(context);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: cs.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: colors.secondaryText, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 14, color: colors.primaryText, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailSection(BuildContext context, IconData icon, String heading, String? body) {
    if (body == null || body.trim().isEmpty) return const SizedBox.shrink();
    final colors = AppTheme.colors(context);
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    heading,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: colors.primaryText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: TextStyle(fontSize: 13.5, color: colors.secondaryText, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
