import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/animated_nav_icons.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';

enum AppNavDestination {
  home(
    label: 'Home',
    iconAsset: AppIcons.home,
    activeIconAsset: AppIcons.homeActive,
    lottieAsset: AppIcons.homeBounceLottie,
  ),
  stock(
    label: 'Stock',
    iconAsset: AppIcons.stock,
    activeIconAsset: AppIcons.stockActive,
    lottieAsset: AppIcons.stockBurstLottie,
  ),
  udhaar(
    label: 'Udhaar',
    iconAsset: AppIcons.udhaar,
    activeIconAsset: AppIcons.udhaarActive,
    lottieAsset: AppIcons.udhaarCardPeekLottie,
  ),
  bills(
    label: 'Bills',
    iconAsset: AppIcons.bills,
    activeIconAsset: AppIcons.billsActive,
    lottieAsset: AppIcons.billsPrintLottie,
  );

  const AppNavDestination({
    required this.label,
    required this.iconAsset,
    required this.activeIconAsset,
    required this.lottieAsset,
  });

  final String label;
  final String iconAsset;
  final String activeIconAsset;
  final String lottieAsset;

  Color accentColor(BuildContext context) {
    final c = context.colors;
    return switch (this) {
      AppNavDestination.home => c.primary,
      AppNavDestination.stock => c.ochre,
      AppNavDestination.udhaar => c.udhaar,
      AppNavDestination.bills => c.upi,
    };
  }
}

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onScanTap,
    this.activeCartCount = 0,
    this.hasLowStockAlert = false,
    this.hasUdhaarDue = false,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onScanTap;
  final int activeCartCount;
  final bool hasLowStockAlert;
  final bool hasUdhaarDue;

  static const double _barHeight = 64;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final activeAccent = AppNavDestination.values[currentIndex.clamp(0, 3)]
        .accentColor(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: AppColors.shadow.withValues(alpha: 0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: AppColors.shadow.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: AppColors.shadow.withValues(alpha: 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: _barHeight,
                decoration: BoxDecoration(
                  color: c.stage.withValues(alpha: isDark ? 0.86 : 0.9),
                  border: Border.all(
                    color: c.borderStrong.withValues(
                      alpha: isDark ? 0.85 : 0.92,
                    ),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: CustomPaint(
                        painter: DotGridPainter(
                          dotColor: c.textPrimary.withValues(
                            alpha: isDark ? 0.1 : 0.08,
                          ),
                          spacing: 12,
                          radius: 0.85,
                        ),
                      ),
                    ),

                    Positioned(
                      top: -28,
                      left: 0,
                      right: 0,
                      child: IgnorePointer(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                activeAccent.withValues(
                                  alpha: isDark ? 0.14 : 0.08,
                                ),
                                activeAccent.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const Positioned.fill(
                      child: IgnorePointer(
                        child: _NavCornerTicks(inset: 4, length: 6),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _BottomNavTab(
                            destination: AppNavDestination.home,
                            isSelected: currentIndex == 0,
                            onTap: () => onSelectTab(0),
                          ),
                        ),
                        Expanded(
                          child: _BottomNavTab(
                            destination: AppNavDestination.stock,
                            isSelected: currentIndex == 1,
                            showDot: hasLowStockAlert,
                            onTap: () => onSelectTab(1),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: _ScanActionButton(
                            activeCartCount: activeCartCount,
                            onTap: onScanTap,
                          ),
                        ),
                        Expanded(
                          child: _BottomNavTab(
                            destination: AppNavDestination.udhaar,
                            isSelected: currentIndex == 2,
                            showDot: hasUdhaarDue,
                            onTap: () => onSelectTab(2),
                          ),
                        ),
                        Expanded(
                          child: _BottomNavTab(
                            destination: AppNavDestination.bills,
                            isSelected: currentIndex == 3,
                            onTap: () => onSelectTab(3),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppNavigationRail extends StatelessWidget {
  const AppNavigationRail({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onScanTap,
    required this.onSettingsTap,
    this.activeCartCount = 0,
    this.hasLowStockAlert = false,
    this.hasUdhaarDue = false,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onScanTap;
  final VoidCallback onSettingsTap;
  final int activeCartCount;
  final bool hasLowStockAlert;
  final bool hasUdhaarDue;

  static const double _railWidth = 78;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      width: _railWidth,
      decoration: BoxDecoration(
        color: c.stage,
        border: Border(right: BorderSide(color: c.borderStrong, width: 1)),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: DotGridPainter(
                dotColor: c.textPrimary.withValues(alpha: isDark ? 0.09 : 0.07),
                spacing: 14,
                radius: 0.85,
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: _NavCornerTicks(inset: 5, length: 7)),
          ),
          SafeArea(
            right: false,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'V',
                    style: context.textTheme.titleSmall?.copyWith(
                      color: c.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _ScanActionButton(
                  activeCartCount: activeCartCount,
                  onTap: onScanTap,
                  compact: true,
                ),
                const SizedBox(height: 18),
                Divider(height: 1, indent: 14, endIndent: 14, color: c.border),
                const SizedBox(height: 8),
                for (int i = 0; i < AppNavDestination.values.length; i++)
                  _RailNavTab(
                    destination: AppNavDestination.values[i],
                    isSelected: currentIndex == i,
                    showDot:
                        (i == 1 && hasLowStockAlert) ||
                        (i == 2 && hasUdhaarDue),
                    onTap: () => onSelectTab(i),
                  ),
                const Spacer(),
                IconButton(
                  onPressed: onSettingsTap,
                  tooltip: 'Store settings',
                  icon: AppSvgIcon(
                    AppIcons.settings,
                    size: 21,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavTab extends StatelessWidget {
  const _BottomNavTab({
    required this.destination,
    required this.isSelected,
    required this.onTap,
    this.showDot = false,
  });

  final AppNavDestination destination;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = destination.accentColor(context);
    final fg = isSelected ? c.textPrimary : c.textTertiary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final fastDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final indicatorDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Semantics(
      selected: isSelected,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedOpacity(
              duration: indicatorDuration,
              curve: Curves.easeOutCubic,
              opacity: isSelected ? 1 : 0,
              child: AnimatedContainer(
                duration: indicatorDuration,
                curve: Curves.easeOutCubic,
                width: isSelected ? 22 : 6,
                height: 2.5,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
            const Spacer(),
            Stack(
              clipBehavior: Clip.none,
              children: [
                NavLottieIcon(
                  iconAsset: destination.iconAsset,
                  activeIconAsset: destination.activeIconAsset,
                  lottieAsset: destination.lottieAsset,
                  isSelected: isSelected,
                  size: 22,
                  color: isSelected ? accent : fg,
                ),
                if (showDot)
                  Positioned(
                    right: -4,
                    top: -3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: accent,
                        border: Border.all(color: c.surface, width: 1.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: fastDuration,
              curve: Curves.easeOutCubic,
              style:
                  context.textTheme.labelSmall?.copyWith(
                    color: fg,
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: 0.1,
                  ) ??
                  TextStyle(
                    color: fg,
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
              child: Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _RailNavTab extends StatelessWidget {
  const _RailNavTab({
    required this.destination,
    required this.isSelected,
    required this.onTap,
    this.showDot = false,
  });

  final AppNavDestination destination;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = destination.accentColor(context);
    final fg = isSelected ? c.textPrimary : c.textTertiary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final fastDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final indicatorDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240);

    return Semantics(
      selected: isSelected,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              AnimatedOpacity(
                duration: indicatorDuration,
                curve: Curves.easeOutCubic,
                opacity: isSelected ? 1 : 0,
                child: AnimatedContainer(
                  duration: indicatorDuration,
                  curve: Curves.easeOutCubic,
                  width: 2.5,
                  height: isSelected ? 24 : 6,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        NavLottieIcon(
                          iconAsset: destination.iconAsset,
                          activeIconAsset: destination.activeIconAsset,
                          lottieAsset: destination.lottieAsset,
                          isSelected: isSelected,
                          size: 22,
                          color: isSelected ? accent : fg,
                        ),
                        if (showDot)
                          Positioned(
                            right: -4,
                            top: -3,
                            child: Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: accent,
                                border: Border.all(
                                  color: c.surface,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    AnimatedDefaultTextStyle(
                      duration: fastDuration,
                      curve: Curves.easeOutCubic,
                      style:
                          context.textTheme.labelSmall?.copyWith(
                            color: fg,
                            fontSize: 10,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ) ??
                          TextStyle(
                            color: fg,
                            fontSize: 10,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                      child: Text(
                        destination.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2.5),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanActionButton extends StatelessWidget {
  const _ScanActionButton({
    required this.onTap,
    this.activeCartCount = 0,
    this.compact = false,
  });

  final VoidCallback onTap;
  final int activeCartCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final width = compact ? 46.0 : 54.0;
    final height = compact ? 44.0 : 44.0;

    return Semantics(
      button: true,
      label: activeCartCount > 0
          ? 'Scan barcode, $activeCartCount items in bill'
          : 'Scan barcode',
      child: Tooltip(
        message: 'Scan & bill',
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: c.cash.withValues(alpha: isDark ? 0.48 : 0.40),
                  width: 1,
                ),
              ),
              child: Material(
                color: c.cash.withValues(alpha: isDark ? 0.14 : 0.10),
                borderRadius: BorderRadius.circular(AppRadius.md - 1),
                child: InkWell(
                  onTap: onTap,
                  splashColor: c.cash.withValues(alpha: 0.18),
                  highlightColor: c.cash.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.md - 1),
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: Center(
                      child: AppSvgIcon(AppIcons.scan, size: 22, color: c.cash),
                    ),
                  ),
                ),
              ),
            ),
            if (activeCartCount > 0)
              Positioned(
                right: -5,
                top: -5,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: c.textPrimary,
                    border: Border.all(color: c.stage, width: 1.5),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    activeCartCount > 99 ? '99+' : '$activeCartCount',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.surface,
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                      height: 1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavCornerTicks extends StatelessWidget {
  const _NavCornerTicks({this.inset = 4, this.length = 6});

  final double inset;
  final double length;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.borderStrong.withValues(alpha: 0.75);
    const thick = 1.1;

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
