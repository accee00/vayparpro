import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/scanner/domain/entities/scan_result.dart';

/// Full-screen Add / Edit Product form supporting packaged & loose goods,
/// discounts, opening stock, low-stock threshold, multiple barcodes, and
/// active/inactive status.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.initialProduct});

  final Product? initialProduct;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const _defaultCategories = <String>[
    'Groceries',
    'Dairy',
    'Snacks',
    'Beverages',
    'Spices',
    'Personal Care',
    'Household',
  ];

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _purchaseController;
  late final TextEditingController _sellingController;
  late final TextEditingController _mrpController;
  late final TextEditingController _discountController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockController;
  final TextEditingController _barcodeInputController = TextEditingController();

  late ProductType _productType;
  late ProductUnit _unit;
  late DiscountType _discountType;
  late List<String> _barcodes;
  late bool _isActive;
  bool _submitted = false;

  bool get _isEditing =>
      widget.initialProduct != null && widget.initialProduct!.id.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final p = widget.initialProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _categoryController = TextEditingController(text: p?.category ?? '');
    _purchaseController = TextEditingController(
      text: _formatNumOrEmpty(p?.purchasePrice),
    );
    _sellingController = TextEditingController(
      text: _formatNumOrEmpty(p?.sellingPrice),
    );
    _mrpController = TextEditingController(text: _formatNumOrEmpty(p?.mrp));
    _discountController = TextEditingController(
      text: _formatNumOrEmpty(p?.discountValue),
    );
    _stockController = TextEditingController(
      text: p == null ? '' : Product.formatQuantity(p.stockQuantity),
    );
    _lowStockController = TextEditingController(
      text: p == null ? '' : Product.formatQuantity(p.lowStockThreshold),
    );

    _productType = p?.productType ?? ProductType.packaged;
    _unit = p != null && p.unit.type == _productType
        ? p.unit
        : ProductUnit.defaultFor(_productType);
    _discountType = p?.discountType ?? DiscountType.none;
    _barcodes = List<String>.from(p?.barcodes ?? const []);
    _isActive = p?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _purchaseController.dispose();
    _sellingController.dispose();
    _mrpController.dispose();
    _discountController.dispose();
    _stockController.dispose();
    _lowStockController.dispose();
    _barcodeInputController.dispose();
    super.dispose();
  }

  static String _formatNumOrEmpty(double? value) {
    if (value == null || value <= 0) return '';
    return Product.formatQuantity(value);
  }

  double _parseDouble(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  Product get _draftProduct {
    return Product(
      id: widget.initialProduct?.id ?? '',
      storeId: widget.initialProduct?.storeId ?? '',
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      barcodes: _barcodes,
      productType: _productType,
      unit: _unit,
      purchasePrice: _parseDouble(_purchaseController),
      sellingPrice: _parseDouble(_sellingController),
      mrp: _parseDouble(_mrpController),
      discountType: _discountType,
      discountValue: _discountType == DiscountType.none
          ? 0
          : _parseDouble(_discountController),
      stockQuantity: _parseDouble(_stockController),
      lowStockThreshold: _parseDouble(_lowStockController),
      isActive: _isActive,
      imageUrl: widget.initialProduct?.imageUrl ?? '',
      createdAt: widget.initialProduct?.createdAt,
    );
  }

  void _setProductType(ProductType type) {
    if (_productType == type) return;
    setState(() {
      _productType = type;
      _unit = ProductUnit.defaultFor(type);
    });
  }

  Product? _findBarcodeConflict(String rawCode) {
    final normalized = rawCode.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final currentId = widget.initialProduct?.id ?? '';
    for (final product in context.read<ProductBloc>().state.products) {
      if (product.id == currentId) continue;
      if (product.barcodes.any((b) => b.trim().toLowerCase() == normalized)) {
        return product;
      }
    }
    return null;
  }

  Future<void> _showDuplicateBarcodeDialog({
    required String barcode,
    required Product existing,
  }) async {
    final c = context.colors;
    final openExisting = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Barcode already in use'),
        content: Text(
          '"$barcode" is already assigned to "${existing.name}" '
          '(${Product.formatRupees(existing.effectivePrice)}/${existing.unit.symbol}).\n\n'
          'Each barcode can only belong to one product.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
            ),
            child: const Text('Edit existing'),
          ),
        ],
      ),
    );

    if (openExisting == true && mounted) {
      context.pushReplacement(AppRoutes.productForm, extra: existing);
    }
  }

  Future<void> _appendBarcode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) return;
    if (code.length > 128) {
      showAppSnackBar(
        context,
        'Barcode must be 128 characters or fewer',
        type: SnackBarType.failure,
      );
      return;
    }
    if (_barcodes.any((b) => b.trim().toLowerCase() == code.toLowerCase())) {
      showAppSnackBar(
        context,
        'Barcode already added',
        type: SnackBarType.failure,
      );
      return;
    }
    if (_barcodes.length >= 20) {
      showAppSnackBar(
        context,
        'Maximum 20 barcodes per product',
        type: SnackBarType.failure,
      );
      return;
    }

    // Strictly block barcodes already assigned to another product.
    final existing = _findBarcodeConflict(code);
    if (existing != null) {
      await _showDuplicateBarcodeDialog(barcode: code, existing: existing);
      return;
    }

    setState(() {
      _barcodes.add(code);
      _barcodeInputController.clear();
    });
  }

  void _addBarcode() {
    _appendBarcode(_barcodeInputController.text);
  }

  Future<void> _scanBarcode() async {
    final result = await context.push<String>(
      AppRoutes.scan,
      extra: ScanMode.pickBarcode,
    );
    if (!mounted || result == null || result.trim().isEmpty) return;
    await _appendBarcode(result);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final pendingBarcode = _barcodeInputController.text.trim();
    if (pendingBarcode.isNotEmpty) {
      if (pendingBarcode.length > 128) {
        showAppSnackBar(
          context,
          'Barcode must be 128 characters or fewer',
          type: SnackBarType.failure,
        );
        return;
      }
      final pendingConflict = _findBarcodeConflict(pendingBarcode);
      if (pendingConflict != null) {
        await _showDuplicateBarcodeDialog(
          barcode: pendingBarcode,
          existing: pendingConflict,
        );
        return;
      }
      if (!_barcodes.any(
            (b) => b.trim().toLowerCase() == pendingBarcode.toLowerCase(),
          ) &&
          _barcodes.length < 20) {
        _barcodes.add(pendingBarcode);
        _barcodeInputController.clear();
      }
    }

    for (final code in _barcodes) {
      final conflict = _findBarcodeConflict(code);
      if (conflict != null) {
        await _showDuplicateBarcodeDialog(barcode: code, existing: conflict);
        return;
      }
    }

    if (!mounted) return;
    _submitted = true;
    context.read<ProductBloc>().add(SaveProductRequested(_draftProduct));
  }

  Future<void> _confirmDelete() async {
    final p = widget.initialProduct;
    if (p == null || p.id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text(
          'Remove "${p.name}" from your catalogue? You can also mark it inactive to keep history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _submitted = true;
      context.read<ProductBloc>().add(DeleteProductRequested(p.id));
    }
  }

  String? _validateNonNegative(String? v, {bool required = false}) {
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) {
      return required ? 'Required' : null;
    }
    final num = double.tryParse(trimmed);
    if (num == null || num < 0) return 'Enter 0 or more';
    if (num > 10000000) return 'Too large';
    return null;
  }

  String? _validateDiscount(String? v) {
    if (_discountType == DiscountType.none) return null;
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) return null;
    final num = double.tryParse(trimmed);
    if (num == null || num < 0) return 'Enter 0 or more';
    if (_discountType == DiscountType.percent && num > 100) {
      return 'Max 100%';
    }
    final selling = _parseDouble(_sellingController);
    if (_discountType == DiscountType.flat && selling > 0 && num > selling) {
      return 'Exceeds price';
    }
    return null;
  }

  String? _validateStock(String? v) {
    final base = _validateNonNegative(v);
    if (base != null) return base;
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) return null;
    if (!_unit.allowsFraction) {
      final num = double.parse(trimmed);
      if (num != num.roundToDouble()) {
        return 'Whole number for ${_unit.symbol}';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<ProductBloc, ProductState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == ProductStatus.saved ||
            state.status == ProductStatus.deleted) {
          _submitted = false;
          if (state.successMessage != null) {
            showAppSnackBar(context, state.successMessage!);
          }
          Navigator.of(context).maybePop();
        } else if (state.status == ProductStatus.failure &&
            state.errorMessage != null) {
          _submitted = false;
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, state) {
        final suggestedCategories = <String>{
          ...state.categories,
          ..._defaultCategories,
        }.toList(growable: false);

        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    _buildTopBar(context),
                    Expanded(
                      child: Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _LivePriceCard(draft: _draftProduct),
                              const SizedBox(height: 18),
                              _SectionHeader(
                                'BARCODE SCAN (${_barcodes.length}/20)',
                              ),
                              const SizedBox(height: 8),
                              _SectionCard(
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: AppTextField(
                                          label: 'Scan or enter barcode',
                                          controller: _barcodeInputController,
                                          hint: 'EAN-13, UPC, Code 128…',
                                          textInputAction: TextInputAction.done,
                                          onSubmitted: (_) => _addBarcode(),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        height: 46,
                                        child: OutlinedButton(
                                          onPressed: _addBarcode,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: c.textPrimary,
                                            backgroundColor: c.stage,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            side: BorderSide(
                                              color: c.borderStrong,
                                              width: 1,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.md,
                                                  ),
                                            ),
                                          ),
                                          child: const Text(
                                            'Add',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Tooltip(
                                        message: 'Open camera scanner',
                                        child: Material(
                                          color: c.cash.withValues(
                                            alpha: context.isDarkMode
                                                ? 0.16
                                                : 0.11,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.md,
                                          ),
                                          child: InkWell(
                                            onTap: _scanBarcode,
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                            child: Container(
                                              height: 46,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: c.cash.withValues(
                                                    alpha: context.isDarkMode
                                                        ? 0.50
                                                        : 0.42,
                                                  ),
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadius.md,
                                                    ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  AppSvgIcon(
                                                    AppIcons.scan,
                                                    size: 19,
                                                    color: c.cash,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'Scan',
                                                    style: context
                                                        .textTheme
                                                        .labelMedium
                                                        ?.copyWith(
                                                          color: c.cash,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_barcodes.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final code in _barcodes)
                                          Container(
                                            padding: const EdgeInsets.fromLTRB(
                                              9,
                                              5,
                                              4,
                                              5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: c.stage,
                                              border: Border.all(
                                                color: c.borderStrong,
                                                width: 1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadius.sm,
                                                  ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.qr_code_rounded,
                                                  size: 13,
                                                  color: c.textSecondary,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  code,
                                                  style: context
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        color: c.textPrimary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: 11.5,
                                                        fontFeatures: const [
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                ),
                                                const SizedBox(width: 2),
                                                InkWell(
                                                  onTap: () => setState(
                                                    () =>
                                                        _barcodes.remove(code),
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(2),
                                                    child: Icon(
                                                      Icons.close_rounded,
                                                      size: 13,
                                                      color: c.textTertiary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 18),
                              const _SectionHeader('BASIC DETAILS'),
                              const SizedBox(height: 8),
                              _SectionCard(
                                children: [
                                  AppTextField(
                                    label: 'Product name *',
                                    controller: _nameController,
                                    hint: 'e.g. Aashirvaad Atta 5kg',
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (v) {
                                      final req = Validators.requiredField(
                                        v,
                                        'Enter product name',
                                      );
                                      if (req != null) return req;
                                      if (v!.trim().length > 120) {
                                        return 'Max 120 characters';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  AppTextField(
                                    label: 'Category',
                                    controller: _categoryController,
                                    hint: 'e.g. Groceries',
                                    textCapitalization:
                                        TextCapitalization.words,
                                    textInputAction: TextInputAction.next,
                                    onChanged: (_) => setState(() {}),
                                    validator: (v) =>
                                        (v ?? '').trim().length > 60
                                        ? 'Max 60 characters'
                                        : null,
                                  ),
                                  const SizedBox(height: 8),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        for (final cat
                                            in suggestedCategories) ...[
                                          _SelectChip(
                                            label: cat,
                                            selected:
                                                _categoryController.text
                                                    .trim()
                                                    .toLowerCase() ==
                                                cat.toLowerCase(),
                                            onTap: () => setState(
                                              () => _categoryController.text =
                                                  cat,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              const _SectionHeader('TYPE & UNIT'),
                              const SizedBox(height: 8),
                              _SectionCard(
                                children: [
                                  _SegmentedToggle<ProductType>(
                                    values: ProductType.values,
                                    selected: _productType,
                                    labelOf: (t) => t.label,
                                    onSelected: _setProductType,
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final u in ProductUnit.unitsFor(
                                        _productType,
                                      ))
                                        _SelectChip(
                                          label: '${u.label} (${u.symbol})',
                                          selected: _unit == u,
                                          onTap: () =>
                                              setState(() => _unit = u),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _productType == ProductType.loose
                                        ? 'Supports partial quantities like 0.25 ${_unit.symbol} or 0.5 ${_unit.symbol} during billing.'
                                        : 'Sold by whole ${_unit.label.toLowerCase()} counts.',
                                    style: context.textTheme.bodySmall
                                        ?.copyWith(
                                          color: c.textTertiary,
                                          fontSize: 11.5,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              const _SectionHeader('PRICING & DISCOUNT'),
                              const SizedBox(height: 8),
                              _SectionCard(
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: AppTextField(
                                          label: 'Selling price *',
                                          controller: _sellingController,
                                          hint: '0',
                                          prefixText: '₹ ',
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          onChanged: (_) => setState(() {}),
                                          validator: (v) =>
                                              _validateNonNegative(
                                                v,
                                                required: true,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: AppTextField(
                                          label: 'Purchase price',
                                          controller: _purchaseController,
                                          hint: '0',
                                          prefixText: '₹ ',
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          onChanged: (_) => setState(() {}),
                                          validator: _validateNonNegative,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  AppTextField(
                                    label: 'MRP (optional)',
                                    controller: _mrpController,
                                    hint: '0',
                                    prefixText: '₹ ',
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    onChanged: (_) => setState(() {}),
                                    validator: _validateNonNegative,
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'Discount',
                                    style: context.textTheme.labelMedium
                                        ?.copyWith(
                                          color: c.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12.5,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  _SegmentedToggle<DiscountType>(
                                    values: DiscountType.values,
                                    selected: _discountType,
                                    labelOf: (d) => d == DiscountType.none
                                        ? 'No discount'
                                        : d == DiscountType.percent
                                        ? 'Percent (%)'
                                        : 'Flat (₹)',
                                    onSelected: (d) => setState(() {
                                      _discountType = d;
                                      if (d == DiscountType.none) {
                                        _discountController.clear();
                                      }
                                    }),
                                  ),
                                  if (_discountType != DiscountType.none) ...[
                                    const SizedBox(height: 10),
                                    AppTextField(
                                      label:
                                          _discountType == DiscountType.percent
                                          ? 'Discount %'
                                          : 'Discount amount',
                                      controller: _discountController,
                                      hint: '0',
                                      prefixText:
                                          _discountType == DiscountType.flat
                                          ? '₹ '
                                          : null,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      onChanged: (_) => setState(() {}),
                                      validator: _validateDiscount,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 18),
                              const _SectionHeader('STOCK & STATUS'),
                              const SizedBox(height: 8),
                              _SectionCard(
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: AppTextField(
                                          label: _isEditing
                                              ? 'Current stock (${_unit.symbol})'
                                              : 'Opening stock (${_unit.symbol})',
                                          controller: _stockController,
                                          hint: '0',
                                          keyboardType:
                                              TextInputType.numberWithOptions(
                                                decimal: _unit.allowsFraction,
                                              ),
                                          onChanged: (_) => setState(() {}),
                                          validator: _validateStock,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: AppTextField(
                                          label: 'Low alert (${_unit.symbol})',
                                          controller: _lowStockController,
                                          hint: 'e.g. 5',
                                          keyboardType:
                                              TextInputType.numberWithOptions(
                                                decimal: _unit.allowsFraction,
                                              ),
                                          validator: _validateStock,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Divider(height: 1, color: c.border),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Active in catalogue',
                                              style: context
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color: c.textPrimary,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13.5,
                                                  ),
                                            ),
                                            Text(
                                              'Inactive items are hidden from quick billing.',
                                              style: context.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: c.textTertiary,
                                                    fontSize: 11.5,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch.adaptive(
                                        value: _isActive,
                                        onChanged: (v) =>
                                            setState(() => _isActive = v),
                                        activeTrackColor: c.primary,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (_isEditing) ...[
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  onPressed: state.isSaving
                                      ? null
                                      : _confirmDelete,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Delete product'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: c.error,
                                    side: BorderSide(
                                      color: c.error.withValues(alpha: 0.45),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      decoration: BoxDecoration(
                        color: c.bg,
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: AuthPrimaryButton(
                        label: _isEditing ? 'Save changes' : 'Add to stock',
                        onPressed: _save,
                        isLoading: state.isSaving,
                        trailingIcon: Icons.check_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 34,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong, width: 1),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isEditing ? 'Edit product' : 'Add product',
              style: context.textTheme.titleLarge?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: -0.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LivePriceCard extends StatelessWidget {
  const _LivePriceCard({required this.draft});

  final Product draft;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final hasCost = draft.purchasePrice > 0;
    final margin = draft.marginPerUnit;

    return Container(
      decoration: BoxDecoration(
        color: c.stage,
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: DotGridPainter(
                  dotColor: c.textPrimary.withValues(
                    alpha: isDark ? 0.09 : 0.07,
                  ),
                  spacing: 12,
                  radius: 0.85,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.name.isEmpty ? 'Untitled product' : draft.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleSmall?.copyWith(
                          color: draft.name.isEmpty
                              ? c.textTertiary
                              : c.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${draft.productType.label} · ${draft.unit.symbol}${draft.category.isNotEmpty ? ' · ${draft.category}' : ''}',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${Product.formatRupees(draft.effectivePrice)}/${draft.unit.symbol}',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (hasCost && draft.sellingPrice > 0)
                      Text(
                        'Margin ${Product.formatRupees(margin)}',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: margin >= 0 ? c.cash : c.error,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      )
                    else if (draft.hasDiscount)
                      Text(
                        'Save ${Product.formatRupees(draft.discountAmount)}',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.cash,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text,
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colors.textTertiary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _SegmentedToggle<T> extends StatelessWidget {
  const _SegmentedToggle({
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.stage,
        border: Border.all(color: c.border, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(v),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: v == selected ? c.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labelOf(v),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: v == selected ? c.onPrimary : c.textSecondary,
                      fontWeight: v == selected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: selected ? c.primary : c.stage,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? c.primary : c.borderStrong,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected ? c.onPrimary : c.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }
}
