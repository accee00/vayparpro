import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/billing/domain/entities/cart_item.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Cart row with packaged/loose quantity stepper, direct decimal qty editing,
/// item-level discount action, and low/exceeded stock feedback.
class CartItemRow extends StatelessWidget {
  const CartItemRow({
    super.key,
    required this.item,
    required this.onDecrement,
    required this.onIncrement,
    required this.onEditQuantity,
    required this.onEditDiscount,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onEditQuantity;
  final VoidCallback onEditDiscount;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasDiscount = item.totalDiscountAmount > 0.001;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(
          color: item.exceedsStock
              ? c.ochre.withValues(alpha: 0.55)
              : c.borderStrong,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Product.formatRupees(item.product.sellingPrice)}/${item.product.unit.symbol}'
                      ' · Stock ${item.product.formattedStock}',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: item.exceedsStock ? c.ochre : c.textTertiary,
                        fontWeight: item.exceedsStock
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 11.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Product.formatRupees(item.lineTotal),
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (hasDiscount)
                    Text(
                      Product.formatRupees(item.grossAmount),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textTertiary,
                        decoration: TextDecoration.lineThrough,
                        fontSize: 11,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Quantity stepper with tappable center readout for loose items.
              Container(
                decoration: BoxDecoration(
                  color: c.stage,
                  border: Border.all(color: c.borderStrong),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepBtn(icon: Icons.remove_rounded, onTap: onDecrement),
                    InkWell(
                      onTap: onEditQuantity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          item.formattedQuantity,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    _StepBtn(icon: Icons.add_rounded, onTap: onIncrement),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: onEditDiscount,
                icon: Icon(
                  Icons.local_offer_outlined,
                  size: 12.5,
                  color: item.extraDiscountAmount > 0 ? c.cash : c.textSecondary,
                ),
                label: Text(
                  item.extraDiscountAmount > 0
                      ? '-${Product.formatRupees(item.extraDiscountAmount)}'
                      : 'Disc',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: item.extraDiscountAmount > 0
                        ? c.cash
                        : c.textSecondary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(
                    color: item.extraDiscountAmount > 0
                        ? c.cash.withValues(alpha: 0.45)
                        : c.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onRemove,
                tooltip: 'Remove item',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 15, color: context.colors.textPrimary),
      ),
    );
  }
}
