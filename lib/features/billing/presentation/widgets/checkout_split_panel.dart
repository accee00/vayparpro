import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_primitives.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class CheckoutSplitPanel extends StatelessWidget {
  const CheckoutSplitPanel({
    super.key,
    required this.cashController,
    required this.upiController,
    required this.udhaarAmount,
    required this.onCashChanged,
    required this.onUpiChanged,
  });

  final TextEditingController cashController;
  final TextEditingController upiController;
  final double udhaarAmount;
  final VoidCallback onCashChanged;
  final VoidCallback onUpiChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return CheckoutPanelCard(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: cashController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => onCashChanged(),
                decoration: const InputDecoration(
                  labelText: 'Cash amount',
                  prefixText: '₹ ',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: upiController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => onUpiChanged(),
                decoration: const InputDecoration(
                  labelText: 'UPI amount',
                  prefixText: '₹ ',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Remaining (Udhaar)',
              style: context.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              Product.formatRupees(udhaarAmount),
              style: context.textTheme.bodyMedium?.copyWith(
                color: udhaarAmount > 0 ? c.udhaar : c.cash,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
