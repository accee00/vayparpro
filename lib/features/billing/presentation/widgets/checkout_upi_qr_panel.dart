import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/features/billing/domain/entities/upi_uri.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_primitives.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';

class CheckoutUpiQrPanel extends StatelessWidget {
  const CheckoutUpiQrPanel({
    super.key,
    required this.profile,
    required this.hasUpiId,
    required this.useStaticQr,
    required this.qrAmount,
    required this.upiConfirmed,
    required this.onToggleStaticQr,
    required this.onConfirmedChanged,
  });

  final StoreProfile profile;
  final bool hasUpiId;
  final bool useStaticQr;
  final double? qrAmount;
  final bool upiConfirmed;
  final VoidCallback onToggleStaticQr;
  final ValueChanged<bool> onConfirmedChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (!hasUpiId) {
      return CheckoutPanelCard(
        children: [
          Text(
            'UPI ID not configured',
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add your store UPI ID in Store Settings to generate live payment QR codes.',
            style: context.textTheme.bodySmall?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.storeSettings),
            icon: const Icon(Icons.settings_outlined, size: 16),
            label: const Text('Open Store Settings'),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: upiConfirmed,
            onChanged: (v) => onConfirmedChanged(v ?? false),
            title: const Text(
              'Customer paid via external UPI QR',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      );
    }

    final uri = buildUpiPaymentUri(
      upiId: profile.upiId,
      payeeName: profile.effectiveUpiName,
      amount: qrAmount,
      note: 'VayparPro Bill',
    );

    return CheckoutPanelCard(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              useStaticQr ? 'STATIC STORE QR' : 'SCAN & PAY',
              style: context.textTheme.labelSmall?.copyWith(
                color: c.upi,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            TextButton(
              onPressed: onToggleStaticQr,
              child: Text(
                useStaticQr ? 'Use bill amount QR' : 'Static QR fallback',
                style: TextStyle(
                  color: c.upi,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: c.upi, width: 1.5),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: QrImageView(
              data: uri.toString(),
              size: 168,
              backgroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          profile.effectiveUpiName.isEmpty
              ? profile.storeName
              : profile.effectiveUpiName,
          textAlign: TextAlign.center,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          profile.upiId,
          textAlign: TextAlign.center,
          style: context.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 6),
        Text(
          'Verify payment in your UPI app before confirming below.',
          textAlign: TextAlign.center,
          style: context.textTheme.labelSmall?.copyWith(
            color: c.textTertiary,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: upiConfirmed ? c.cash.withValues(alpha: 0.12) : c.stage,
          shape: RoundedRectangleBorder(
            side: BorderSide(
              color: upiConfirmed
                  ? c.cash.withValues(alpha: 0.45)
                  : c.borderStrong,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          clipBehavior: Clip.antiAlias,
          child: CheckboxListTile(
            value: upiConfirmed,
            activeColor: c.cash,
            onChanged: (v) => onConfirmedChanged(v ?? false),
            title: const Text(
              'I have verified UPI payment received',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
          ),
        ),
      ],
    );
  }
}
