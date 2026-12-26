import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';

import 'product_form_primitives.dart';

/// Barcode input row with Add and camera Scan buttons, plus removable chips.
class ProductBarcodeSection extends StatelessWidget {
  const ProductBarcodeSection({
    super.key,
    required this.controller,
    required this.barcodes,
    required this.onAdd,
    required this.onScan,
    required this.onRemove,
  });

  final TextEditingController controller;
  final List<String> barcodes;
  final VoidCallback onAdd;
  final VoidCallback onScan;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ProductSectionCard(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppTextField(
                label: 'Scan or enter barcode',
                controller: controller,
                hint: 'EAN-13, UPC, Code 128…',
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onAdd(),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                onPressed: onAdd,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  backgroundColor: c.stage,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: BorderSide(color: c.borderStrong, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: const Text(
                  'Add',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: 'Open camera scanner',
              child: Material(
                color: c.cash.withValues(alpha: context.isDarkMode ? 0.16 : 0.11),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  onTap: onScan,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: c.cash.withValues(
                          alpha: context.isDarkMode ? 0.50 : 0.42,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppSvgIcon(AppIcons.scan, size: 19, color: c.cash),
                        const SizedBox(width: 6),
                        Text(
                          'Scan',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: c.cash,
                            fontWeight: FontWeight.w700,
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
        if (barcodes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final code in barcodes)
                Container(
                  padding: const EdgeInsets.fromLTRB(9, 5, 4, 5),
                  decoration: BoxDecoration(
                    color: c.stage,
                    border: Border.all(color: c.borderStrong, width: 1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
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
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 2),
                      InkWell(
                        onTap: () => onRemove(code),
                        borderRadius: BorderRadius.circular(3),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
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
    );
  }
}
