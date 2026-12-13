import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../widgets/disclaimer_banner.dart';
import '../widgets/error_view.dart';

class PriceScreen extends StatefulWidget {
  const PriceScreen({super.key});

  @override
  State<PriceScreen> createState() => _PriceScreenState();
}

class _PriceScreenState extends State<PriceScreen> {
  bool _isLoadingCommodities = true;
  bool _isLoadingPrediction = false;
  String? _errorMessage;

  List<dynamic> _commodities = [];
  List<String> _states = [];
  List<dynamic> _allMarkets = [];
  Map<String, List<String>> _commodityMarkets = {};
  Map<String, List<String>> _stateMarkets = {};
  Map<String, Map<String, String>> _marketDetails = {};

  String _selectedCommodity = 'Onion';
  String? _selectedState;
  String? _selectedMarket;
  String? _userDistrict;

  Map<String, dynamic>? _predictionData;
  String? _loadedLang;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = _currentLang();
    if (_loadedLang != lang) {
      _loadedLang = lang;
      _loadCommodities();
    }
  }

  String _currentLang() {
    try {
      return Provider.of<LocaleProvider>(context, listen: true).languageCode;
    } catch (_) {
      return Localizations.localeOf(context).languageCode;
    }
  }

  List<String> get _availableMarketsForCommodity {
    final specific = _commodityMarkets[_selectedCommodity];
    final base = (specific != null && specific.isNotEmpty)
        ? List<String>.from(specific)
        : _allMarkets.map((e) => e.toString()).toList();

    List<String> filtered;
    if (_selectedState != null) {
      final stMarkets = _stateMarkets[_selectedState!];
      if (stMarkets != null && stMarkets.isNotEmpty) {
        final byState = base.where((m) => stMarkets.contains(m)).toList();
        filtered = byState.isNotEmpty ? byState : base;
      } else {
        filtered = base;
      }
    } else {
      filtered = base;
    }

    final userDist = (_userDistrict ?? '').trim().toLowerCase();
    filtered.sort((a, b) {
      if (userDist.isNotEmpty) {
        final da = (_marketDetails[a]?['district'] ?? '').toLowerCase();
        final db = (_marketDetails[b]?['district'] ?? '').toLowerCase();
        final aLocal = da == userDist;
        final bLocal = db == userDist;
        if (aLocal != bLocal) return aLocal ? -1 : 1;
      }
      return a.compareTo(b);
    });
    return filtered;
  }

  String _formatMarketLabel(String market) {
    final info = _marketDetails[market];
    if (info == null) return market;
    final district = (info['district'] ?? '').trim();
    final state = (info['state'] ?? '').trim();
    if (_selectedState != null) {
      return district.isNotEmpty && !market.toLowerCase().contains(district.toLowerCase())
          ? '$market ($district)'
          : market;
    }
    if (district.isNotEmpty && state.isNotEmpty) {
      return '$market ($district, $state)';
    }
    if (state.isNotEmpty) {
      return '$market ($state)';
    }
    return market;
  }

  Future<void> _loadCommodities() async {
    final lang = _currentLang();
    String? preferredState;
    String? preferredDistrict;
    try {
      final user = Provider.of<AuthProvider>(context, listen: false).currentUser;
      preferredState = user?.state.trim();
      preferredDistrict = user?.district?.trim();
    } catch (_) {}

    setState(() {
      _isLoadingCommodities = true;
      _errorMessage = null;
    });

    try {
      final res = await ApiClient.get('/api/price/commodities', queryParams: {'lang': lang});
      if (!mounted) return;
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? {};
        final commodities = data['commodities'] as List<dynamic>? ?? [];
        final states = (data['states'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
        final markets = data['markets'] as List<dynamic>? ?? [];
        final rawMap = data['commodity_markets'] as Map<String, dynamic>? ?? {};
        final parsedMap = <String, List<String>>{};
        rawMap.forEach((key, value) {
          if (value is List) {
            parsedMap[key] = value.map((e) => e.toString()).toList();
          }
        });
        final rawStateMap = data['state_markets'] as Map<String, dynamic>? ?? {};
        final parsedStateMap = <String, List<String>>{};
        rawStateMap.forEach((key, value) {
          if (value is List) {
            parsedStateMap[key] = value.map((e) => e.toString()).toList();
          }
        });
        final rawDetails = data['market_details'] as Map<String, dynamic>? ?? {};
        final parsedDetails = <String, Map<String, String>>{};
        rawDetails.forEach((key, value) {
          if (value is Map) {
            parsedDetails[key] = {
              'market': value['market']?.toString() ?? key,
              'district': value['district']?.toString() ?? '',
              'state': value['state']?.toString() ?? '',
            };
          }
        });

        String? resolvedState;
        if (preferredState != null && preferredState.isNotEmpty) {
          for (final s in states) {
            if (s.toLowerCase() == preferredState.toLowerCase()) {
              resolvedState = s;
              break;
            }
          }
        }
        resolvedState ??= states.contains('Maharashtra') ? 'Maharashtra' : null;

        setState(() {
          _commodities = commodities;
          _states = states;
          _allMarkets = markets;
          _commodityMarkets = parsedMap;
          _stateMarkets = parsedStateMap;
          _marketDetails = parsedDetails;
          _userDistrict = preferredDistrict;
          _selectedState = resolvedState;
          if (_commodities.isNotEmpty &&
              !_commodities.any((c) => c['key'] == _selectedCommodity)) {
            _selectedCommodity = _commodities.first['key'].toString();
          }
          _selectedMarket = null;
          _isLoadingCommodities = false;
        });
        await _fetchPricePrediction();
      } else {
        setState(() {
          _errorMessage = res['error'] ?? AppLocalizations.of(context)!.requestFailed;
          _isLoadingCommodities = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoadingCommodities = false;
      });
    }
  }

  Future<void> _fetchPricePrediction() async {
    final lang = _currentLang();
    setState(() {
      _isLoadingPrediction = true;
      _errorMessage = null;
    });

    try {
      final query = {
        'commodity': _selectedCommodity,
        'lang': lang,
      };
      if (_selectedState != null) {
        query['state'] = _selectedState!;
      }
      if (_selectedMarket != null) {
        query['market'] = _selectedMarket!;
      }

      final res = await ApiClient.get('/api/price/predict', queryParams: query);
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _predictionData = res['data'];
        });
      } else {
        setState(() => _errorMessage = res['error'] ?? AppLocalizations.of(context)!.requestFailed);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoadingPrediction = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);

    if (_isLoadingCommodities) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.priceTitle)),
        body: Center(child: CircularProgressIndicator(color: colors.primary)),
      );
    }

    if (_commodities.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.priceTitle)),
        body: ErrorView(
          message: _errorMessage ?? l10n.requestFailed,
          onRetry: _loadCommodities,
          retryLabel: l10n.retry,
        ),
      );
    }

    final marketOptions = _availableMarketsForCommodity;
    final effectiveMarket =
        (_selectedMarket != null && marketOptions.contains(_selectedMarket))
            ? _selectedMarket
            : null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.priceTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.priceSubtitle,
              style: TextStyle(fontSize: 14, color: colors.secondaryText),
            ),
            const SizedBox(height: 14),

            // Dropdown Selectors Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.selectCommodity, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      key: ValueKey('comm_${_commodities.length}_${_currentLang()}'),
                      initialValue: _selectedCommodity,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                      items: _commodities.map<DropdownMenuItem<String>>((c) {
                        return DropdownMenuItem<String>(
                          value: c['key'].toString(),
                          child: Text(
                            c['name']?.toString() ?? c['key'].toString(),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedCommodity = val;
                            _selectedMarket = null;
                          });
                          _fetchPricePrediction();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_states.isNotEmpty) ...[
                      Text(l10n.selectState, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        key: ValueKey('st_${_states.length}'),
                        initialValue: _selectedState,
                        isExpanded: true,
                        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(l10n.allStates, overflow: TextOverflow.ellipsis),
                          ),
                          ..._states.map<DropdownMenuItem<String?>>((s) {
                            return DropdownMenuItem<String?>(
                              value: s,
                              child: Text(s, overflow: TextOverflow.ellipsis),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedState = val;
                            _selectedMarket = null;
                          });
                          _fetchPricePrediction();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(l10n.selectMarket, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String?>(
                      key: ValueKey('mkt_${_selectedCommodity}_${_selectedState ?? "all"}_${marketOptions.length}'),
                      initialValue: effectiveMarket,
                      isExpanded: true,
                      decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(l10n.allRegionalMandis, overflow: TextOverflow.ellipsis),
                        ),
                        ...marketOptions.map<DropdownMenuItem<String?>>((m) {
                          return DropdownMenuItem<String?>(
                            value: m,
                            child: Text(_formatMarketLabel(m), overflow: TextOverflow.ellipsis),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedMarket = val);
                        _fetchPricePrediction();
                      },
                    ),
                  ],
                ),
              ),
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

            if (_isLoadingPrediction) ...[
              const SizedBox(height: 40),
              Center(child: CircularProgressIndicator(color: colors.primary)),
            ] else if (_predictionData != null) ...[
              const SizedBox(height: 16),
              _buildTrendSummaryCard(_predictionData!, l10n),
              const SizedBox(height: 16),
              _buildChartCard(_predictionData!, l10n),
              const SizedBox(height: 12),
              DisclaimerBanner(text: _predictionData!['disclaimer'] ?? l10n.priceDisclaimer),
            ],

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendSummaryCard(Map<String, dynamic> data, AppLocalizations l10n) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final current = data['current_price'] ?? 0.0;
    final forecast7 = data['forecast_7_days'] ?? 0.0;
    final forecast30 = data['forecast_30_days'] ?? 0.0;
    final trendStr = data['trend'] ?? '';
    final trendEn = data['trend_en'] ?? 'Stable';
    final changePct = (data['trend_change_pct'] as num?)?.toDouble() ?? 0.0;
    final lastDate = data['last_actual_date']?.toString() ?? '';

    Color trendColor;
    IconData trendIcon;
    if (trendEn == 'Rising') {
      trendColor = colors.primary;
      trendIcon = Icons.trending_up;
    } else if (trendEn == 'Falling') {
      trendColor = colors.errorText;
      trendIcon = Icons.trending_down;
    } else {
      trendColor = isDark ? colors.info : Colors.blue.shade700;
      trendIcon = Icons.trending_flat;
    }

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        data['commodity'] ?? '',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors.primaryText),
                      ),
                      Text(
                        "${data['market'] ?? ''}, ${data['state'] ?? ''}",
                        style: TextStyle(color: colors.secondaryText, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: trendColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: trendColor),
                  ),
                  child: Row(
                    children: [
                      Icon(trendIcon, color: trendColor, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        "$trendStr (${changePct >= 0 ? '+' : ''}$changePct%)",
                        style: TextStyle(color: trendColor, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: _buildPriceStat(
                    l10n.currentPrice,
                    "₹$current",
                    colors.primaryText,
                    badge: lastDate.isNotEmpty ? '${l10n.actualBadge} ($lastDate)' : l10n.actualBadge,
                    badgeColor: colors.primary,
                    l10n: l10n,
                  ),
                ),
                Expanded(
                  child: _buildPriceStat(
                    l10n.forecast7Days,
                    "₹$forecast7",
                    trendColor,
                    badge: l10n.predictedBadge,
                    badgeColor: colors.accent,
                    l10n: l10n,
                  ),
                ),
                Expanded(
                  child: _buildPriceStat(
                    l10n.forecast30Days,
                    "₹$forecast30",
                    isDark ? colors.secondary : Colors.blueGrey.shade800,
                    badge: l10n.predictedBadge,
                    badgeColor: isDark ? colors.info : colors.accent,
                    l10n: l10n,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceStat(
    String label,
    String value,
    Color color, {
    required String badge,
    required Color badgeColor,
    required AppLocalizations l10n,
  }) {
    final colors = AppTheme.colors(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            badge,
            style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: badgeColor),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: colors.secondaryText),
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color)),
        Text(l10n.pricePerQuintal, style: TextStyle(fontSize: 10, color: colors.secondaryText)),
      ],
    );
  }

  Widget _buildChartCard(Map<String, dynamic> data, AppLocalizations l10n) {
    final List<dynamic> history = data['history'] ?? [];
    if (history.isEmpty) return const SizedBox.shrink();

    final colors = AppTheme.colors(context);
    final List<FlSpot> actualSpots = [];
    double minPrice = double.infinity;
    double maxPrice = 0.0;

    for (int i = 0; i < history.length; i++) {
      final p = (history[i]['modal_price'] as num).toDouble();
      actualSpots.add(FlSpot(i.toDouble(), p));
      if (p < minPrice) minPrice = p;
      if (p > maxPrice) maxPrice = p;
    }

    final pred7 = (data['forecast_7_days'] as num).toDouble();
    final pred30 = (data['forecast_30_days'] as num).toDouble();
    final lastIdx = (history.length - 1).toDouble();
    final List<FlSpot> forecastSpots = [
      actualSpots.last,
      FlSpot(lastIdx + 2, pred7),
      FlSpot(lastIdx + 5, pred30),
    ];
    for (final v in [pred7, pred30]) {
      if (v < minPrice) minPrice = v;
      if (v > maxPrice) maxPrice = v;
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.pastPricesChart, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _legendItem(colors.primary, l10n.actualMandiPriceLegend, dashed: false),
                _legendItem(colors.accent, l10n.predictedForecastLegend, dashed: true),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 210,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: colors.divider,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 46,
                        getTitlesWidget: (value, meta) => Text(
                          '₹${value.toInt()}',
                          style: TextStyle(fontSize: 10, color: colors.secondaryText),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx == (lastIdx + 2).toInt()) {
                            return Text('+7d', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: colors.accent));
                          }
                          if (idx == (lastIdx + 5).toInt()) {
                            return Text('+30d', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: colors.accent));
                          }
                          if (idx >= 0 && idx < history.length) {
                            final dateStr = history[idx]['date']?.toString() ?? '';
                            final shortDate = dateStr.length >= 10 ? dateStr.substring(5) : dateStr;
                            return Text(shortDate, style: TextStyle(fontSize: 9.5, color: colors.secondaryText));
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minY: (minPrice * 0.9).floorToDouble(),
                  maxY: (maxPrice * 1.1).ceilToDouble(),
                  lineBarsData: [
                    LineChartBarData(
                      spots: actualSpots,
                      isCurved: true,
                      color: colors.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: colors.primary.withValues(alpha: 0.14),
                      ),
                    ),
                    LineChartBarData(
                      spots: forecastSpots,
                      isCurved: false,
                      color: colors.accent,
                      barWidth: 3,
                      dashArray: [6, 4],
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: colors.accent.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(Color color, String label, {required bool dashed}) {
    final colors = AppTheme.colors(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (dashed) ...[
          const SizedBox(width: 2),
          Container(width: 6, height: 3, color: color),
        ],
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 11.5, color: colors.secondaryText)),
      ],
    );
  }
}
