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

class IrrigationScreen extends StatefulWidget {
  final int initialTab;

  const IrrigationScreen({super.key, this.initialTab = 0});

  @override
  State<IrrigationScreen> createState() => _IrrigationScreenState();
}

class _IrrigationScreenState extends State<IrrigationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String? _loadedLang;

  String _selectedCrop = 'wheat';
  double _soilMoisture = 35.0;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, dynamic>? _adviceData;

  bool _isLoadingSchedules = true;
  String? _schedulesError;
  List<Map<String, dynamic>> _schedules = [];

  List<dynamic> _cropList = [
    {"key": "wheat", "name": "Wheat (गहू / गेहूं)"},
    {"key": "rice", "name": "Rice (भात / धान)"},
    {"key": "tomato", "name": "Tomato (टोमॅटो / टमाटर)"},
    {"key": "cotton", "name": "Cotton (कापूस / कपास)"},
    {"key": "maize", "name": "Maize (मका / मक्का)"},
    {"key": "sugarcane", "name": "Sugarcane (ऊस / गन्ना)"},
    {"key": "potato", "name": "Potato (बटाटा / आलू)"},
    {"key": "banana", "name": "Banana (केळी / केला)"},
    {"key": "grapes", "name": "Grapes (द्राक्षे / अंगूर)"},
    {"key": "onion", "name": "Onion (कांदा / प्याज)"},
    {"key": "soybean", "name": "Soybean (सोयाबीन)"},
    {"key": "chickpea", "name": "Chickpea (हरभरा / चना)"},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSchedules();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = _currentLang();
    if (_loadedLang != lang) {
      _loadedLang = lang;
      _loadCrops();
    }
  }

  String _currentLang() {
    try {
      return Provider.of<LocaleProvider>(context, listen: true).languageCode;
    } catch (_) {
      return Localizations.localeOf(context).languageCode;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCrops() async {
    final lang = _currentLang();
    try {
      final res = await ApiClient.get('/api/irrigation/crops', queryParams: {'lang': lang});
      if (!mounted) return;
      if (res['success'] == true && res['data'] is List) {
        final loaded = res['data'] as List;
        if (loaded.isNotEmpty) {
          setState(() {
            _cropList = loaded;
            if (!_cropList.any((c) => c['key'] == _selectedCrop)) {
              _selectedCrop = _cropList.first['key'];
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadSchedules() async {
    setState(() {
      _isLoadingSchedules = true;
      _schedulesError = null;
    });
    try {
      final res = await ApiClient.get('/api/irrigation/schedules');
      if (!mounted) return;
      final list = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _schedules = list.whereType<Map<String, dynamic>>().toList();
        _isLoadingSchedules = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _schedulesError = e.toString();
        _isLoadingSchedules = false;
      });
    }
  }

  Future<void> _getAdvice() async {
    final lang = _currentLang();
    final wp = Provider.of<WeatherProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final res = await ApiClient.post('/api/irrigation/suggest', {
        'crop': _selectedCrop,
        'soil_moisture': _soilMoisture,
        'lat': wp.currentLat,
        'lon': wp.currentLon,
        'lang': lang,
      });

      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _adviceData = res['data'];
        });
      } else {
        setState(() => _errorMessage = res['error'] ?? AppLocalizations.of(context)!.requestFailed);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showScheduleDialog({Map<String, dynamic>? existing}) async {
    final defaultCropName = existing?['crop_name']?.toString() ??
        (_cropList.firstWhere(
              (c) => c['key'] == _selectedCrop,
              orElse: () => {'name': 'Wheat'},
            )['name']?.toString() ??
            'Wheat');

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _WateringScheduleDialog(
        existing: existing,
        defaultCropName: defaultCropName,
      ),
    );

    if (saved == true && mounted) {
      final l10n = AppLocalizations.of(context)!;
      NotificationHelper.show(
        context,
        existing == null ? l10n.scheduleSavedMsg : l10n.scheduleUpdatedMsg,
      );
      _loadSchedules();
    }
  }

  Future<void> _toggleCompleted(Map<String, dynamic> schedule) async {
    final nextVal = !(schedule['is_completed'] == true);
    try {
      await ApiClient.patch(
        '/api/irrigation/schedules/${schedule['id']}',
        {'is_completed': nextVal},
      );
      if (!mounted) return;
      _loadSchedules();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteSchedule(Map<String, dynamic> schedule) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ApiClient.delete('/api/irrigation/schedules/${schedule['id']}');
      if (!mounted) return;
      NotificationHelper.show(context, l10n.scheduleDeletedMsg);
      _loadSchedules();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.irrigationTitle),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? colors.primary : Colors.white,
          unselectedLabelColor: isDark ? colors.mutedText : Colors.white70,
          indicatorColor: isDark ? colors.primary : Colors.white,
          tabs: [
            Tab(icon: const Icon(Icons.water_drop_outlined), text: l10n.advisoryTab),
            Tab(icon: const Icon(Icons.schedule), text: '${l10n.schedulesTab} (${_schedules.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAdvisoryTab(l10n, colors),
          _buildSchedulesTab(l10n, colors),
        ],
      ),
    );
  }

  Widget _buildAdvisoryTab(AppLocalizations l10n, AgroColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.irrigationSubtitle, style: TextStyle(fontSize: 14, color: colors.secondaryText)),
          const SizedBox(height: 14),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.selectCrop, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('irr_crops_${_cropList.length}'),
                    initialValue: _selectedCrop,
                    isExpanded: true,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                    items: _cropList.map<DropdownMenuItem<String>>((c) {
                      return DropdownMenuItem<String>(
                        value: c['key'],
                        child: Text(c['name'] ?? c['key'], overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCrop = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.soilMoistureLevel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(
                        "${_soilMoisture.toStringAsFixed(1)}%",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: colors.primary),
                      ),
                    ],
                  ),
                  Slider(
                    value: _soilMoisture,
                    min: 0,
                    max: 100,
                    divisions: 100,
                    activeColor: colors.primary,
                    onChanged: (val) => setState(() => _soilMoisture = val),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          ElevatedButton(
            onPressed: _isLoading ? null : _getAdvice,
            child: _isLoading
                ? SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Theme.of(context).colorScheme.onPrimary,
                      strokeWidth: 2,
                    ),
                  )
                : Text(l10n.getAdviceButton),
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.errorBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.errorBorder),
              ),
              child: Text(_errorMessage!, style: TextStyle(color: colors.errorText)),
            ),
          ],

          if (_adviceData != null) ...[
            const SizedBox(height: 16),
            _buildAdvisoryResultCard(_adviceData!, l10n),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSchedulesTab(AppLocalizations l10n, AgroColors colors) {
    if (_isLoadingSchedules) {
      return Center(child: CircularProgressIndicator(color: colors.primary));
    }
    if (_schedulesError != null) {
      return ErrorView(message: _schedulesError!, onRetry: _loadSchedules, retryLabel: l10n.retry);
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showScheduleDialog(),
        backgroundColor: colors.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add_alarm),
        label: Text(l10n.addSchedule),
      ),
      body: RefreshIndicator(
        onRefresh: _loadSchedules,
        child: _schedules.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(32),
                children: [
                  const SizedBox(height: 40),
                  Icon(Icons.event_available_outlined, size: 64, color: colors.secondaryText),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noSchedulesYet,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.noSchedulesHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: colors.secondaryText),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                itemCount: _schedules.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final s = _schedules[index];
                  final isDone = s['is_completed'] == true;
                  return Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: isDone,
                        activeColor: colors.primary,
                        onChanged: (_) => _toggleCompleted(s),
                      ),
                      title: Text(
                        s['crop_name']?.toString() ?? '',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.primaryText,
                          decoration: isDone ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 3),
                          Text(
                            '${s['scheduled_date']} • ${s['scheduled_time']} • ${l10n.everyDaysShort(s['frequency_days'].toString())} (${l10n.minsShort(s['duration_minutes'].toString())})',
                            style: TextStyle(fontSize: 12.5, color: colors.primary),
                          ),
                          if ((s['notes']?.toString() ?? '').isNotEmpty)
                            Text(
                              s['notes'].toString(),
                              style: TextStyle(fontSize: 12, color: colors.secondaryText),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit') {
                            _showScheduleDialog(existing: s);
                          } else if (val == 'delete') {
                            _deleteSchedule(s);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'edit', child: Text(l10n.editLabel)),
                          PopupMenuItem(value: 'delete', child: Text(l10n.deleteLabel)),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildAdvisoryResultCard(Map<String, dynamic> data, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final statusKey = data['status_code'] ?? 'no_irrigation';
    final statusText = data['status'] ?? '';
    final List<dynamic> reasons = data['reasons'] ?? [];
    final disclaimer = data['disclaimer'] ?? l10n.irrigationDisclaimer;

    Color badgeColor;
    IconData badgeIcon;
    if (statusKey == 'irrigate_now') {
      badgeColor = isDark ? colors.accent : Colors.orange.shade800;
      badgeIcon = Icons.warning_rounded;
    } else if (statusKey == 'irrigate_later') {
      badgeColor = isDark ? colors.info : Colors.blue.shade700;
      badgeIcon = Icons.schedule;
    } else {
      badgeColor = colors.primary;
      badgeIcon = Icons.check_circle_outline;
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: badgeColor.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: Icon(badgeIcon, color: badgeColor, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.adviceStatus, style: TextStyle(color: colors.secondaryText, fontSize: 13)),
                      Text(
                        statusText,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: badgeColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(l10n.reasons, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: colors.primaryText)),
            const SizedBox(height: 8),
            ...reasons.map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.arrow_right, color: badgeColor, size: 20),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          r.toString(),
                          style: TextStyle(fontSize: 14, height: 1.35, color: colors.primaryText),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                _tabController.animateTo(1);
                _showScheduleDialog();
              },
              icon: const Icon(Icons.add_alarm),
              label: Text(l10n.scheduleThisIrrigation),
            ),
            const SizedBox(height: 10),
            DisclaimerBanner(text: disclaimer),
          ],
        ),
      ),
    );
  }
}

class _WateringScheduleDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final String defaultCropName;

  const _WateringScheduleDialog({
    this.existing,
    required this.defaultCropName,
  });

  @override
  State<_WateringScheduleDialog> createState() => _WateringScheduleDialogState();
}

class _WateringScheduleDialogState extends State<_WateringScheduleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cropCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _freqCtrl;
  late final TextEditingController _durCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _cropCtrl = TextEditingController(
      text: existing?['crop_name']?.toString() ?? widget.defaultCropName,
    );
    _dateCtrl = TextEditingController(
      text: existing?['scheduled_date']?.toString() ??
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _timeCtrl = TextEditingController(
      text: existing?['scheduled_time']?.toString() ?? '06:30',
    );
    _freqCtrl = TextEditingController(
      text: existing?['frequency_days']?.toString() ?? '3',
    );
    _durCtrl = TextEditingController(
      text: existing?['duration_minutes']?.toString() ?? '45',
    );
    _notesCtrl = TextEditingController(
      text: existing?['notes']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _cropCtrl.dispose();
    _dateCtrl.dispose();
    _timeCtrl.dispose();
    _freqCtrl.dispose();
    _durCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final payload = {
        'crop_name': _cropCtrl.text.trim(),
        'scheduled_date': _dateCtrl.text.trim(),
        'scheduled_time': _timeCtrl.text.trim(),
        'frequency_days': int.parse(_freqCtrl.text.trim()),
        'duration_minutes': int.parse(_durCtrl.text.trim()),
        'notes': _notesCtrl.text.trim(),
      };
      if (widget.existing == null) {
        await ApiClient.post('/api/irrigation/schedules', payload);
      } else {
        await ApiClient.patch('/api/irrigation/schedules/${widget.existing!['id']}', payload);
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
      title: Text(widget.existing == null ? l10n.setWateringSchedule : l10n.updateWateringSchedule),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _cropCtrl,
                decoration: InputDecoration(labelText: l10n.cropNameRequiredLabel),
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _dateCtrl,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: l10n.dateRequiredLabel,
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
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _timeCtrl,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: l10n.timeRequiredLabel,
                        suffixIcon: const Icon(Icons.access_time, size: 18),
                      ),
                      onTap: () async {
                        final parts = _timeCtrl.text.split(':');
                        final init = TimeOfDay(
                          hour: int.tryParse(parts.first) ?? 6,
                          minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 30) : 30,
                        );
                        final picked = await showTimePicker(context: context, initialTime: init);
                        if (picked != null) {
                          _timeCtrl.text =
                              '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _freqCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.everyDaysLabel),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1 || n > 90) return '1–90';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _durCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l10n.durationMinsLabel),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n < 1 || n > 1440) return '1–1440';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.irrigationNotesLabel),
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
