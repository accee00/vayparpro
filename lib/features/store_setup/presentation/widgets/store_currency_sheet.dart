import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import '../../domain/models/store_profile.dart';

/// Shows a crisp Mono-Vivid modal sheet for selecting the store currency.
Future<StoreCurrency?> showStoreCurrencySheet(
  BuildContext context, {
  required StoreCurrency selected,
}) {
  final c = context.colors;

  return showModalBottomSheet<StoreCurrency>(
    context: context,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select currency',
                style: sheetContext.textTheme.titleMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: c.border, width: 1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (int i = 0; i < StoreCurrency.supported.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: c.border),
                      _CurrencyOptionTile(
                        currency: StoreCurrency.supported[i],
                        isSelected:
                            StoreCurrency.supported[i].code == selected.code,
                        onTap: () => Navigator.of(
                          sheetContext,
                        ).pop(StoreCurrency.supported[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CurrencyOptionTile extends StatelessWidget {
  const _CurrencyOptionTile({
    required this.currency,
    required this.isSelected,
    required this.onTap,
  });

  final StoreCurrency currency;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: isSelected ? c.surfaceMuted : c.surface,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected ? c.primary : c.surfaceMuted,
                border: Border.all(
                  color: isSelected ? c.primary : c.border,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              alignment: Alignment.center,
              child: Text(
                currency.symbol,
                style: context.textTheme.labelSmall?.copyWith(
                  color: isSelected ? c.onPrimary : c.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    currency.code,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    currency.name,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_rounded, size: 18, color: c.primary),
          ],
        ),
      ),
    );
  }
}
