import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Compact 3-column architectural KPI strip summarizing the product catalogue.
class StockSummaryStrip extends StatelessWidget {
  const StockSummaryStrip({
    super.key,
    required this.activeCount,
    required this.lowStockCount,
    required this.inventoryValue,
  });

  final int activeCount;
  final int lowStockCount;
  final double inventoryValue;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatCell(
                label: 'ACTIVE SKUS',
                value: '$activeCount',
                valueColor: c.textPrimary,
              ),
            ),
            VerticalDivider(width: 1, color: c.border),
            Expanded(
              child: _StatCell(
                label: 'LOW / OUT',
                value: '$lowStockCount',
                valueColor: lowStockCount > 0 ? c.ochre : c.textPrimary,
              ),
            ),
            VerticalDivider(width: 1, color: c.border),
            Expanded(
              child: _StatCell(
                label: 'EST. VALUE',
                value: _compactRupees(inventoryValue),
                valueColor: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _compactRupees(double value) {
    if (value >= 100000) {
      return '₹${(value / 100000).toStringAsFixed(1)}L';
    }
    if (value >= 10000) {
      return '₹${(value / 1000).toStringAsFixed(1)}k';
    }
    return Product.formatRupees(value);
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: c.textTertiary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.65,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w800,
              fontSize: 16,
              letterSpacing: -0.3,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
