import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import 'dot_grid_painter.dart';

/// Shared full-height dot-grid stage filling the upper onboarding canvas.
class _HeroStage extends StatelessWidget {
  const _HeroStage({required this.accentColor, required this.child});

  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: c.stage,
        border: Border.all(color: c.border, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: DotGridPainter(
              dotColor: c.textPrimary.withValues(alpha: isDark ? 0.08 : 0.07),
              spacing: 16,
              radius: 0.9,
            ),
          ),
          // Soft ambient corner wash keyed to the slide accent.
          Positioned(
            top: -50,
            right: -50,
            child: IgnorePointer(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accentColor.withValues(alpha: isDark ? 0.16 : 0.12),
                      accentColor.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Corner registration ticks for a crisp studio look.
          const _CornerTicks(),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerTicks extends StatelessWidget {
  const _CornerTicks();

  @override
  Widget build(BuildContext context) {
    final color = context.colors.borderStrong.withValues(alpha: 0.7);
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

List<BoxShadow> _cardShadow(bool isDark) {
  if (isDark) {
    return [
      BoxShadow(
        color: AppColors.shadow.withValues(alpha: 0.45),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ];
  }
  return [
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
    BoxShadow(
      color: AppColors.shadow.withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    this.withDot = false,
  });

  final String label;
  final Color color;
  final bool withDot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (withDot) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              fontSize: 10,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 1 hero: layered POS receipt card with barcode scanner badge.
class BillingPreviewCard extends StatelessWidget {
  const BillingPreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final accent = c.cash;

    return _HeroStage(
      accentColor: accent,
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Offset secondary backplate adds depth without breaking sharp geometry.
            Positioned(
              left: 10,
              right: -2,
              top: 10,
              bottom: -10,
              child: Container(
                decoration: BoxDecoration(
                  color: c.border,
                  border: Border.all(color: c.borderStrong, width: 1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
            // Primary bill card.
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.borderStrong, width: 1),
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: _cardShadow(isDark),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // High-contrast inverted header strip.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    color: isDark ? c.surfaceMuted : c.primary,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'BILL #1042',
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: isDark ? c.textPrimary : c.onPrimary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '3 items',
                              style: context.textTheme.labelSmall?.copyWith(
                                color: (isDark ? c.textPrimary : c.onPrimary)
                                    .withValues(alpha: 0.78),
                                fontWeight: FontWeight.w600,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Barcode viewfinder strip.
                        Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: c.surfaceMuted,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.5),
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: CustomPaint(
                            painter: _BarcodePainter(
                              barColor: c.textPrimary,
                              scanLineColor: accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const _BillRow(
                          name: 'Atta 5 kg',
                          qty: '1',
                          price: '₹240',
                        ),
                        const SizedBox(height: 9),
                        const _BillRow(
                          name: 'Loose sugar',
                          qty: '500g',
                          price: '₹24',
                        ),
                        const SizedBox(height: 9),
                        const _BillRow(
                          name: 'Amul milk',
                          qty: '2',
                          price: '₹54',
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: _DashedLine(color: c.borderStrong),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Total due',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: c.textSecondary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              '₹318.00',
                              style: context.textTheme.titleLarge?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Floating scan-speed chip.
            Positioned(
              right: -6,
              bottom: -14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, size: 12, color: c.onPrimary),
                    const SizedBox(width: 3),
                    Text(
                      'Scanned in 0.4s',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.onPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.name, required this.qty, required this.price});

  final String name;
  final String qty;
  final String price;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: Text(
            name,
            style: context.textTheme.bodySmall?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            qty,
            style: context.textTheme.labelSmall?.copyWith(
              color: c.textTertiary,
              fontWeight: FontWeight.w600,
              fontSize: 10,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Text(
          price,
          style: context.textTheme.bodySmall?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 4.0;
        const dashSpace = 4.0;
        final count = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            ),
          ),
        );
      },
    );
  }
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.barColor, required this.scanLineColor});

  final Color barColor;
  final Color scanLineColor;

  static const List<double> _pattern = [
    2,
    1,
    1,
    2,
    3,
    1,
    1,
    1,
    2,
    1,
    3,
    1,
    1,
    2,
    1,
    1,
    2,
    1,
    3,
    1,
    2,
    1,
    1,
    2,
    1,
    3,
    1,
    1,
    2,
    1,
    2,
    1,
    1,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final totalUnits = _pattern.fold<double>(0, (a, b) => a + b);
    final unit = size.width / totalUnits;
    final barPaint = Paint()..color = barColor;
    double x = 0;
    for (int i = 0; i < _pattern.length; i++) {
      final w = _pattern[i] * unit;
      if (i.isEven) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), barPaint);
      }
      x += w;
    }

    final scanPaint = Paint()
      ..color = scanLineColor
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(-6, size.height / 2),
      Offset(size.width + 6, size.height / 2),
      scanPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.barColor != barColor ||
      oldDelegate.scanLineColor != scanLineColor;
}

/// Slide 2 hero: merchant UPI QR checkout pass with split payment bar.
class UpiPreviewCard extends StatelessWidget {
  const UpiPreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final accent = c.upi;

    return _HeroStage(
      accentColor: accent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 10,
            right: -2,
            top: 10,
            bottom: -10,
            child: Container(
              decoration: BoxDecoration(
                color: c.border,
                border: Border.all(color: c.borderStrong, width: 1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderStrong, width: 1),
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: _cardShadow(isDark),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dark merchant header band.
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  color: isDark ? c.surfaceMuted : c.primary,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'SHARMA GENERAL',
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: isDark ? c.textPrimary : c.onPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '₹318.00',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: isDark ? c.textPrimary : c.onPrimary,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                  child: Column(
                    children: [
                      // High-contrast QR plate framed with sharp blue corner accents.
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          border: Border.all(color: accent, width: 1.5),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const SizedBox.square(
                          dimension: 96,
                          child: CustomPaint(painter: _QrPreviewPainter()),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Scan with any UPI app',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textTertiary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Docked split-payment bar.
                      Container(
                        decoration: BoxDecoration(
                          color: c.surfaceMuted,
                          border: Border.all(color: c.border, width: 1),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _SplitCell(
                                  dotColor: c.cash,
                                  label: 'Cash',
                                  amount: '₹100',
                                ),
                              ),
                              VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: c.border,
                              ),
                              Expanded(
                                child: _SplitCell(
                                  dotColor: c.upi,
                                  label: 'UPI',
                                  amount: '₹218',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitCell extends StatelessWidget {
  const _SplitCell({
    required this.dotColor,
    required this.label,
    required this.amount,
  });

  final Color dotColor;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            amount,
            style: context.textTheme.labelMedium?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QrPreviewPainter extends CustomPainter {
  const _QrPreviewPainter();

  static const List<String> _matrix = [
    '11101010111',
    '10100100101',
    '11101110111',
    '00001010000',
    '10110101101',
    '01011010010',
    '11001101101',
    '00001001010',
    '11101100111',
    '10100110100',
    '11101001011',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rows = _matrix.length;
    final cols = _matrix.first.length;
    final cell = size.width / cols;
    final paint = Paint()..color = AppColors.textPrimaryLight;

    for (int r = 0; r < rows; r++) {
      for (int col = 0; col < cols; col++) {
        if (_matrix[r][col] == '1') {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, r * cell, cell * 0.96, cell * 0.96),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Slide 3 hero: crisp udhaar ledger card with settlement progress & toast.
class UdhaarPreviewCard extends StatelessWidget {
  const UdhaarPreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final accent = c.ochre;

    return _HeroStage(
      accentColor: accent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 10,
            right: -2,
            top: 10,
            bottom: -10,
            child: Container(
              decoration: BoxDecoration(
                color: c.border,
                border: Border.all(color: c.borderStrong, width: 1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderStrong, width: 1),
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: _cardShadow(isDark),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: isDark ? c.surfaceMuted : c.primary,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'RV',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: isDark ? c.textPrimary : c.onPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ramesh Verma',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Regular customer',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusPill(label: 'DUE', color: accent, withDot: true),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    border: Border.all(color: c.border, width: 1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '₹1,250',
                                style: context.textTheme.headlineSmall
                                    ?.copyWith(
                                      color: c.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.6,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '40% settled',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.cash,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: LinearProgressIndicator(
                          value: 0.4,
                          minHeight: 4,
                          backgroundColor: c.borderStrong,
                          valueColor: AlwaysStoppedAnimation<Color>(c.cash),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _LedgerRow(
                  label: 'Part paid · UPI',
                  meta: 'Today, 11:20 AM',
                  amount: '−₹500',
                  amountColor: c.cash,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Divider(height: 1, color: c.border),
                ),
                _LedgerRow(
                  label: 'Bill #1038',
                  meta: 'Yesterday',
                  amount: '+₹850',
                  amountColor: c.textPrimary,
                ),
              ],
            ),
          ),
          Positioned(
            right: -6,
            bottom: -14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                boxShadow: _cardShadow(isDark),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_rounded, size: 12, color: c.cash),
                  const SizedBox(width: 4),
                  Text(
                    'Payment logged',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    required this.label,
    required this.meta,
    required this.amount,
    required this.amountColor,
  });

  final String label;
  final String meta;
  final String amount;
  final Color amountColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.textTheme.bodySmall?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                meta,
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
        Text(
          amount,
          style: context.textTheme.bodySmall?.copyWith(
            color: amountColor,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
