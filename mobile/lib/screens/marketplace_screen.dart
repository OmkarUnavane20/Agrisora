import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/server_provider.dart';
import '../utils/notification_helper.dart';
import '../widgets/error_view.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

String _localizeMarketCategory(AppLocalizations l10n, String cat) {
  switch (cat) {
    case 'All':
      return l10n.allFilter;
    case 'Grains':
      return l10n.catGrains;
    case 'Vegetables':
      return l10n.catVegetables;
    case 'Fruits':
      return l10n.catFruits;
    case 'Pulses':
      return l10n.catPulses;
    case 'Oilseeds':
      return l10n.catOilseeds;
    case 'Spices':
      return l10n.catSpices;
    case 'Cotton & Fiber':
      return l10n.catCottonFiber;
    case 'Seeds & Saplings':
      return l10n.catSeedsSaplings;
    case 'Other':
      return l10n.catOther;
    default:
      return cat;
  }
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  static const List<String> _categories = [
    'Grains',
    'Vegetables',
    'Fruits',
    'Pulses',
    'Oilseeds',
    'Spices',
    'Cotton & Fiber',
    'Seeds & Saplings',
    'Other',
  ];

  final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = true;
  bool _mineOnly = false;
  String _selectedCategory = 'All';
  String? _errorMessage;
  List<Map<String, dynamic>> _products = [];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final query = <String, String>{};
      if (_searchController.text.trim().isNotEmpty) {
        query['q'] = _searchController.text.trim();
      }
      if (_selectedCategory != 'All') {
        query['category'] = _selectedCategory;
      }
      if (_mineOnly) {
        query['mine'] = 'true';
        query['include_unavailable'] = 'true';
      }
      final res = await ApiClient.get('/api/marketplace/products', queryParams: query);
      if (!mounted) return;
      final raw = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _products = raw.whereType<Map<String, dynamic>>().toList();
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

  Future<void> _showProductForm({Map<String, dynamic>? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ProductFormDialog(
        existing: existing,
        categories: _categories,
        picker: _picker,
      ),
    );

    if (saved == true && mounted) {
      final l10n = AppLocalizations.of(context)!;
      NotificationHelper.show(
        context,
        existing == null ? l10n.publishedMarketplaceMsg : l10n.listingUpdatedMsg,
      );
      _loadProducts();
    }
  }

  Future<void> _deleteProduct(Map<String, dynamic> product) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteListingTitle),
        content: Text(l10n.deleteListingConfirm(product['title']?.toString() ?? '')),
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
      await ApiClient.delete('/api/marketplace/products/${product['id']}');
      if (!mounted) return;
      NotificationHelper.show(context, l10n.listingRemovedMsg);
      _loadProducts();
    } catch (e) {
      if (!mounted) return;
      NotificationHelper.show(context, e.toString(), isError: true);
    }
  }

  void _showProductDetails(Map<String, dynamic> product) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final baseUrl = Provider.of<ServerProvider>(context, listen: false).baseUrl;
    final currentUid = Provider.of<AuthProvider>(context, listen: false).currentUser?.uid;
    final isOwner = currentUid != null && currentUid == product['farmer_uid'];
    final mobile = product['farmer_mobile']?.toString() ?? '';
    final imageName = product['image_filename']?.toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (imageName != null && imageName.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      '$baseUrl/uploads/$imageName',
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product['title']?.toString() ?? '',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryText,
                        ),
                      ),
                    ),
                    Chip(label: Text(_localizeMarketCategory(l10n, product['category']?.toString() ?? 'Other'))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_inrFormat.format(product['price_per_unit_inr'] ?? 0)} / ${product['unit'] ?? 'Quintal'}  •  ${product['quantity']} ${product['unit'] ?? 'Quintal'}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
                if ((product['description']?.toString() ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    product['description'].toString(),
                    style: TextStyle(fontSize: 14, color: colors.primaryText, height: 1.4),
                  ),
                ],
                const Divider(height: 24),
                Text(
                  l10n.sellerInformation,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: colors.softGreen,
                    child: Icon(Icons.agriculture, color: colors.primary),
                  ),
                  title: Text(product['farmer_name']?.toString() ?? 'Farmer'),
                  subtitle: Text(
                    [
                      product['farmer_location']?.toString() ?? '',
                      if (mobile.isNotEmpty) 'Mobile: $mobile',
                    ].where((s) => s.isNotEmpty).join('\n'),
                  ),
                ),
                const SizedBox(height: 12),
                if (mobile.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: mobile));
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                      }
                      if (mounted) {
                        NotificationHelper.show(
                          context,
                          'Seller phone ($mobile) copied to clipboard for business inquiry.',
                        );
                      }
                    },
                    icon: const Icon(Icons.phone_in_talk),
                    label: Text('${l10n.contactSeller} ($mobile)'),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.secondarySurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      l10n.sellerPhoneUnavailable,
                      style: TextStyle(color: colors.secondaryText),
                    ),
                  ),
                if (isOwner) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showProductForm(existing: product);
                          },
                          icon: const Icon(Icons.edit),
                          label: Text(l10n.editLabel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _deleteProduct(product);
                          },
                          icon: Icon(Icons.delete_outline, color: colors.errorText),
                          label: Text(l10n.deleteLabel, style: TextStyle(color: colors.errorText)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final baseUrl = Provider.of<ServerProvider>(context).baseUrl;
    final currentUid = Provider.of<AuthProvider>(context).currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.farmerMarketplace),
        actions: [
          IconButton(
            icon: Icon(_mineOnly ? Icons.storefront : Icons.inventory_2_outlined),
            tooltip: _mineOnly ? l10n.allListingsTab : l10n.myListingsTab,
            onPressed: () {
              setState(() => _mineOnly = !_mineOnly);
              _loadProducts();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductForm(),
        backgroundColor: colors.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        icon: const Icon(Icons.add_business),
        label: Text(l10n.sellProduce),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadProducts(),
                  decoration: InputDecoration(
                    hintText: l10n.searchMarketplaceHint,
                    prefixIcon: Icon(Icons.search, color: colors.primary),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _loadProducts();
                            },
                          ),
                        IconButton(
                          icon: Icon(Icons.arrow_forward, color: colors.primary),
                          onPressed: _loadProducts,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: ['All', ..._categories].map((cat) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_localizeMarketCategory(l10n, cat)),
                          selected: _selectedCategory == cat,
                          onSelected: (_) {
                            setState(() => _selectedCategory = cat);
                            _loadProducts();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: colors.primary))
                : _errorMessage != null
                    ? ErrorView(message: _errorMessage!, onRetry: _loadProducts, retryLabel: l10n.retry)
                    : _products.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.store_mall_directory_outlined,
                                    size: 64,
                                    color: colors.secondaryText.withValues(alpha: 0.7),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _mineOnly
                                        ? l10n.noMyListingsYet
                                        : l10n.noListingsMatch,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: colors.primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    l10n.marketplaceEmptyHint,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: colors.secondaryText),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadProducts,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              itemCount: _products.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final p = _products[index];
                                final isOwner = currentUid != null && currentUid == p['farmer_uid'];
                                final img = p['image_filename']?.toString();

                                return Card(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _showProductDetails(p),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 72,
                                            height: 72,
                                            decoration: BoxDecoration(
                                              color: colors.softGreen,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: img != null && img.isNotEmpty
                                                ? ClipRRect(
                                                    borderRadius: BorderRadius.circular(12),
                                                    child: Image.network(
                                                      '$baseUrl/uploads/$img',
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, _, _) => Icon(
                                                        Icons.agriculture,
                                                        color: colors.primary,
                                                        size: 32,
                                                      ),
                                                    ),
                                                  )
                                                : Icon(
                                                    Icons.agriculture,
                                                    color: colors.primary,
                                                    size: 32,
                                                  ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        p['title']?.toString() ?? '',
                                                        style: TextStyle(
                                                          fontSize: 16,
                                                          fontWeight: FontWeight.bold,
                                                          color: colors.primaryText,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                    if (isOwner)
                                                      Container(
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: colors.softGreen,
                                                          borderRadius: BorderRadius.circular(10),
                                                        ),
                                                        child: Text(
                                                          l10n.mineBadge,
                                                          style: TextStyle(
                                                            fontSize: 10.5,
                                                            fontWeight: FontWeight.bold,
                                                            color: colors.primary,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${_inrFormat.format(p['price_per_unit_inr'] ?? 0)} / ${p['unit'] ?? 'Quintal'}  •  ${p['quantity']} ${p['unit'] ?? ''}',
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: colors.primary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${p['farmer_name']} • ${p['farmer_location']}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: colors.secondaryText,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final List<String> categories;
  final ImagePicker picker;

  const _ProductFormDialog({
    this.existing,
    required this.categories,
    required this.picker,
  });

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _descCtrl;
  late String _category;
  File? _pickedImage;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    _qtyCtrl = TextEditingController(text: existing?['quantity']?.toString() ?? '');
    _unitCtrl = TextEditingController(text: existing?['unit']?.toString() ?? 'Quintal');
    _priceCtrl = TextEditingController(
      text: existing?['price_per_unit_inr']?.toString() ?? '',
    );
    _descCtrl = TextEditingController(text: existing?['description']?.toString() ?? '');
    final initialCat = existing?['category']?.toString() ?? 'Grains';
    _category = widget.categories.contains(initialCat) ? initialCat : 'Other';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final existing = widget.existing;
      if (existing == null) {
        if (_pickedImage != null) {
          await ApiClient.postMultipart(
            '/api/marketplace/products',
            'image',
            _pickedImage!,
            fields: {
              'title': _titleCtrl.text.trim(),
              'category': _category,
              'quantity': _qtyCtrl.text.trim(),
              'unit': _unitCtrl.text.trim(),
              'price_per_unit_inr': _priceCtrl.text.trim(),
              'description': _descCtrl.text.trim(),
            },
          );
        } else {
          await ApiClient.post('/api/marketplace/products', {
            'title': _titleCtrl.text.trim(),
            'category': _category,
            'quantity': double.parse(_qtyCtrl.text.trim()),
            'unit': _unitCtrl.text.trim(),
            'price_per_unit_inr': double.parse(_priceCtrl.text.trim()),
            'description': _descCtrl.text.trim(),
          });
        }
      } else {
        await ApiClient.patch('/api/marketplace/products/${existing['id']}', {
          'title': _titleCtrl.text.trim(),
          'category': _category,
          'quantity': double.parse(_qtyCtrl.text.trim()),
          'unit': _unitCtrl.text.trim(),
          'price_per_unit_inr': double.parse(_priceCtrl.text.trim()),
          'description': _descCtrl.text.trim(),
        });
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
      title: Text(widget.existing == null ? l10n.listProduceTitle : l10n.editListingTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.productTitleLabel),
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
                        child: Text(_localizeMarketCategory(l10n, c), overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qtyCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: l10n.quantityLabel),
                      validator: (v) {
                        final q = double.tryParse((v ?? '').trim());
                        if (q == null || q <= 0) return l10n.requiredField;
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _unitCtrl,
                      decoration: InputDecoration(labelText: l10n.unitLabel),
                      validator: (v) => (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: l10n.pricePerUnitLabel,
                  prefixText: '₹ ',
                ),
                validator: (v) {
                  final p = double.tryParse((v ?? '').trim());
                  if (p == null || p <= 0) return l10n.fillTitleQtyPrice;
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.qualityDetailsLabel,
                ),
              ),
              if (widget.existing == null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await widget.picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1024,
                      maxHeight: 1024,
                      imageQuality: 85,
                    );
                    if (file != null && mounted) {
                      setState(() => _pickedImage = File(file.path));
                    }
                  },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _pickedImage == null ? l10n.chooseGallery : l10n.okLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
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
