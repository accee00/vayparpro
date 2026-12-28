import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_primitives.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class CheckoutCashPanel extends StatelessWidget {
  const CheckoutCashPanel({
    super.key,
    required this.controller,
    required this.total,
    required this.changeDue,
    required this.onChanged,
    required this.onPresetSelected,
  });

  final TextEditingController controller;
  final double total;
  final double changeDue;
  final VoidCallback onChanged;
  final ValueChanged<double> onPresetSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final presets = <double>[total, 100, 200, 500, 2000];

    return CheckoutPanelCard(
      children: [
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(
            labelText: 'Cash received (optional)',
            prefixText: '₹ ',
            hintText: 'Calculate change to return',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final amt in presets)
              ActionChip(
                label: Text(
                  amt == total ? 'Exact' : Product.formatRupees(amt),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
                backgroundColor: c.stage,
                side: BorderSide(color: c.borderStrong),
                onPressed: () => onPresetSelected(amt),
              ),
          ],
        ),
        if (changeDue > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.cash.withValues(alpha: 0.12),
              border: Border.all(color: c.cash.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Change to return',
                  style: TextStyle(
                    color: c.cash,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  Product.formatRupees(changeDue),
                  style: TextStyle(
                    color: c.cash,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
