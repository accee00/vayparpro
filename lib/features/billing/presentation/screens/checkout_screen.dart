import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_cash_panel.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_primitives.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_split_panel.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_udhaar_panel.dart';
import 'package:vayparpro/features/billing/presentation/widgets/checkout_upi_qr_panel.dart';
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

    final cleanPhone = Customer.normalizePhone(_customerPhoneController.text);
    final cleanName = _customerNameController.text.trim();
    Customer? matchedByPhone;
    if (udhaar > 0) {
      if (!Customer.isValidPhone(cleanPhone)) {
        showAppSnackBar(
          context,
          'Select or add a customer to record Udhaar',
          type: SnackBarType.failure,
        );
        return;
      }
      final customers = context.read<UdhaarBloc>().state.customers;
      for (final cust in customers) {
        if (Customer.normalizePhone(cust.phone) == cleanPhone) {
          matchedByPhone = cust;
          break;
        }
      }
      if (cleanName.isEmpty && matchedByPhone == null) {
        showAppSnackBar(
          context,
          'Enter customer name to record Udhaar balance',
          type: SnackBarType.failure,
        );
        return;
      }
    }

    final resolvedCustomerId = matchedByPhone?.id ?? _selectedCustomerId;
    final resolvedName = matchedByPhone?.name ?? cleanName;
    final resolvedPhone = udhaar > 0
        ? cleanPhone
        : _customerPhoneController.text.trim();

    final billingBloc = context.read<BillingBloc>();
    if (resolvedName != billState.customerName ||
        resolvedPhone != billState.customerPhone) {
      billingBloc.add(
        UpdateCartCustomer(name: resolvedName, phone: resolvedPhone),
      );
    }

    final storeProfile =
        context.read<StoreBloc>().state.profile ?? const StoreProfile();
    final productsById = {
      for (final p in context.read<ProductBloc>().state.products) p.id: p,
    };

    _submitted = true;
    billingBloc.add(
      CompleteBillRequested(
        storeProfile: storeProfile,
        productsById: productsById,
        paymentMode: _mode,
        cashAmount: cash,
        upiAmount: upi,
        udhaarAmount: udhaar,
        upiConfirmed: upi > 0 ? _upiConfirmed : false,
        customerId: resolvedCustomerId,
        customerName: resolvedName,
        customerPhone: resolvedPhone,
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
        final (_, upiAmt, udhaarAmt) = _splitFor(total);
        final tendered = _parse(_cashTenderedController);
        final changeDue = tendered > total ? tendered - total : 0.0;
        final hasUpiId = storeProfile.upiId.trim().isNotEmpty;

        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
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
                          CheckoutTotalHeroCard(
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
                                  child: CheckoutModeButton(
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
                            CheckoutCashPanel(
                              controller: _cashTenderedController,
                              total: total,
                              changeDue: changeDue,
                              onChanged: () => setState(() {}),
                              onPresetSelected: (amt) => setState(
                                () => _cashTenderedController.text =
                                    Product.formatQuantity(amt),
                              ),
                            ),
                          if (_mode == PaymentMode.split)
                            CheckoutSplitPanel(
                              cashController: _splitCashController,
                              upiController: _splitUpiController,
                              udhaarAmount: udhaarAmt,
                              onCashChanged: () => setState(() {}),
                              onUpiChanged: () =>
                                  setState(() => _upiConfirmed = false),
                            ),
                          if ((_mode == PaymentMode.upi ||
                              (_mode == PaymentMode.split && upiAmt > 0))) ...[
                            const SizedBox(height: 12),
                            CheckoutUpiQrPanel(
                              profile: storeProfile,
                              hasUpiId: hasUpiId,
                              useStaticQr: _useStaticQr,
                              qrAmount: _useStaticQr ? null : upiAmt,
                              upiConfirmed: _upiConfirmed,
                              onToggleStaticQr: () =>
                                  setState(() => _useStaticQr = !_useStaticQr),
                              onConfirmedChanged: (v) =>
                                  setState(() => _upiConfirmed = v),
                            ),
                          ],
                          if (_mode == PaymentMode.udhaar || udhaarAmt > 0) ...[
                            const SizedBox(height: 12),
                            CheckoutUdhaarPanel(
                              amount: udhaarAmt,
                              selectedCustomerId: _selectedCustomerId,
                              onCustomerChanged: (customer) => setState(() {
                                _selectedCustomerId = customer.id;
                                _customerNameController.text = customer.name;
                                _customerPhoneController.text = customer.phone;
                              }),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: c.bg,
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: SafeArea(
                        top: false,
                        left: false,
                        right: false,
                        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: AuthPrimaryButton(
                          label:
                              'Complete bill · ${Product.formatRupees(total)}',
                          isLoading: billState.isSaving,
                          trailingIcon: Icons.check_rounded,
                          onPressed: () => _completeBill(billState),
                        ),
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
}
