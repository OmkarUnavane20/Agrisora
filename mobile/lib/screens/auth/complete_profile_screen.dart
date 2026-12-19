import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../data/india_locations.dart';
import '../../l10n/app_localizations.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../utils/notification_helper.dart';

class CompleteProfileScreen extends StatefulWidget {
  final String verifiedEmail;
  final UserModel? existingProfile;

  const CompleteProfileScreen({
    super.key,
    required this.verifiedEmail,
    this.existingProfile,
  });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  final _farmAreaCtrl = TextEditingController();
  final _manualStateCtrl = TextEditingController();
  final _manualDistrictCtrl = TextEditingController();
  final _manualTalukaCtrl = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? _selectedPhoto;

  String? _selectedState;
  String? _selectedDistrict;
  String? _selectedTaluka;

  bool _isSaving = false;
  bool _isDetectingLocation = false;
  String? _locationNotice;

  bool get _isManualState => _selectedState == IndiaLocations.manualOption;
  bool get _isManualDistrict => _isManualState || _selectedDistrict == IndiaLocations.manualOption;
  bool get _isManualTaluka => _isManualDistrict || _selectedTaluka == IndiaLocations.manualOption;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProfile;
    if (p != null) {
      if (p.name.trim().isNotEmpty && p.name.trim().toLowerCase() != 'user') {
        _nameCtrl.text = p.name;
      }
      _mobileCtrl.text = p.mobile ?? '';
      _villageCtrl.text = p.village ?? '';
      if (p.farmAreaAcres != null) {
        _farmAreaCtrl.text = p.farmAreaAcres.toString();
      }
      _applyLocationSelection(
        state: p.state,
        district: p.district,
        taluka: p.taluka,
        village: p.village,
      );
    } else {
      _selectedState = 'Maharashtra';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _villageCtrl.dispose();
    _farmAreaCtrl.dispose();
    _manualStateCtrl.dispose();
    _manualDistrictCtrl.dispose();
    _manualTalukaCtrl.dispose();
    super.dispose();
  }

  void _applyLocationSelection({
    String? state,
    String? district,
    String? taluka,
    String? village,
  }) {
    final matchedState = IndiaLocations.matchState(state);
    if (matchedState != null) {
      _selectedState = matchedState;
      _manualStateCtrl.clear();

      final matchedDist = IndiaLocations.matchDistrict(matchedState, district);
      if (matchedDist != null) {
        _selectedDistrict = matchedDist;
        _manualDistrictCtrl.clear();

        final matchedTaluka = IndiaLocations.matchTaluka(matchedState, matchedDist, taluka);
        if (matchedTaluka != null) {
          _selectedTaluka = matchedTaluka;
          _manualTalukaCtrl.clear();
        } else if (taluka != null && taluka.trim().isNotEmpty) {
          _selectedTaluka = IndiaLocations.manualOption;
          _manualTalukaCtrl.text = taluka.trim();
        } else {
          _selectedTaluka = null;
        }
      } else if (district != null && district.trim().isNotEmpty) {
        _selectedDistrict = IndiaLocations.manualOption;
        _manualDistrictCtrl.text = district.trim();
        _selectedTaluka = IndiaLocations.manualOption;
        if (taluka != null && taluka.trim().isNotEmpty) {
          _manualTalukaCtrl.text = taluka.trim();
        }
      } else {
        _selectedDistrict = null;
        _selectedTaluka = null;
      }
    } else if (state != null && state.trim().isNotEmpty) {
      _selectedState = IndiaLocations.manualOption;
      _manualStateCtrl.text = state.trim();
      _selectedDistrict = IndiaLocations.manualOption;
      _manualDistrictCtrl.text = (district ?? '').trim();
      _selectedTaluka = IndiaLocations.manualOption;
      _manualTalukaCtrl.text = (taluka ?? '').trim();
    } else {
      _selectedState ??= 'Maharashtra';
    }

    if (village != null && village.trim().isNotEmpty) {
      _villageCtrl.text = village.trim();
    }
  }

  Future<void> _pickPhoto() async {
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
      if (picked != null && mounted) {
        setState(() => _selectedPhoto = File(picked.path));
      }
    } catch (e) {
      if (mounted) NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _detectCurrentLocation() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _isDetectingLocation = true;
      _locationNotice = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationNotice = l10n.gpsDisabledMsg);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        setState(() => _locationNotice = l10n.permissionDeniedMsg);
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() => _locationNotice = l10n.permissionDeniedForeverMsg);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final lang = Provider.of<LocaleProvider>(context, listen: false).languageCode;
      final geo = await auth.reverseGeocodeLocation(
        lat: position.latitude,
        lon: position.longitude,
        lang: lang,
      );

      if (!mounted) return;
      setState(() {
        _applyLocationSelection(
          state: geo['state'] as String?,
          district: geo['district'] as String?,
          taluka: geo['taluka'] as String?,
          village: (geo['village'] as String?)?.isNotEmpty == true
              ? geo['village'] as String?
              : geo['locality'] as String?,
        );
      });
      NotificationHelper.show(context, l10n.locationFilledMsg);
    } catch (e) {
      if (mounted) {
        setState(() => _locationNotice = l10n.locationTimeoutMsg);
      }
    } finally {
      if (mounted) setState(() => _isDetectingLocation = false);
    }
  }

  String _resolvedState() {
    if (_isManualState) return _manualStateCtrl.text.trim();
    return (_selectedState ?? '').trim();
  }

  String _resolvedDistrict() {
    if (_isManualDistrict) return _manualDistrictCtrl.text.trim();
    return (_selectedDistrict ?? '').trim();
  }

  String _resolvedTaluka() {
    if (_isManualTaluka) return _manualTalukaCtrl.text.trim();
    return (_selectedTaluka ?? '').trim();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;

    final stateVal = _resolvedState();
    final districtVal = _resolvedDistrict();
    final talukaVal = _resolvedTaluka();
    final villageVal = _villageCtrl.text.trim();
    final areaRaw = _farmAreaCtrl.text.trim();
    double? farmArea;
    if (areaRaw.isNotEmpty) {
      farmArea = double.tryParse(areaRaw);
      if (farmArea == null || farmArea <= 0 || farmArea > 100000) {
        NotificationHelper.show(context, l10n.invalidFarmAreaErr, isError: true);
        return;
      }
    }

    if (stateVal.isEmpty) {
      NotificationHelper.show(context, l10n.selectOrEnterStateErr, isError: true);
      return;
    }
    if (districtVal.isEmpty) {
      NotificationHelper.show(context, l10n.selectOrEnterDistrictErr, isError: true);
      return;
    }
    if (talukaVal.isEmpty) {
      NotificationHelper.show(context, l10n.selectOrEnterTalukaErr, isError: true);
      return;
    }

    setState(() => _isSaving = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ok = await auth.completeFarmerProfile(
      fullName: _nameCtrl.text.trim(),
      mobileNumber: _mobileCtrl.text.replaceAll(RegExp(r'[\s\-]'), '').trim(),
      state: stateVal,
      district: districtVal,
      taluka: talukaVal,
      village: villageVal,
      farmAreaAcres: farmArea,
    );

    if (ok && _selectedPhoto != null) {
      try {
        await auth.uploadProfilePhoto(_selectedPhoto!);
      } catch (e) {
        debugPrint('[CompleteProfile] Optional photo upload warning: $e');
      }
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!ok) {
      NotificationHelper.show(
        context,
        auth.errorMessage ?? l10n.error,
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final accent = isDark ? colors.secondary : colors.primary;

    final districts = !_isManualState ? IndiaLocations.districtsFor(_selectedState) : const <String>[];
    final talukas = (!_isManualState && !_isManualDistrict)
        ? IndiaLocations.talukasFor(_selectedState, _selectedDistrict)
        : const <String>[];

    final effectiveEmail = widget.verifiedEmail.isNotEmpty
        ? widget.verifiedEmail
        : (widget.existingProfile?.email ?? '');

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l10n.completeProfileTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: l10n.logout,
            onPressed: _isSaving
                ? null
                : () => Provider.of<AuthProvider>(context, listen: false).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.completeProfileHeading,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.completeProfileDesc,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: colors.secondaryText,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Optional Profile Photo Picker
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _isSaving ? null : _pickPhoto,
                            child: Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                CircleAvatar(
                                  radius: 44,
                                  backgroundColor: isDark ? colors.elevatedCard : colors.softGreen,
                                  backgroundImage:
                                      _selectedPhoto != null ? FileImage(_selectedPhoto!) : null,
                                  child: _selectedPhoto == null
                                      ? Icon(Icons.person_outline, size: 42, color: accent)
                                      : null,
                                ),
                                CircleAvatar(
                                  radius: 15,
                                  backgroundColor: colors.primary,
                                  child: Icon(
                                    Icons.camera_alt,
                                    size: 16,
                                    color: Theme.of(context).colorScheme.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.optionalPhotoHint,
                            style: TextStyle(fontSize: 12, color: colors.mutedText),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Personal Info Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _nameCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: l10n.fullNameRequiredLabel,
                              hintText: l10n.namePlaceholder,
                              prefixIcon: Icon(Icons.person_outline, color: accent),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().length < 2) {
                                return l10n.requiredField;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            initialValue: effectiveEmail,
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: l10n.emailLabel,
                              prefixIcon: Icon(Icons.email_outlined, color: accent),
                              suffixIcon: Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: Chip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: colors.primary.withValues(alpha: 0.14),
                                  side: BorderSide.none,
                                  avatar: Icon(Icons.verified, size: 15, color: colors.primary),
                                  label: Text(
                                    l10n.verifiedLabel,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _mobileCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.mobileRequiredLabel,
                              hintText: '9876543210',
                              prefixIcon: Icon(Icons.phone_outlined, color: accent),
                            ),
                            validator: (val) {
                              final cleaned = (val ?? '').replaceAll(RegExp(r'[\s\-]'), '').trim();
                              if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(cleaned)) {
                                return l10n.invalidMobileErr;
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location & Farm Land Area Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isDetectingLocation ? null : _detectCurrentLocation,
                            icon: _isDetectingLocation
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Icon(Icons.my_location_rounded, size: 18, color: accent),
                            label: Text(
                              _isDetectingLocation
                                  ? l10n.detectingLocationMsg
                                  : l10n.useCurrentLocationBtn,
                              style: TextStyle(fontWeight: FontWeight.w600, color: accent),
                            ),
                          ),
                          if (_locationNotice != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.warningBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: colors.warningBorder),
                              ),
                              child: Text(
                                _locationNotice!,
                                style: TextStyle(fontSize: 12.5, color: colors.warningText),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),

                          // Dependent State Dropdown
                          DropdownButtonFormField<String>(
                            key: ValueKey('cp_state_${_selectedState ?? "none"}'),
                            initialValue: (_selectedState != null &&
                                    (IndiaLocations.states.contains(_selectedState) ||
                                        _selectedState == IndiaLocations.manualOption))
                                ? _selectedState
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.stateRequiredLabel,
                              prefixIcon: Icon(Icons.map_outlined, color: accent),
                            ),
                            items: [
                              ...IndiaLocations.states.map(
                                (s) => DropdownMenuItem(value: s, child: Text(s)),
                              ),
                              DropdownMenuItem(
                                value: IndiaLocations.manualOption,
                                child: Text(l10n.enterManuallyOption),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _selectedState = val;
                                _selectedDistrict = null;
                                _selectedTaluka = null;
                                if (val != IndiaLocations.manualOption) {
                                  _manualStateCtrl.clear();
                                }
                              });
                            },
                            validator: (val) {
                              if ((val == null || val.isEmpty) && _manualStateCtrl.text.trim().isEmpty) {
                                return l10n.selectOrEnterStateErr;
                              }
                              return null;
                            },
                          ),
                          if (_isManualState) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _manualStateCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: l10n.stateRequiredLabel,
                                prefixIcon: Icon(Icons.edit_location_alt_outlined, color: accent),
                              ),
                              validator: (val) {
                                if (_isManualState && (val == null || val.trim().isEmpty)) {
                                  return l10n.selectOrEnterStateErr;
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 14),

                          // Dependent District Dropdown (or manual field when State is manual)
                          if (!_isManualState)
                            DropdownButtonFormField<String>(
                              key: ValueKey('cp_dist_${_selectedState}_${_selectedDistrict ?? "none"}'),
                              initialValue: (_selectedDistrict != null &&
                                      (districts.contains(_selectedDistrict) ||
                                          _selectedDistrict == IndiaLocations.manualOption))
                                  ? _selectedDistrict
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.districtRequiredLabel,
                                prefixIcon: Icon(Icons.location_city_outlined, color: accent),
                              ),
                              items: [
                                ...districts.map(
                                  (d) => DropdownMenuItem(value: d, child: Text(d)),
                                ),
                                DropdownMenuItem(
                                  value: IndiaLocations.manualOption,
                                  child: Text(l10n.enterManuallyOption),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedDistrict = val;
                                  _selectedTaluka = null;
                                  if (val != IndiaLocations.manualOption) {
                                    _manualDistrictCtrl.clear();
                                  }
                                });
                              },
                              validator: (val) {
                                if ((val == null || val.isEmpty) &&
                                    _manualDistrictCtrl.text.trim().isEmpty) {
                                  return l10n.selectOrEnterDistrictErr;
                                }
                                return null;
                              },
                            ),
                          if (_isManualDistrict) ...[
                            if (!_isManualState) const SizedBox(height: 12),
                            TextFormField(
                              controller: _manualDistrictCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: l10n.districtRequiredLabel,
                                hintText: l10n.districtPlaceholder,
                                prefixIcon: Icon(Icons.location_city_outlined, color: accent),
                              ),
                              validator: (val) {
                                if (_isManualDistrict && (val == null || val.trim().isEmpty)) {
                                  return l10n.selectOrEnterDistrictErr;
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 14),

                          // Dependent Taluka Dropdown (or manual field)
                          if (!_isManualDistrict)
                            DropdownButtonFormField<String>(
                              key: ValueKey('cp_taluka_${_selectedState}_${_selectedDistrict}_${_selectedTaluka ?? "none"}'),
                              initialValue: (_selectedTaluka != null &&
                                      (talukas.contains(_selectedTaluka) ||
                                          _selectedTaluka == IndiaLocations.manualOption))
                                  ? _selectedTaluka
                                  : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l10n.talukaRequiredLabel,
                                prefixIcon: Icon(Icons.holiday_village_outlined, color: accent),
                              ),
                              items: [
                                ...talukas.map(
                                  (t) => DropdownMenuItem(value: t, child: Text(t)),
                                ),
                                DropdownMenuItem(
                                  value: IndiaLocations.manualOption,
                                  child: Text(l10n.enterManuallyOption),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedTaluka = val;
                                  if (val != IndiaLocations.manualOption) {
                                    _manualTalukaCtrl.clear();
                                  }
                                });
                              },
                              validator: (val) {
                                if ((val == null || val.isEmpty) &&
                                    _manualTalukaCtrl.text.trim().isEmpty) {
                                  return l10n.selectOrEnterTalukaErr;
                                }
                                return null;
                              },
                            ),
                          if (_isManualTaluka) ...[
                            if (!_isManualDistrict) const SizedBox(height: 12),
                            TextFormField(
                              controller: _manualTalukaCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                labelText: l10n.talukaRequiredLabel,
                                prefixIcon: Icon(Icons.holiday_village_outlined, color: accent),
                              ),
                              validator: (val) {
                                if (_isManualTaluka && (val == null || val.trim().isEmpty)) {
                                  return l10n.selectOrEnterTalukaErr;
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 14),

                          // Village / Town
                          TextFormField(
                            controller: _villageCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: l10n.villageRequiredLabel,
                              hintText: l10n.villagePlaceholder,
                              prefixIcon: Icon(Icons.location_on_outlined, color: accent),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return l10n.enterVillageErr;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),

                          // Farm Land Area (Acres)
                          TextFormField(
                            controller: _farmAreaCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: l10n.farmAreaLabel,
                              hintText: l10n.farmAreaHint,
                              prefixIcon: Icon(Icons.landscape_outlined, color: accent),
                            ),
                            validator: (val) {
                              final txt = (val ?? '').trim();
                              if (txt.isEmpty) return null;
                              final numVal = double.tryParse(txt);
                              if (numVal == null || numVal <= 0 || numVal > 100000) {
                                return l10n.invalidFarmAreaErr;
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    ElevatedButton(
                      onPressed: _isSaving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isSaving
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Theme.of(context).colorScheme.onPrimary,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              l10n.saveAndContinueButton,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
