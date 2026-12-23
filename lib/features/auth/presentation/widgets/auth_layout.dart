import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import 'brand_mark.dart';
import 'dot_grid_painter.dart';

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
      backgroundColor: c.stage,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-canvas dot-grid subtly fading down toward the bottom edge.
          IgnorePointer(
            child: ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  c.primary,
                  c.primary.withValues(alpha: 0.45),
                  c.primary.withValues(alpha: 0),
                ],
                stops: const [0, 0.55, 1],
              ).createShader(bounds),
              blendMode: BlendMode.dstIn,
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
          ),
          // Soft translucent corner accent washes (matching onboarding stage).
          Positioned(
            top: -80,
            right: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      c.upi.withValues(alpha: isDark ? 0.16 : 0.13),
                      c.upi.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      c.cash.withValues(alpha: isDark ? 0.14 : 0.11),
                      c.cash.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: Stack(
                  children: [
                    // Subtle corner registration ticks mirroring onboarding.
                    const IgnorePointer(child: _AuthCornerTicks()),
                    CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: SizedBox(
                                    height: 30,
                                    child: BrandMark(),
                                  ),
                                ),
                                const Spacer(flex: 2),
                                // Frosted translucent Mono-Vivid card.
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.lg,
                                  ),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 16,
                                      sigmaY: 16,
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: c.surface.withValues(
                                          alpha: isDark ? 0.72 : 0.78,
                                        ),
                                        border: Border.all(
                                          color: c.borderStrong.withValues(
                                            alpha: isDark ? 0.75 : 0.85,
                                          ),
                                          width: 1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.lg,
                                        ),
                                        boxShadow: isDark
                                            ? [
                                                BoxShadow(
                                                  color: AppColors.shadow
                                                      .withValues(alpha: 0.4),
                                                  blurRadius: 28,
                                                  offset: const Offset(0, 14),
                                                ),
                                              ]
                                            : [
                                                BoxShadow(
                                                  color: AppColors.shadow
                                                      .withValues(alpha: 0.05),
                                                  blurRadius: 24,
                                                  offset: const Offset(0, 10),
                                                ),
                                                BoxShadow(
                                                  color: AppColors.shadow
                                                      .withValues(alpha: 0.025),
                                                  blurRadius: 4,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Container(
                                            height: 2.5,
                                            color: c.primary,
                                          ),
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

class _AuthCornerTicks extends StatelessWidget {
  const _AuthCornerTicks();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.borderStrong.withValues(alpha: 0.5);
    const len = 10.0;
    const thick = 1.2;

    Widget tick({
      double? top,
      double? bottom,
      double? left,
      double? right,
      required bool isTop,
      required bool isLeft,
    }) {
      return Positioned(
        top: top,
        bottom: bottom,
        left: left,
        right: right,
        child: SizedBox.square(
          dimension: len,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: isTop
                    ? BorderSide(color: color, width: thick)
                    : BorderSide.none,
                bottom: !isTop
                    ? BorderSide(color: color, width: thick)
                    : BorderSide.none,
                left: isLeft
                    ? BorderSide(color: color, width: thick)
                    : BorderSide.none,
                right: !isLeft
                    ? BorderSide(color: color, width: thick)
                    : BorderSide.none,
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        tick(top: 10, left: 10, isTop: true, isLeft: true),
        tick(top: 10, right: 10, isTop: true, isLeft: false),
        tick(bottom: 10, left: 10, isTop: false, isLeft: true),
        tick(bottom: 10, right: 10, isTop: false, isLeft: false),
      ],
    );
  }
}
