import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';

/// Placeholder full-screen barcode scanner & quick-bill entry screen.
class ScanPlaceholderScreen extends StatelessWidget {
  const ScanPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: c.stage,
      appBar: AppBar(
        backgroundColor: c.stage,
        leading: IconButton(
          onPressed: () => context.pop(),
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          'Scan & bill',
          style: context.textTheme.titleMedium?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: DotGridPainter(
                dotColor: c.textPrimary.withValues(
                  alpha: isDark ? 0.08 : 0.07,
                ),
                spacing: 16,
                radius: 0.9,
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 220,
                      height: 150,
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border.all(color: c.borderStrong, width: 1.5),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            height: 2,
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            color: c.cash,
                          ),
                          AppSvgIcon(
                            AppIcons.scan,
                            size: 46,
                            color: c.textTertiary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Barcode scanner coming next',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Scan EAN/UPC barcodes or search loose & packed items to add to bill.',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
