import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';
import '../providers/weather_provider.dart';
import '../utils/notification_helper.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/error_view.dart';

class CropScreen extends StatefulWidget {
  final int initialTab;

  const CropScreen({super.key, this.initialTab = 0});

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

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

  bool _isLoadingSaved = true;
  String? _savedError;
  List<Map<String, dynamic>> _savedCrops = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedCrops();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
        if (mounted) _autoFillFromWeather();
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

      if (!mounted) return;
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
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadSavedCrops() async {
    setState(() {
      _isLoadingSaved = true;
      _savedError = null;
    });
    try {
      final res = await ApiClient.get('/api/crop/saved');
      if (!mounted) return;
      final list = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _savedCrops = list.whereType<Map<String, dynamic>>().toList();
        _isLoadingSaved = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savedError = e.toString();
        _isLoadingSaved = false;
      });
    }
  }

  Future<void> _deleteSavedCrop(Map<String, dynamic> crop) async {
    try {
      await ApiClient.delete('/api/crop/saved/${crop['id']}');
      if (!mounted) return;
      NotificationHelper.show(context, 'Saved crop removed.');
      _loadSavedCrops();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _showSavedCropDialog({
    Map<String, dynamic>? existing,
    String? initialCropKey,
    String? initialCropName,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _SavedCropDialog(
        existing: existing,
        initialCropKey: initialCropKey,
        initialCropName: initialCropName,
      ),
    );

    if (saved == true && mounted) {
      NotificationHelper.show(
        context,
        existing == null ? 'Crop saved to your farm.' : 'Saved crop updated.',
      );
      await _loadSavedCrops();
      if (existing == null && _tabController.index != 1) {
        _tabController.animateTo(1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.cropRecTitle),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(icon: const Icon(Icons.auto_awesome_outlined), text: l10n.recommendTab),
            Tab(icon: const Icon(Icons.spa_outlined), text: '${l10n.myCropsTab} (${_savedCrops.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecommendTab(l10n, colors),
          _buildMyCropsTab(l10n, colors),
        ],
      ),
    );
  }

  Widget _buildRecommendTab(AppLocalizations l10n, AgroColors colors) {
    return SingleChildScrollView(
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
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.wb_sunny, color: Colors.amber),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              l10n.environmentalFactors,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: _autoFillFromWeather,
                        icon: const Icon(Icons.cloud_download, size: 18),
                        label: Text(l10n.autoFillWeather, style: const TextStyle(fontSize: 12)),
                      ),
                    ],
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
    );
  }

  Widget _buildMyCropsTab(AppLocalizations l10n, AgroColors colors) {
    if (_isLoadingSaved) {
      return Center(child: CircularProgressIndicator(color: colors.primary));
    }
    if (_savedError != null) {
      return ErrorView(message: _savedError!, onRetry: _loadSavedCrops, retryLabel: l10n.retry);
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSavedCropDialog(),
        backgroundColor: colors.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(l10n.addCrop),
      ),
      body: RefreshIndicator(
        onRefresh: _loadSavedCrops,
        child: _savedCrops.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(32),
                children: [
                  const SizedBox(height: 40),
                  Icon(Icons.spa_outlined, size: 64, color: colors.secondaryText),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noCropsSaved,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.noCropsSavedHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: colors.secondaryText),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                itemCount: _savedCrops.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _buildSavedCropCard(_savedCrops[index], l10n, colors),
              ),
      ),
    );
  }

  Widget _buildSavedCropCard(
    Map<String, dynamic> crop,
    AppLocalizations l10n,
    AgroColors colors,
  ) {
    final isDark = AppTheme.isDark(context);
    final status = (crop['status']?.toString() ?? 'active').toLowerCase();
    final Color statusColor;
    if (status == 'harvested') {
      statusColor = isDark ? const Color(0xFF64B5F6) : Colors.blue.shade700;
    } else if (status == 'planned') {
      statusColor = isDark ? colors.accent : Colors.orange.shade800;
    } else {
      statusColor = colors.primary;
    }

    final soil = crop['soil_type']?.toString().trim() ?? '';
    final plantingDate = crop['planting_date']?.toString().trim() ?? '';
    final notes = crop['notes']?.toString().trim() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colors.softGreen,
                  child: Icon(Icons.eco, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        crop['crop_name']?.toString() ?? '',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${crop['season'] ?? 'Kharif'} • ${crop['area_acres'] ?? 1.0} acres',
                        style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    status[0].toUpperCase() + status.substring(1),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'edit') {
                      _showSavedCropDialog(existing: crop);
                    } else if (val == 'delete') {
                      _deleteSavedCrop(crop);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.editLabel)),
                    PopupMenuItem(value: 'delete', child: Text(l10n.deleteLabel)),
                  ],
                ),
              ],
            ),
            if (soil.isNotEmpty || plantingDate.isNotEmpty || notes.isNotEmpty) ...[
              const Divider(height: 18),
              if (soil.isNotEmpty || plantingDate.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (soil.isNotEmpty)
                      Text(
                        'Soil: $soil',
                        style: TextStyle(fontSize: 12, color: colors.secondaryText),
                      ),
                    if (plantingDate.isNotEmpty)
                      Text(
                        'Planted: $plantingDate',
                        style: TextStyle(fontSize: 12, color: colors.secondaryText),
                      ),
                  ],
                ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  notes,
                  style: TextStyle(fontSize: 12.5, color: colors.primaryText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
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
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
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

  Widget _buildCropResultCard(dynamic crop, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final name = (crop['crop_name'] ?? crop['key'] ?? '').toString();
    final key = crop['key']?.toString();
    final confidence = crop['confidence'] ?? 0.0;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.eco, color: colors.primary, size: 28),
        ),
        title: Text(
          name,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colors.primaryText),
        ),
        subtitle: Text(
          "${l10n.confidence}: $confidence%",
          style: TextStyle(fontSize: 13, color: colors.secondaryText),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                "$confidence%",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ),
            IconButton(
              icon: Icon(Icons.bookmark_add_outlined, color: colors.primary),
              tooltip: l10n.saveCropToFarm,
              onPressed: () => _showSavedCropDialog(
                initialCropKey: key,
                initialCropName: name,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedCropDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final String? initialCropKey;
  final String? initialCropName;

  const _SavedCropDialog({
    this.existing,
    this.initialCropKey,
    this.initialCropName,
  });

  @override
  State<_SavedCropDialog> createState() => _SavedCropDialogState();
}

class _SavedCropDialogState extends State<_SavedCropDialog> {
  static const _seasons = ['Kharif', 'Rabi', 'Zaid', 'Perennial'];
  static const _statuses = ['active', 'planned', 'harvested'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cropNameCtrl;
  late final TextEditingController _areaCtrl;
  late final TextEditingController _soilCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _notesCtrl;

  late String _selectedSeason;
  late String _selectedStatus;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _cropNameCtrl = TextEditingController(
      text: existing?['crop_name']?.toString() ?? widget.initialCropName ?? '',
    );
    _areaCtrl = TextEditingController(
      text: existing?['area_acres']?.toString() ?? '1.0',
    );
    _soilCtrl = TextEditingController(
      text: existing?['soil_type']?.toString() ?? '',
    );
    _dateCtrl = TextEditingController(
      text: existing?['planting_date']?.toString() ??
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _notesCtrl = TextEditingController(
      text: existing?['notes']?.toString() ?? '',
    );

    final season = existing?['season']?.toString() ?? 'Kharif';
    _selectedSeason = _seasons.contains(season) ? season : 'Kharif';

    final status = existing?['status']?.toString().toLowerCase() ?? 'active';
    _selectedStatus = _statuses.contains(status) ? status : 'active';
  }

  @override
  void dispose() {
    _cropNameCtrl.dispose();
    _areaCtrl.dispose();
    _soilCtrl.dispose();
    _dateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final cropName = _cropNameCtrl.text.trim();
      final payload = {
        'crop_key': widget.existing?['crop_key'] ??
            widget.initialCropKey ??
            cropName.toLowerCase().replaceAll(' ', '_'),
        'crop_name': cropName,
        'season': _selectedSeason,
        'area_acres': double.parse(_areaCtrl.text.trim()),
        'status': _selectedStatus,
        'soil_type': _soilCtrl.text.trim(),
        'planting_date': _dateCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
      };
      if (widget.existing == null) {
        await ApiClient.post('/api/crop/saved', payload);
      } else {
        await ApiClient.patch('/api/crop/saved/${widget.existing!['id']}', payload);
      }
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
      title: Text(widget.existing == null ? l10n.saveCropToFarm : l10n.updateCrop),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _cropNameCtrl,
                decoration: InputDecoration(labelText: l10n.cropNameLabel),
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedSeason,
                      decoration: InputDecoration(labelText: l10n.seasonLabel),
                      items: _seasons
                          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedSeason = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _areaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l10n.areaAcresLabel),
                      validator: (v) {
                        final area = double.tryParse((v ?? '').trim());
                        if (area == null || area <= 0 || area > 10000) {
                          return '0.01–10000';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedStatus,
                      decoration: InputDecoration(labelText: l10n.statusLabel),
                      items: _statuses
                          .map(
                            (s) => DropdownMenuItem(
                              value: s,
                              child: Text(s[0].toUpperCase() + s.substring(1)),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedStatus = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _dateCtrl,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: l10n.plantingDateLabel,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      ),
                      onTap: () async {
                        final init = DateTime.tryParse(_dateCtrl.text) ?? DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: init,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          _dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _soilCtrl,
                decoration: InputDecoration(labelText: l10n.soilTypeLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.careNotesLabel),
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
