import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

/// Opens a modal bottom sheet to restock, adjust, or log damaged/expired/missing
/// inventory for [product].
Future<void> showAdjustStockSheet(
  BuildContext context, {
  required Product product,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (ctx) => _AdjustStockSheetBody(product: product),
  );
}

class _AdjustStockSheetBody extends StatefulWidget {
  const _AdjustStockSheetBody({required this.product});

  final Product product;

  @override
  State<_AdjustStockSheetBody> createState() => _AdjustStockSheetBodyState();
}

class _AdjustStockSheetBodyState extends State<_AdjustStockSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _noteController = TextEditingController();

  StockMovementType _type = StockMovementType.restock;
  bool _manualIsAddition = true;
  bool _submitted = false;

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  bool get _isAdding => switch (_type) {
    StockMovementType.restock ||
    StockMovementType.opening ||
    StockMovementType.returnSale => true,
    StockMovementType.adjustment => _manualIsAddition,
    StockMovementType.sale ||
    StockMovementType.damaged ||
    StockMovementType.expired ||
    StockMovementType.missing => false,
  };

  double get _enteredQty => double.tryParse(_qtyController.text.trim()) ?? 0;

  double get _signedDelta => _isAdding ? _enteredQty : -_enteredQty;

  double get _previewStock =>
      (widget.product.stockQuantity + _signedDelta).clamp(0, 10000000).toDouble();

  List<double> get _quickPresets => widget.product.unit.allowsFraction
      ? const [0.5, 1, 2, 5]
      : const [5, 10, 25, 50];

  void _applyPreset(double qty) {
    final current = _enteredQty;
    final next = current + qty;
    _qtyController.text = Product.formatQuantity(next);
    setState(() {});
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final delta = _signedDelta;
    if (delta == 0) {
      showAppSnackBar(
        context,
        'Enter a quantity greater than 0',
        type: SnackBarType.failure,
      );
      return;
    }

    _submitted = true;
    context.read<InventoryBloc>().add(
      AdjustStockRequested(
        product: widget.product,
        type: _type,
        quantityDelta: delta,
        note: _noteController.text.trim(),
      ),
    );
  }

  void _openProductHistory() {
    final product = widget.product;
    Navigator.of(context).pop();
    context.push(AppRoutes.stockHistory, extra: product);
  }

  Color _typeAccent(BuildContext context, StockMovementType t) {
    final c = context.colors;
    return switch (t) {
      StockMovementType.restock => c.cash,
      StockMovementType.adjustment => c.primary,
      StockMovementType.damaged ||
      StockMovementType.expired ||
      StockMovementType.missing => c.error,
      _ => c.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final unit = widget.product.unit;
    final previewIsLow =
        _previewStock > 0 &&
        widget.product.lowStockThreshold > 0 &&
        _previewStock <= widget.product.lowStockThreshold;
    final previewIsOut = _previewStock <= 0;

    return BlocConsumer<InventoryBloc, InventoryState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == InventoryStatus.adjusted &&
            state.lastUpdatedProduct != null) {
          _submitted = false;
          context.read<ProductBloc>().add(
            ProductStockUpdated(state.lastUpdatedProduct!),
          );
          if (state.successMessage != null) {
            showAppSnackBar(context, state.successMessage!);
          }
          Navigator.of(context).pop();
        } else if (state.status == InventoryStatus.failure &&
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
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: c.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.titleMedium?.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16.5,
                                ),
                              ),
                              Text(
                                'Current stock: ${widget.product.formattedStock}',
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _openProductHistory,
                          icon: const Icon(Icons.history_rounded, size: 15),
                          label: const Text('Log'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.textPrimary,
                            side: BorderSide(color: c.borderStrong),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final t in StockMovementType.manualTypes)
                          _ReasonChip(
                            label: t.label,
                            selected: _type == t,
                            accent: _typeAccent(context, t),
                            onTap: () => setState(() => _type = t),
                          ),
                      ],
                    ),
                    if (_type == StockMovementType.adjustment) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: c.stage,
                          border: Border.all(color: c.border),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _DirSegment(
                                label: 'Add (+)',
                                selected: _manualIsAddition,
                                onTap: () =>
                                    setState(() => _manualIsAddition = true),
                              ),
                            ),
                            Expanded(
                              child: _DirSegment(
                                label: 'Reduce (−)',
                                selected: !_manualIsAddition,
                                onTap: () =>
                                    setState(() => _manualIsAddition = false),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    AppTextField(
                      label:
                          'Quantity to ${_isAdding ? 'add' : 'remove'} (${unit.symbol}) *',
                      controller: _qtyController,
                      hint: unit.allowsFraction ? 'e.g. 2.5' : 'e.g. 10',
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: unit.allowsFraction,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final raw = (v ?? '').trim();
                        if (raw.isEmpty) return 'Enter quantity';
                        final num = double.tryParse(raw);
                        if (num == null || num <= 0) return 'Must be > 0';
                        if (num > 10000000) return 'Too large';
                        if (!unit.allowsFraction &&
                            num != num.roundToDouble()) {
                          return 'Use whole number for ${unit.symbol}';
                        }
                        if (!_isAdding && num > widget.product.stockQuantity) {
                          return 'Exceeds current stock';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final preset in _quickPresets)
                          ActionChip(
                            label: Text(
                              '+${Product.formatQuantity(preset)} ${unit.symbol}',
                              style: context.textTheme.labelSmall?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.5,
                              ),
                            ),
                            backgroundColor: c.stage,
                            side: BorderSide(color: c.borderStrong),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _applyPreset(preset),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Note (optional)',
                      controller: _noteController,
                      hint: _type == StockMovementType.restock
                          ? 'e.g. Supplier invoice #14'
                          : 'e.g. Torn packet / shelf count',
                      textCapitalization: TextCapitalization.sentences,
                      validator: (v) => (v ?? '').trim().length > 200
                          ? 'Max 200 characters'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: c.stage,
                        border: Border.all(
                          color: previewIsOut
                              ? c.error.withValues(alpha: 0.45)
                              : previewIsLow
                              ? c.ochre.withValues(alpha: 0.45)
                              : c.border,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'New stock',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${Product.formatQuantity(widget.product.stockQuantity)} → ${Product.formatQuantity(_previewStock)} ${unit.symbol}',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: previewIsOut
                                  ? c.error
                                  : previewIsLow
                                  ? c.ochre
                                  : (_isAdding ? c.cash : c.textPrimary),
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AuthPrimaryButton(
                      label: _isAdding ? 'Add stock' : 'Record stock change',
                      onPressed: _submit,
                      isLoading: state.isAdjusting,
                      trailingIcon: Icons.check_rounded,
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
}

class _ReasonChip extends StatelessWidget {
  const _ReasonChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: selected ? accent : c.stage,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? accent : c.borderStrong,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected
                  ? (accent == c.primary
                        ? c.onPrimary
                        : AppColors.onAccent(accent))
                  : c.textPrimary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _DirSegment extends StatelessWidget {
  const _DirSegment({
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

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: selected ? c.onPrimary : c.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
