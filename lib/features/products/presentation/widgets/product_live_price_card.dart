import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Live summary card at the top of the product form showing effective price
/// and per-unit margin as the user edits.
class ProductLivePriceCard extends StatelessWidget {
  const ProductLivePriceCard({super.key, required this.draft});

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
