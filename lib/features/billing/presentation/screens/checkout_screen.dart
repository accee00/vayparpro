import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/entities/upi_uri.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _cashTenderedController = TextEditingController();
  final _splitCashController = TextEditingController();
  final _splitUpiController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();

  PaymentMode _mode = PaymentMode.cash;
  bool _useStaticQr = false;
  bool _upiConfirmed = false;
  bool _submitted = false;
  String _selectedCustomerId = '';

  @override
  void initState() {
    super.initState();
    final billState = context.read<BillingBloc>().state;
    final udhaarBloc = context.read<UdhaarBloc>();
    if (udhaarBloc.state.status == UdhaarStatus.initial) {
      udhaarBloc.add(const LoadCustomers());
    }
    _customerNameController.text = billState.customerName;
    _customerPhoneController.text = billState.customerPhone;
    _splitCashController.text = Product.formatQuantity(
      (billState.grandTotal / 2).floorToDouble(),
    );
    final upiHalf = billState.grandTotal - _parse(_splitCashController);
    _splitUpiController.text = upiHalf > 0
        ? Product.formatQuantity(double.parse(upiHalf.toStringAsFixed(2)))
        : '';
  }

  @override
  void dispose() {
    _cashTenderedController.dispose();
    _splitCashController.dispose();
    _splitUpiController.dispose();
    _customerNameController.dispose();
    _customerPhoneController.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  (double cash, double upi, double udhaar) _splitFor(double total) {
    return switch (_mode) {
      PaymentMode.cash => (total, 0, 0),
      PaymentMode.upi => (0, total, 0),
      PaymentMode.udhaar => (0, 0, total),
      PaymentMode.split => () {
        final cash = _parse(_splitCashController).clamp(0, total).toDouble();
        final upi = _parse(_splitUpiController)
            .clamp(0, (total - cash).clamp(0, total))
            .toDouble();
        final udhaar = double.parse(
          (total - cash - upi).clamp(0, total).toStringAsFixed(2),
        );
        return (cash, upi, udhaar);
      }(),
    };
  }

  void _completeBill(BillingState billState) {
    final total = billState.grandTotal;
    final (cash, upi, udhaar) = _splitFor(total);

    if (upi > 0 && !_upiConfirmed) {
      showAppSnackBar(
        context,
        'Confirm UPI payment received before completing the bill',
        type: SnackBarType.failure,
      );
      return;
    }

    if (udhaar > 0 && _customerNameController.text.trim().isEmpty) {
      showAppSnackBar(
        context,
        'Enter customer name to record Udhaar balance',
        type: SnackBarType.failure,
      );
      return;
    }

    final billingBloc = context.read<BillingBloc>();
    if (_customerNameController.text.trim() != billState.customerName ||
        _customerPhoneController.text.trim() != billState.customerPhone) {
      billingBloc.add(
        UpdateCartCustomer(
          name: _customerNameController.text.trim(),
          phone: _customerPhoneController.text.trim(),
        ),
      );
    }

    final storeProfile =
        context.read<StoreBloc>().state.profile ?? const StoreProfile();
    final productsById = {
      for (final p in context.read<ProductBloc>().state.products) p.id: p,
    };

    _submitted = true;
    final cleanName = _customerNameController.text.trim();
    final cleanPhone = _customerPhoneController.text.trim();
    billingBloc.add(
      CompleteBillRequested(
        storeProfile: storeProfile,
        productsById: productsById,
        paymentMode: _mode,
        cashAmount: cash,
        upiAmount: upi,
        udhaarAmount: udhaar,
        upiConfirmed: upi > 0 ? _upiConfirmed : false,
        customerId: _selectedCustomerId,
        customerName: cleanName,
        customerPhone: cleanPhone,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final storeProfile =
        context.select<StoreBloc, StoreProfile?>(
          (bloc) => bloc.state.profile,
        ) ??
        const StoreProfile();

    return BlocConsumer<BillingBloc, BillingState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == BillingStatus.completed &&
            state.lastCompletedBill != null) {
          _submitted = false;
          final productBloc = context.read<ProductBloc>();
          for (final updated in state.lastUpdatedProducts) {
            productBloc.add(ProductStockUpdated(updated));
          }
          final updatedCustomer = state.lastUpdatedCustomer;
          if (updatedCustomer != null) {
            context.read<UdhaarBloc>().add(CustomerSynced(updatedCustomer));
          }
          context.pushReplacement(
            AppRoutes.receipt,
            extra: state.lastCompletedBill,
          );
        } else if (state.status == BillingStatus.failure &&
            state.errorMessage != null) {
          _submitted = false;
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, billState) {
        final total = billState.grandTotal;
        final (cashAmt, upiAmt, udhaarAmt) = _splitFor(total);
        final tendered = _parse(_cashTenderedController);
        final changeDue = tendered > total ? tendered - total : 0.0;
        final hasUpiId = storeProfile.upiId.trim().isNotEmpty;

        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  children: [
                    _buildTopBar(context),
                    Expanded(
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          _TotalHeroCard(
                            total: total,
                            itemCount: billState.cartLineCount,
                            discountTotal:
                                billState.itemDiscountTotal +
                                billState.billDiscountAmount,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'PAYMENT MODE',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              fontSize: 10.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final mode in PaymentMode.values) ...[
                                Expanded(
                                  child: _ModeButton(
                                    mode: mode,
                                    selected: _mode == mode,
                                    onTap: () => setState(() {
                                      _mode = mode;
                                      _upiConfirmed = false;
                                    }),
                                  ),
                                ),
                                if (mode != PaymentMode.values.last)
                                  const SizedBox(width: 6),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_mode == PaymentMode.cash)
                            _buildCashPanel(
                              context,
                              total: total,
                              changeDue: changeDue,
                            ),
                          if (_mode == PaymentMode.split)
                            _buildSplitPanel(
                              context,
                              total: total,
                              cashAmt: cashAmt,
                              upiAmt: upiAmt,
                              udhaarAmt: udhaarAmt,
                            ),
                          if ((_mode == PaymentMode.upi ||
                              (_mode == PaymentMode.split && upiAmt > 0))) ...[
                            const SizedBox(height: 12),
                            _buildUpiQrPanel(
                              context,
                              profile: storeProfile,
                              hasUpiId: hasUpiId,
                              qrAmount: _useStaticQr ? null : upiAmt,
                            ),
                          ],
                          if (_mode == PaymentMode.udhaar || udhaarAmt > 0) ...[
                            const SizedBox(height: 12),
                            _buildUdhaarPanel(context, amount: udhaarAmt),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      decoration: BoxDecoration(
                        color: c.bg,
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: AuthPrimaryButton(
                        label: 'Complete bill · ${Product.formatRupees(total)}',
                        isLoading: billState.isSaving,
                        trailingIcon: Icons.check_rounded,
                        onPressed: () => _completeBill(billState),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 40,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Checkout',
            style: context.textTheme.titleLarge?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 21,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashPanel(
    BuildContext context, {
    required double total,
    required double changeDue,
  }) {
    final c = context.colors;
    final presets = <double>[total, 100, 200, 500, 2000];

    return _PanelCard(
      children: [
        TextField(
          controller: _cashTenderedController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Cash received (optional)',
            prefixText: '₹ ',
            hintText: 'Calculate change to return',
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final amt in presets)
              ActionChip(
                label: Text(
                  amt == total ? 'Exact' : Product.formatRupees(amt),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
                backgroundColor: c.stage,
                side: BorderSide(color: c.borderStrong),
                onPressed: () => setState(
                  () => _cashTenderedController.text = Product.formatQuantity(
                    amt,
                  ),
                ),
              ),
          ],
        ),
        if (changeDue > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: c.cash.withValues(alpha: 0.12),
              border: Border.all(color: c.cash.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Change to return',
                  style: TextStyle(
                    color: c.cash,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  Product.formatRupees(changeDue),
                  style: TextStyle(
                    color: c.cash,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSplitPanel(
    BuildContext context, {
    required double total,
    required double cashAmt,
    required double upiAmt,
    required double udhaarAmt,
  }) {
    final c = context.colors;

    return _PanelCard(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _splitCashController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Cash amount',
                  prefixText: '₹ ',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _splitUpiController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => setState(() => _upiConfirmed = false),
                decoration: const InputDecoration(
                  labelText: 'UPI amount',
                  prefixText: '₹ ',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Remaining (Udhaar)',
              style: context.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              Product.formatRupees(udhaarAmt),
              style: context.textTheme.bodyMedium?.copyWith(
                color: udhaarAmt > 0 ? c.udhaar : c.cash,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUpiQrPanel(
    BuildContext context, {
    required StoreProfile profile,
    required bool hasUpiId,
    required double? qrAmount,
  }) {
    final c = context.colors;

    if (!hasUpiId) {
      return _PanelCard(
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
            value: _upiConfirmed,
            onChanged: (v) => setState(() => _upiConfirmed = v ?? false),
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

    return _PanelCard(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _useStaticQr ? 'STATIC STORE QR' : 'SCAN & PAY',
              style: context.textTheme.labelSmall?.copyWith(
                color: c.upi,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _useStaticQr = !_useStaticQr),
              child: Text(
                _useStaticQr ? 'Use bill amount QR' : 'Static QR fallback',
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
        Container(
          decoration: BoxDecoration(
            color: _upiConfirmed ? c.cash.withValues(alpha: 0.12) : c.stage,
            border: Border.all(
              color: _upiConfirmed
                  ? c.cash.withValues(alpha: 0.45)
                  : c.borderStrong,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: CheckboxListTile(
            value: _upiConfirmed,
            activeColor: c.cash,
            onChanged: (v) => setState(() => _upiConfirmed = v ?? false),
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

  Widget _buildUdhaarPanel(BuildContext context, {required double amount}) {
    final c = context.colors;
    final customers = context.select<UdhaarBloc, List<Customer>>(
      (bloc) => bloc.state.customers,
    );

    return _PanelCard(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'UDHAAR (CREDIT)',
              style: context.textTheme.labelSmall?.copyWith(
                color: c.udhaar,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
            Text(
              Product.formatRupees(amount),
              style: TextStyle(
                color: c.udhaar,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (customers.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: customers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final cust = customers[index];
                final selected = _selectedCustomerId == cust.id;
                return Material(
                  color: selected ? c.udhaar : c.stage,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: InkWell(
                    onTap: () => setState(() {
                      _selectedCustomerId = cust.id;
                      _customerNameController.text = cust.name;
                      _customerPhoneController.text = cust.phone;
                    }),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: selected ? c.udhaar : c.borderStrong,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        cust.hasDue
                            ? '${cust.name} (${Product.formatRupees(cust.totalDue)})'
                            : cust.name,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: selected
                              ? AppColors.onAccent(c.udhaar)
                              : c.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _customerNameController,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) {
            if (_selectedCustomerId.isNotEmpty) {
              setState(() => _selectedCustomerId = '');
            }
          },
          decoration: const InputDecoration(
            labelText: 'Customer name *',
            hintText: 'e.g. Ramesh Kumar',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _customerPhoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone number (optional)',
            prefixText: '+91 ',
          ),
        ),
      ],
    );
  }
}

class _TotalHeroCard extends StatelessWidget {
  const _TotalHeroCard({
    required this.total,
    required this.itemCount,
    required this.discountTotal,
  });

  final double total;
  final int itemCount;
  final double discountTotal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: c.stage,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: DotGridPainter(
                  dotColor: c.textPrimary.withValues(
                    alpha: isDark ? 0.09 : 0.07,
                  ),
                  spacing: 12,
                  radius: 0.85,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PAYABLE AMOUNT',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textTertiary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$itemCount ${itemCount == 1 ? 'item' : 'items'}'
                      '${discountTotal > 0.001 ? ' · Saved ${Product.formatRupees(discountTotal)}' : ''}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: discountTotal > 0.001 ? c.cash : c.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  Product.formatRupees(total),
                  style: context.textTheme.headlineMedium?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    fontFeatures: const [FontFeature.tabularFigures()],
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

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final PaymentMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = switch (mode) {
      PaymentMode.cash => c.cash,
      PaymentMode.upi => c.upi,
      PaymentMode.split => c.primary,
      PaymentMode.udhaar => c.udhaar,
    };

    return Material(
      color: selected ? accent : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? accent : c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          alignment: Alignment.center,
          child: Text(
            mode.label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected
                  ? (accent == c.primary
                        ? c.onPrimary
                        : AppColors.onAccent(accent))
                  : c.textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
