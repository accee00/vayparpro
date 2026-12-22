import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';

/// Full-canvas Mono-Vivid backdrop matching Onboarding and Auth screens:
/// dot-matrix fade, animated accent radial washes, and subtle corner ticks.
class StoreSetupStage extends StatelessWidget {
  const StoreSetupStage({
    super.key,
    required this.accentColor,
    required this.child,
  });

  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return ColoredBox(
      color: c.stage,
      child: Stack(
        fit: StackFit.expand,
        children: [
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
                stops: const [0, 0.6, 1],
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
          // Ambient top-right wash shifting with the active step accent.
          Positioned(
            top: -90,
            right: -80,
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accentColor.withValues(alpha: isDark ? 0.16 : 0.13),
                      accentColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Subtle balancing bottom-left neutral/accent wash.
          Positioned(
            bottom: -100,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      c.textPrimary.withValues(alpha: isDark ? 0.05 : 0.04),
                      c.textPrimary.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(child: _StageCornerTicks()),
                ),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Studio frosted card matching `AuthLayout` with a crisp animated accent top bar.
class SetupStudioCard extends StatelessWidget {
  const SetupStudioCard({
    super.key,
    required this.accentColor,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 20, 18, 20),
  });

  final Color accentColor;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: 0.36),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ]
            : [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: 0.05),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: 0.025),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            decoration: BoxDecoration(
              color: c.surface.withValues(alpha: isDark ? 0.78 : 0.86),
              border: Border.all(
                color: c.borderStrong.withValues(alpha: isDark ? 0.78 : 0.88),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  height: 2.5,
                  color: accentColor,
                ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Editorial step heading mirroring Onboarding's index strip + bold headline.
class SetupStepHeader extends StatelessWidget {
  const SetupStepHeader({
    super.key,
    required this.indexLabel,
    required this.title,
    required this.subtitle,
    required this.accentColor,
  });

  final String indexLabel;
  final String title;
  final String subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 3,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              indexLabel.toUpperCase(),
              style: context.textTheme.labelSmall?.copyWith(
                color: c.textTertiary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          title,
          style: context.textTheme.headlineMedium?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 27,
            height: 1.1,
            letterSpacing: -0.9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: context.textTheme.bodyMedium?.copyWith(
            color: c.textSecondary,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

/// Dot-grid preview showcase frame for live receipt or UPI preview panels.
class PreviewShowcaseFrame extends StatelessWidget {
  const PreviewShowcaseFrame({
    super.key,
    required this.label,
    required this.accentColor,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 18),
  });

  final String label;
  final Color accentColor;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceMuted.withValues(alpha: isDark ? 0.55 : 0.72),
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: DotGridPainter(
                  dotColor: c.textPrimary.withValues(
                    alpha: isDark ? 0.07 : 0.055,
                  ),
                  spacing: 14,
                  radius: 0.85,
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: _StageCornerTicks(inset: 8, length: 8),
            ),
          ),
          Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageCornerTicks extends StatelessWidget {
  const _StageCornerTicks({this.inset = 10, this.length = 10});

  final double inset;
  final double length;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.borderStrong.withValues(alpha: 0.55);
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
          dimension: length,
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
        tick(top: inset, left: inset, isTop: true, isLeft: true),
        tick(top: inset, right: inset, isTop: true, isLeft: false),
        tick(bottom: inset, left: inset, isTop: false, isLeft: true),
        tick(bottom: inset, right: inset, isTop: false, isLeft: false),
      ],
    );
  }
}
