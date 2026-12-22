import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import '../../domain/models/store_profile.dart';

/// Clean standalone thermal receipt preview with perforated bottom edge.
class StoreReceiptPreview extends StatelessWidget {
  const StoreReceiptPreview({super.key, required this.profile});

  final StoreProfile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final sym = profile.currency.symbol;
    final displayName = profile.storeName.trim().isEmpty
        ? 'Your Store Name'
        : profile.storeName.trim();
    final hasAddress = profile.address.trim().isNotEmpty;
    final hasPhone = profile.phone.trim().isNotEmpty;
    final hasGstin = profile.gstin.trim().isNotEmpty;
    final showUpi =
        profile.includeUpiOnReceipt && profile.upiId.trim().isNotEmpty;
    final footerText = profile.receiptFooter.trim().isEmpty
        ? 'Thank you for shopping with us!'
        : profile.receiptFooter.trim();

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: isDark ? 0.4 : 0.06),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipPath(
        clipper: const _ReceiptEdgeClipper(),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(
              top: BorderSide(color: c.primary, width: 3),
              left: BorderSide(color: c.border, width: 1),
              right: BorderSide(color: c.border, width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (profile.showLogoOnReceipt) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isDark ? c.surfaceMuted : c.primary,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: profile.hasLogo
                      ? Icon(
                          Icons.storefront_rounded,
                          size: 20,
                          color: isDark ? c.textPrimary : c.onPrimary,
                        )
                      : Text(
                          profile.initials,
                          style: context.textTheme.labelLarge?.copyWith(
                            color: isDark ? c.textPrimary : c.onPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasAddress
                    ? profile.address.trim()
                    : 'Shop address appears here',
                textAlign: TextAlign.center,
                style: context.textTheme.labelSmall?.copyWith(
                  color: hasAddress ? c.textSecondary : c.textTertiary,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasPhone ? '+91 ${profile.phone.trim()}' : 'Contact number',
                textAlign: TextAlign.center,
                style: context.textTheme.labelSmall?.copyWith(
                  color: hasPhone ? c.textSecondary : c.textTertiary,
                  fontSize: 11.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (hasGstin) ...[
                const SizedBox(height: 2),
                Text(
                  'GSTIN ${profile.gstin.trim().toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textTertiary,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: _ReceiptDashedRule(color: c.borderStrong),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'BILL #1001',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      fontSize: 10.5,
                    ),
                  ),
                  Text(
                    profile.businessType.toUpperCase(),
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SampleItemRow(name: 'Atta 5 kg', amount: '$sym 240.00'),
              const SizedBox(height: 7),
              _SampleItemRow(name: 'Sugar 1 kg', amount: '$sym 48.00'),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _ReceiptDashedRule(color: c.border),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'Total',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$sym 288.00',
                    style: context.textTheme.titleLarge?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (showUpi) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: _ReceiptDashedRule(color: c.border),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        border: Border.all(color: c.upi, width: 1.2),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const SizedBox.square(
                        dimension: 42,
                        child: CustomPaint(painter: _MiniQrPainter()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCAN & PAY',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.upi,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              fontSize: 9.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.effectiveUpiName.isEmpty
                                ? displayName
                                : profile.effectiveUpiName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            profile.upiId.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Text(
                footerText,
                textAlign: TextAlign.center,
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thermal-paper sawtooth bottom edge.
class _ReceiptEdgeClipper extends CustomClipper<Path> {
  const _ReceiptEdgeClipper();

  @override
  Path getClip(Size size) {
    const toothWidth = 10.0;
    const toothHeight = 6.0;
    final path = Path()
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - toothHeight);

    final count = (size.width / toothWidth).ceil();
    final actualWidth = size.width / count;
    for (int i = count; i > 0; i--) {
      final midX = (i - 0.5) * actualWidth;
      final leftX = (i - 1) * actualWidth;
      path
        ..lineTo(midX, size.height)
        ..lineTo(leftX, size.height - toothHeight);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _SampleItemRow extends StatelessWidget {
  const _SampleItemRow({required this.name, required this.amount});

  final String name;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodySmall?.copyWith(
              color: c.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          amount,
          style: context.textTheme.bodySmall?.copyWith(
            color: c.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ReceiptDashedRule extends StatelessWidget {
  const _ReceiptDashedRule({required this.color});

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

class _MiniQrPainter extends CustomPainter {
  const _MiniQrPainter();

  static const List<String> _matrix = [
    '111010111',
    '101000101',
    '111010111',
    '000101000',
    '101101101',
    '010010010',
    '111011010',
    '101001101',
    '111010011',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cols = _matrix.first.length;
    final cell = size.width / cols;
    final paint = Paint()..color = AppColors.textPrimaryLight;

    for (int r = 0; r < _matrix.length; r++) {
      for (int col = 0; col < cols; col++) {
        if (_matrix[r][col] == '1') {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, r * cell, cell * 0.95, cell * 0.95),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
