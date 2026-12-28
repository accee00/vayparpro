import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Material-backed card container used across checkout payment panels so
/// ink splashes and Material list tiles render above the card surface.
class CheckoutPanelCard extends StatelessWidget {
  const CheckoutPanelCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.colors.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class CheckoutTotalHeroCard extends StatelessWidget {
  const CheckoutTotalHeroCard({
    super.key,
    required this.total,
    required this.itemCount,
    required this.discountTotal,
  });

  final double total;
  final int itemCount;
  final double discountTotal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: c.stage,
        border: Border.all(color: c.borderStrong),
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
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PAYABLE AMOUNT',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textTertiary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$itemCount ${itemCount == 1 ? 'item' : 'items'}'
                      '${discountTotal > 0.001 ? ' · Saved ${Product.formatRupees(discountTotal)}' : ''}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: discountTotal > 0.001 ? c.cash : c.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  Product.formatRupees(total),
                  style: context.textTheme.headlineMedium?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutModeButton extends StatelessWidget {
  const CheckoutModeButton({
    super.key,
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final PaymentMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = switch (mode) {
      PaymentMode.cash => c.cash,
      PaymentMode.upi => c.upi,
      PaymentMode.split => c.primary,
      PaymentMode.udhaar => c.udhaar,
    };

    return Material(
      color: selected ? accent : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? accent : c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Text(
            mode.label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected
                  ? (accent == c.primary
                        ? c.onPrimary
                        : AppColors.onAccent(accent))
                  : c.textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
