import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../utils/notification_helper.dart';
import '../widgets/error_view.dart';

class ExpensesScreen extends StatefulWidget {
  final int initialTab;

  const ExpensesScreen({super.key, this.initialTab = 0});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

String _localizeExpenseCategory(AppLocalizations l10n, String cat) {
  switch (cat) {
    case 'All':
      return l10n.allFilter;
    case 'Seeds':
      return l10n.catSeeds;
    case 'Fertilizers':
      return l10n.catFertilizers;
    case 'Pesticides':
      return l10n.catPesticides;
    case 'Irrigation':
      return l10n.catIrrigation;
    case 'Labor':
      return l10n.catLabor;
    case 'Equipment':
      return l10n.catEquipment;
    case 'Transport':
      return l10n.catTransport;
    case 'Other':
      return l10n.catOther;
    default:
      return cat;
  }
}

class _ExpensesScreenState extends State<ExpensesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static const List<String> _categories = [
    'Seeds',
    'Fertilizers',
    'Pesticides',
    'Irrigation',
    'Labor',
    'Equipment',
    'Transport',
    'Other',
  ];

  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _expenses = [];
  double _totalExpensesInr = 0.0;
  String _selectedCategoryFilter = 'All';

  // Profit Calculator State
  final _calcFormKey = GlobalKey<FormState>();
  final _calcCropController = TextEditingController();
  final _yieldController = TextEditingController();
  final _priceController = TextEditingController();
  final _extraCostController = TextEditingController(text: '0');
  bool _isCalculating = false;
  Map<String, dynamic>? _profitResult;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    _loadExpenses();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _calcCropController.dispose();
    _yieldController.dispose();
    _priceController.dispose();
    _extraCostController.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final query = <String, String>{};
      if (_selectedCategoryFilter != 'All') {
        query['category'] = _selectedCategoryFilter;
      }
      final res = await ApiClient.get('/api/expenses', queryParams: query);
      if (!mounted) return;
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final list = data['expenses'] as List<dynamic>? ?? [];
      setState(() {
        _expenses = list.whereType<Map<String, dynamic>>().toList();
        _totalExpensesInr = (data['total_expenses_inr'] as num?)?.toDouble() ?? 0.0;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _showExpenseDialog({Map<String, dynamic>? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ExpenseFormDialog(
        existing: existing,
        categories: _categories,
      ),
    );

    if (saved == true && mounted) {
      final l10n = AppLocalizations.of(context)!;
      NotificationHelper.show(
        context,
        existing == null ? l10n.expenseAddedMsg : l10n.expenseUpdatedMsg,
      );
      _loadExpenses();
    }
  }

  Future<void> _deleteExpense(Map<String, dynamic> item) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteExpenseTitle),
        content: Text(
          l10n.deleteExpenseConfirm(
            '${item['title']} (${_inrFormat.format(item['amount_inr'] ?? 0)})',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.isDark(context)
                  ? AppTheme.colors(context).errorText
                  : Colors.red.shade700,
              foregroundColor: AppTheme.isDark(context)
                  ? const Color(0xFF0F172A)
                  : Colors.white,
            ),
            child: Text(l10n.deleteLabel),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiClient.delete('/api/expenses/${item['id']}');
      if (!mounted) return;
      NotificationHelper.show(context, l10n.expenseDeletedMsg);
      _loadExpenses();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _calculateProfit() async {
    if (!_calcFormKey.currentState!.validate()) return;
    setState(() => _isCalculating = true);
    try {
      final res = await ApiClient.post('/api/expenses/calculate', {
        'crop_name': _calcCropController.text.trim(),
        'expected_yield': double.parse(_yieldController.text.trim()),
        'selling_price_per_unit': double.parse(_priceController.text.trim()),
        'additional_cost': double.tryParse(_extraCostController.text.trim()) ?? 0.0,
      });
      if (!mounted) return;
      setState(() {
        _profitResult = res['data'] as Map<String, dynamic>?;
        _isCalculating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCalculating = false);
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
        title: Text(l10n.expensesProfit),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? colors.primary : Colors.white,
          unselectedLabelColor: isDark ? colors.mutedText : Colors.white70,
          indicatorColor: isDark ? colors.primary : Colors.white,
          tabs: [
            Tab(icon: const Icon(Icons.receipt_long), text: l10n.expensesTab),
            Tab(icon: const Icon(Icons.calculate_outlined), text: l10n.profitLossTab),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExpenseDialog(),
        backgroundColor: colors.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add),
        label: Text(l10n.addExpense),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildExpensesTab(l10n, colors),
          _buildCalculatorTab(l10n, colors),
        ],
      ),
    );
  }

  Widget _buildExpensesTab(AppLocalizations l10n, AgroColors colors) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: colors.primary));
    }
    if (_errorMessage != null) {
      return ErrorView(message: _errorMessage!, onRetry: _loadExpenses, retryLabel: l10n.retry);
    }

    return RefreshIndicator(
      onRefresh: _loadExpenses,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colors.softGreen,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.primary.withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.totalFarmExpenses,
                      style: TextStyle(fontSize: 13, color: colors.secondaryText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _inrFormat.format(_totalExpensesInr),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
                Icon(Icons.account_balance_wallet_outlined, size: 38, color: colors.primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['All', ..._categories].map((cat) {
                final selected = _selectedCategoryFilter == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_localizeExpenseCategory(l10n, cat)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _selectedCategoryFilter = cat);
                      _loadExpenses();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          if (_expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.receipt_outlined, size: 56, color: colors.secondaryText),
                  const SizedBox(height: 10),
                  Text(
                    l10n.noExpensesYet,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.primaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.noExpensesHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                  ),
                ],
              ),
            )
          else
            ..._expenses.map((item) {
              final amt = (item['amount_inr'] as num?)?.toDouble() ?? 0.0;
              final crop = item['crop_name']?.toString() ?? '';
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: CircleAvatar(
                    backgroundColor: colors.primary.withValues(alpha: 0.14),
                    child: Icon(Icons.currency_rupee, color: colors.primary),
                  ),
                  title: Text(
                    item['title']?.toString() ?? '',
                    style: TextStyle(fontWeight: FontWeight.bold, color: colors.primaryText),
                  ),
                  subtitle: Text(
                    [
                      _localizeExpenseCategory(l10n, item['category']?.toString() ?? ''),
                      if (crop.isNotEmpty) crop,
                      item['expense_date']?.toString() ?? '',
                    ].join(' • '),
                    style: TextStyle(fontSize: 12, color: colors.secondaryText),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _inrFormat.format(amt),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                          color: colors.primary,
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit') {
                            _showExpenseDialog(existing: item);
                          } else if (val == 'delete') {
                            _deleteExpense(item);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'edit', child: Text(l10n.editLabel)),
                          PopupMenuItem(value: 'delete', child: Text(l10n.deleteLabel)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCalculatorTab(AppLocalizations l10n, AgroColors colors) {
    final result = _profitResult;
    final bool isProfit = result?['is_profit'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
      child: Form(
        key: _calcFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.profitEstimatorTitle,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.profitEstimatorSubtitle,
                      style: TextStyle(fontSize: 12.5, color: colors.secondaryText),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _calcCropController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.filterByCropHint,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _yieldController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.expectedYieldInputLabel,
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim());
                        if (val == null || val <= 0) {
                          return l10n.enterYieldAndPrice;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _priceController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: l10n.expectedPriceInputLabel,
                        prefixText: '₹ ',
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim());
                        if (val == null || val <= 0) {
                          return l10n.enterYieldAndPrice;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _extraCostController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: l10n.additionalCostLabel,
                        prefixText: '₹ ',
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim());
                        if (val == null || val < 0) {
                          return l10n.requiredField;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isCalculating ? null : _calculateProfit,
                      icon: const Icon(Icons.calculate),
                      label: _isCalculating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.calculateProfitLoss),
                    ),
                  ],
                ),
              ),
            ),
            if (result != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isProfit ? colors.softGreen : colors.errorBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isProfit ? colors.primary : colors.errorBorder,
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isProfit ? Icons.trending_up : Icons.trending_down,
                          color: isProfit ? colors.primary : colors.errorText,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isProfit ? l10n.estimatedNetProfit : l10n.estimatedNetLoss,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isProfit ? colors.primary : colors.errorText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _inrFormat.format((result['net_profit_inr'] as num?)?.toDouble() ?? 0.0),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isProfit ? colors.primary : colors.errorText,
                      ),
                    ),
                    const Divider(height: 20),
                    _summaryRow(
                      colors,
                      l10n.grossRevenue,
                      _inrFormat.format((result['gross_revenue_inr'] as num?)?.toDouble() ?? 0.0),
                    ),
                    _summaryRow(
                      colors,
                      l10n.savedFarmExpenses,
                      _inrFormat.format((result['saved_expenses_inr'] as num?)?.toDouble() ?? 0.0),
                    ),
                    _summaryRow(
                      colors,
                      l10n.additionalCost,
                      _inrFormat.format((result['additional_cost_inr'] as num?)?.toDouble() ?? 0.0),
                    ),
                    _summaryRow(
                      colors,
                      l10n.totalExpenses,
                      _inrFormat.format((result['total_expenses_inr'] as num?)?.toDouble() ?? 0.0),
                    ),
                    _summaryRow(
                      colors,
                      l10n.roiLabel,
                      '${result['roi_pct'] ?? 0}%',
                    ),
                    _summaryRow(
                      colors,
                      l10n.breakEvenPrice,
                      _inrFormat.format((result['break_even_price_inr'] as num?)?.toDouble() ?? 0.0),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(AgroColors colors, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13.5, color: colors.secondaryText)),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseFormDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final List<String> categories;

  const _ExpenseFormDialog({
    this.existing,
    required this.categories,
  });

  @override
  State<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<_ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _cropCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _notesCtrl;
  late String _category;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    _cropCtrl = TextEditingController(text: existing?['crop_name']?.toString() ?? '');
    _amountCtrl = TextEditingController(
      text: existing != null ? (existing['amount_inr']?.toString() ?? '') : '',
    );
    _dateCtrl = TextEditingController(
      text: existing?['expense_date']?.toString() ??
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _notesCtrl = TextEditingController(text: existing?['notes']?.toString() ?? '');
    final initialCat = existing?['category']?.toString() ?? 'Seeds';
    _category = widget.categories.contains(initialCat) ? initialCat : 'Other';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _cropCtrl.dispose();
    _amountCtrl.dispose();
    _dateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final payload = {
        'title': _titleCtrl.text.trim(),
        'category': _category,
        'crop_name': _cropCtrl.text.trim(),
        'amount_inr': double.parse(_amountCtrl.text.trim()),
        'expense_date': _dateCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
      };
      if (widget.existing == null) {
        await ApiClient.post('/api/expenses', payload);
      } else {
        await ApiClient.patch('/api/expenses/${widget.existing!['id']}', payload);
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
      title: Text(widget.existing == null ? l10n.addExpense : l10n.editExpense),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.expenseTitleLabel),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return l10n.requiredField;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.categoryLabel),
                items: widget.categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(_localizeExpenseCategory(l10n, c), overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cropCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.cropOptionalLabel),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.amountInrLabel,
                  prefixText: '₹ ',
                ),
                validator: (v) {
                  final val = double.tryParse((v ?? '').trim());
                  if (val == null || val <= 0) {
                    return l10n.enterTitleAndAmount;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dateCtrl,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: l10n.dateLabel,
                  suffixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                onTap: () async {
                  final initial = DateTime.tryParse(_dateCtrl.text) ?? DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: initial,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    _dateCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.notesOptionalLabel),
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
