import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import 'brand_mark.dart';
import 'dot_grid_painter.dart';

/// Shared auth frame: cohesive sharp card keeping header, inputs, and CTA
/// tightly grouped together with zero dead gap between form and action.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.content,
    required this.actions,
    this.footer,
  });

  final List<Widget> content;
  final List<Widget> actions;
  final Widget? footer;

  static const double _maxWidth = 440;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        children: [
          // Subtle top studio dot-grid header band for brand continuity.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: IgnorePointer(
              child: ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.primary, c.primary.withValues(alpha: 0)],
                ).createShader(bounds),
                blendMode: BlendMode.dstIn,
                child: CustomPaint(
                  painter: DotGridPainter(
                    dotColor: c.textPrimary.withValues(
                      alpha: isDark ? 0.08 : 0.07,
                    ),
                    spacing: 18,
                    radius: 0.9,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(height: 30, child: BrandMark()),
                            ),
                            const Spacer(flex: 2),
                            // Single crisp cohesive surface card: header + form + CTAs.
                            Container(
                              decoration: BoxDecoration(
                                color: c.surface,
                                border: Border.all(
                                  color: c.borderStrong,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                                boxShadow: isDark
                                    ? [
                                        BoxShadow(
                                          color: AppColors.shadow.withValues(
                                            alpha: 0.45,
                                          ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 14),
                                        ),
                                      ]
                                    : [
                                        BoxShadow(
                                          color: AppColors.shadow.withValues(
                                            alpha: 0.05,
                                          ),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                        BoxShadow(
                                          color: AppColors.shadow.withValues(
                                            alpha: 0.025,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Crisp 2.5px brand hairline across the card top.
                                  Container(height: 2.5, color: c.primary),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      22,
                                      20,
                                      20,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        ...content,
                                        const SizedBox(height: 20),
                                        ...actions,
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(flex: 3),
                            if (footer != null) ...[
                              const SizedBox(height: 16),
                              footer!,
                            ],
                          ],
                        ),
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
