import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

enum ScanSheetAction {
  scanAgain,
  addToBill,
  editProduct,
  adjustStock,
  createProduct,
}

/// Shows the matched product details or offers quick product creation when a
/// scanned barcode isn't in the local catalogue yet.
Future<ScanSheetAction?> showScanResultSheet(
  BuildContext context, {
  required String barcode,
  Product? matchedProduct,
}) {
  return showModalBottomSheet<ScanSheetAction>(
    context: context,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (ctx) =>
        _ScanResultSheetBody(barcode: barcode, matchedProduct: matchedProduct),
  );
}

class _ScanResultSheetBody extends StatelessWidget {
  const _ScanResultSheetBody({required this.barcode, this.matchedProduct});

  final String barcode;
  final Product? matchedProduct;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final found = matchedProduct != null;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (found ? c.cash : c.ochre).withValues(alpha: 0.14),
                    border: Border.all(
                      color: (found ? c.cash : c.ochre).withValues(alpha: 0.35),
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    found
                        ? Icons.check_circle_outline_rounded
                        : Icons.qr_code_2_rounded,
                    color: found ? c.cash : c.ochre,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        found ? matchedProduct!.name : 'Barcode not found',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        barcode,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (found)
                  Text(
                    '${Product.formatRupees(matchedProduct!.effectivePrice)}/${matchedProduct!.unit.symbol}',
                    style: context.textTheme.titleMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (found)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.stage,
                  border: Border.all(color: c.border),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      matchedProduct!.category.isNotEmpty
                          ? '${matchedProduct!.productType.label} · ${matchedProduct!.category}'
                          : matchedProduct!.productType.label,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Stock: ${matchedProduct!.formattedStock}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: matchedProduct!.isOutOfStock
                            ? c.error
                            : matchedProduct!.isLowStock
                            ? c.ochre
                            : c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'No product in your catalogue uses this barcode yet. Add it now and it will be pre-filled for you.',
                style: context.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            const SizedBox(height: 16),
            AuthPrimaryButton(
              label: found ? 'Add to bill' : 'Create product',
              trailingIcon: found
                  ? Icons.add_shopping_cart_rounded
                  : Icons.add_rounded,
              onPressed: () => Navigator.of(context).pop(
                found
                    ? ScanSheetAction.addToBill
                    : ScanSheetAction.createProduct,
              ),
            ),
            if (found) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(
                        context,
                      ).pop(ScanSheetAction.adjustStock),
                      icon: const Icon(Icons.swap_vert_rounded, size: 16),
                      label: const Text(
                        'Stock',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.textPrimary,
                        side: BorderSide(color: c.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(
                        context,
                      ).pop(ScanSheetAction.editProduct),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text(
                        'Edit',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.textPrimary,
                        side: BorderSide(color: c.borderStrong),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () =>
                  Navigator.of(context).pop(ScanSheetAction.scanAgain),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                side: BorderSide(color: c.borderStrong),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Text(
                'Scan another barcode',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
