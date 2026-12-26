import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

/// Uppercase section label used above cards in product forms.
class ProductSectionHeader extends StatelessWidget {
  const ProductSectionHeader(this.text, {super.key});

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

/// Bordered Mono-Vivid card grouping related product form fields.
class ProductSectionCard extends StatelessWidget {
  const ProductSectionCard({super.key, required this.children});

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

/// Compact segmented toggle for enum options like product or discount type.
class ProductSegmentedToggle<T> extends StatelessWidget {
  const ProductSegmentedToggle({
    super.key,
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

/// Selectable chip used for categories and product units.
class ProductSelectChip extends StatelessWidget {
  const ProductSelectChip({
    super.key,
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

/// Clean full-width read-only stock row with an Adjust button so all stock
/// edits flow through `stockMovements`.
class ReadOnlyStockField extends StatelessWidget {
  const ReadOnlyStockField({
    super.key,
    required this.product,
    required this.unitSymbol,
    required this.onAdjust,
  });

  final Product product;
  final String unitSymbol;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current stock',
                style: context.textTheme.bodyMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 2),
              BlocSelector<ProductBloc, ProductState, double>(
                selector: (state) {
                  for (final p in state.products) {
                    if (p.id == product.id) return p.stockQuantity;
                  }
                  return product.stockQuantity;
                },
                builder: (context, stock) {
                  final isLow =
                      product.lowStockThreshold > 0 &&
                      stock <= product.lowStockThreshold;
                  return Row(
                    children: [
                      Text(
                        '${Product.formatQuantity(stock)} $unitSymbol',
                        style: context.textTheme.titleSmall?.copyWith(
                          color: isLow ? c.error : c.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isLow ? '· Low stock' : '· Tracked in history',
                        style: context.textTheme.bodySmall?.copyWith(
                          color: isLow ? c.error : c.textTertiary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: onAdjust,
          icon: const Icon(Icons.tune_rounded, size: 15),
          label: const Text('Adjust'),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.textPrimary,
            backgroundColor: c.stage,
            side: BorderSide(color: c.borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            textStyle: context.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ],
    );
  }
}
