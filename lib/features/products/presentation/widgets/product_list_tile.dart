import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Crisp Mono-Vivid card representing a single packaged or loose product.
class ProductListTile extends StatelessWidget {
  const ProductListTile({
    super.key,
    required this.product,
    required this.onTap,
    required this.onToggleActive,
    this.onAdjustStock,
  });

  final Product product;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback? onAdjustStock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isLoose = product.productType == ProductType.loose;
    final typeAccent = isLoose ? c.upi : c.cash;

    final Color stockColor;
    final String stockLabel;
    if (!product.isActive) {
      stockColor = c.textTertiary;
      stockLabel = 'Inactive';
    } else if (product.isOutOfStock) {
      stockColor = c.error;
      stockLabel = 'Out · ${product.formattedStock}';
    } else if (product.isLowStock) {
      stockColor = c.ochre;
      stockLabel = 'Low · ${product.formattedStock}';
    } else {
      stockColor = c.textSecondary;
      stockLabel = product.formattedStock;
    }

    return Opacity(
      opacity: product.isActive ? 1 : 0.68,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(
                color: product.isOutOfStock
                    ? c.error.withValues(alpha: 0.45)
                    : product.isLowStock
                    ? c.ochre.withValues(alpha: 0.45)
                    : c.borderStrong,
                width: 1,
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (product.isActive ? typeAccent : c.textTertiary)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(
                      color: (product.isActive ? typeAccent : c.textTertiary)
                          .withValues(alpha: 0.28),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isLoose
                        ? Icons.scale_outlined
                        : Icons.inventory_2_outlined,
                    size: 18,
                    color: product.isActive ? typeAccent : c.textTertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                letterSpacing: -0.15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            Product.formatRupees(product.effectivePrice),
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            '/${product.unit.symbol}',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontWeight: FontWeight.w600,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (product.category.trim().isNotEmpty)
                                  Text(
                                    product.category.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.labelSmall
                                        ?.copyWith(
                                          color: c.textSecondary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 11.5,
                                        ),
                                  ),
                                _MetaBadge(
                                  label: stockLabel,
                                  color: stockColor,
                                  icon: onAdjustStock != null
                                      ? Icons.swap_vert_rounded
                                      : null,
                                  highlighted:
                                      product.isLowStock ||
                                      product.isOutOfStock,
                                  onTap: onAdjustStock,
                                ),
                                if (product.barcodes.isNotEmpty)
                                  _MetaBadge(
                                    icon: Icons.qr_code_rounded,
                                    label: product.barcodes.length == 1
                                        ? '1 code'
                                        : '${product.barcodes.length} codes',
                                    color: c.textTertiary,
                                  ),
                                if (product.hasDiscount)
                                  Text(
                                    Product.formatRupees(product.sellingPrice),
                                    style: context.textTheme.labelSmall
                                        ?.copyWith(
                                          color: c.textTertiary,
                                          decoration:
                                              TextDecoration.lineThrough,
                                          fontSize: 11,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            height: 28,
                            child: Transform.scale(
                              scale: 0.78,
                              alignment: Alignment.centerRight,
                              child: Switch.adaptive(
                                value: product.isActive,
                                onChanged: onToggleActive,
                                activeTrackColor: c.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.label,
    required this.color,
    this.icon,
    this.highlighted = false,
    this.onTap,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.12) : c.stage,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: highlighted ? color.withValues(alpha: 0.35) : c.border,
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10.5, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
              fontSize: 10.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: badge,
    );
  }
}
