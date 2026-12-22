import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

/// The "V" logo tile with the VayparPro wordmark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final wordStyle = context.textTheme.titleMedium?.copyWith(
      letterSpacing: -0.4,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: context.colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          alignment: Alignment.center,
          child: Text(
            'V',
            style: context.textTheme.titleSmall?.copyWith(
              color: context.colors.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: 'Vaypar',
                style: wordStyle?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.colors.textPrimary,
                ),
              ),
              TextSpan(
                text: 'Pro',
                style: wordStyle?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
