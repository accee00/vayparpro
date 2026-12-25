import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/entities/upi_uri.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Thermal-paper perforated-edge receipt styled after `StoreReceiptPreview`,
/// rendering a completed or cancelled [Bill] with optional live UPI QR.
class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final hasUpi = bill.storeUpiId.trim().isNotEmpty && !bill.isCancelled;
    final qrAmount = bill.upiAmount > 0 ? bill.upiAmount : bill.total;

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
              top: BorderSide(
                color: bill.isCancelled ? c.error : c.primary,
                width: 3,
              ),
              left: BorderSide(color: c.border, width: 1),
              right: BorderSide(color: c.border, width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                bill.storeName.trim(),
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: -0.4,
                ),
              ),
              if (bill.storeAddress.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  bill.storeAddress.trim(),
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
              if (bill.storePhone.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  '+91 ${bill.storePhone.trim()}',
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              if (bill.storeGstin.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  'GSTIN ${bill.storeGstin.trim().toUpperCase()}',
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textTertiary,
                    fontWeight: FontWeight.w600,
                    fontSize: 10.5,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
              if (bill.isCancelled) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.error.withValues(alpha: 0.12),
                    border: Border.all(color: c.error.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    bill.cancelReason.trim().isNotEmpty
                        ? 'CANCELLED · ${bill.cancelReason.trim()}'
                        : 'CANCELLED',
                    textAlign: TextAlign.center,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.error,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: _DashedRule(color: c.borderStrong),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    bill.billNumber,
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _formatDate(bill.createdAt),
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (bill.customerName.trim().isNotEmpty ||
                  bill.customerPhone.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Customer: ${bill.customerName.trim().isEmpty ? 'Guest' : bill.customerName.trim()}'
                    '${bill.customerPhone.trim().isNotEmpty ? ' · ${bill.customerPhone.trim()}' : ''}',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (final item in bill.items) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            '${item.formattedQty} × ${Product.formatRupees(item.unitPrice)}'
                            '${item.itemDiscountAmount > 0.001 ? '  (-${Product.formatRupees(item.itemDiscountAmount)})' : ''}',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Product.formatRupees(item.lineTotal),
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: _DashedRule(color: c.border),
              ),
              _AmountRow(
                label: 'Subtotal',
                value: Product.formatRupees(bill.subtotal),
              ),
              if (bill.totalDiscount > 0.001) ...[
                const SizedBox(height: 4),
                _AmountRow(
                  label: 'Discount',
                  value: '-${Product.formatRupees(bill.totalDiscount)}',
                  valueColor: c.cash,
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total',
                    style: context.textTheme.titleSmall?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    Product.formatRupees(bill.total),
                    style: context.textTheme.titleLarge?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _DashedRule(color: c.border),
              ),
              _AmountRow(
                label: 'Payment mode',
                value: bill.paymentMode.label,
              ),
              if (bill.cashAmount > 0) ...[
                const SizedBox(height: 4),
                _AmountRow(
                  label: 'Cash paid',
                  value: Product.formatRupees(bill.cashAmount),
                ),
              ],
              if (bill.upiAmount > 0) ...[
                const SizedBox(height: 4),
                _AmountRow(
                  label: bill.upiConfirmed ? 'UPI (Verified)' : 'UPI',
                  value: Product.formatRupees(bill.upiAmount),
                  valueColor: c.upi,
                ),
              ],
              if (bill.udhaarAmount > 0) ...[
                const SizedBox(height: 4),
                _AmountRow(
                  label: 'Udhaar balance',
                  value: Product.formatRupees(bill.udhaarAmount),
                  valueColor: c.udhaar,
                ),
              ],
              if (hasUpi) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: _DashedRule(color: c.border),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: c.upi, width: 1.2),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: QrImageView(
                        data: buildUpiPaymentUri(
                          upiId: bill.storeUpiId,
                          payeeName: bill.storeUpiName.isEmpty
                              ? bill.storeName
                              : bill.storeUpiName,
                          amount: qrAmount,
                          note: bill.billNumber,
                        ).toString(),
                        size: 56,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCAN & PAY VIA UPI',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.upi,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              fontSize: 9.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bill.storeUpiName.isEmpty
                                ? bill.storeName
                                : bill.storeUpiName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            bill.storeUpiId,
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
                bill.receiptFooter.trim().isEmpty
                    ? 'Thank you for shopping with us!'
                    : bill.receiptFooter.trim(),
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

  static String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '${dt.day} ${months[dt.month - 1]} · $h:$m $ap';
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.textTheme.bodySmall?.copyWith(
            color: c.textSecondary,
            fontSize: 12.5,
          ),
        ),
        Text(
          value,
          style: context.textTheme.bodySmall?.copyWith(
            color: valueColor ?? c.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DashedRule extends StatelessWidget {
  const _DashedRule({required this.color});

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
