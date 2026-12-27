import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

/// Opens a modal bottom sheet to record a full or partial Cash/UPI repayment
/// against a customer's running udhaar balance.
Future<void> showRecordPaymentSheet(
  BuildContext context, {
  required Customer customer,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => BlocProvider.value(
      value: context.read<UdhaarBloc>(),
      child: _RecordPaymentSheetBody(customer: customer),
    ),
  );
}

class _RecordPaymentSheetBody extends StatefulWidget {
  const _RecordPaymentSheetBody({required this.customer});

  final Customer customer;

  @override
  State<_RecordPaymentSheetBody> createState() =>
      _RecordPaymentSheetBodyState();
}

class _RecordPaymentSheetBodyState extends State<_RecordPaymentSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  UdhaarPaymentMode _mode = UdhaarPaymentMode.cash;
  bool _submitted = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setAmount(double value) {
    final capped = value.clamp(0, widget.customer.totalDue).toDouble();
    _amountController.text = Product.formatQuantity(capped);
    setState(() {});
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      showAppSnackBar(
        context,
        'Enter an amount greater than ₹0',
        type: SnackBarType.failure,
      );
      return;
    }

    _submitted = true;
    context.read<UdhaarBloc>().add(
      RecordUdhaarEntryRequested(
        customer: widget.customer,
        type: UdhaarEntryType.payment,
        amount: amount,
        paymentMode: _mode,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final due = widget.customer.totalDue;

    return BlocConsumer<UdhaarBloc, UdhaarState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == UdhaarStatus.saved) {
          _submitted = false;
          Navigator.of(context).pop();
          showAppSnackBar(context, state.lastMessage ?? 'Payment recorded');
        } else if (state.status == UdhaarStatus.failure &&
            state.errorMessage != null) {
          _submitted = false;
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, state) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.viewInsetsOf(context).bottom + 16,
            ),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: c.borderStrong,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Record payment',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${widget.customer.name} · Pending ${Product.formatRupees(due)}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Amount received *',
                      controller: _amountController,
                      hint: '0',
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        final raw = (v ?? '').trim();
                        final val = double.tryParse(raw);
                        if (val == null || val <= 0) {
                          return 'Enter a valid amount';
                        }
                        if (val > due + 0.001) {
                          return 'Cannot exceed ${Product.formatRupees(due)}';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _QuickChip(
                          label: 'Full (${Product.formatRupees(due)})',
                          onTap: () => _setAmount(due),
                        ),
                        for (final preset in const [100.0, 500.0, 1000.0])
                          if (preset < due)
                            _QuickChip(
                              label: Product.formatRupees(preset),
                              onTap: () => _setAmount(preset),
                            ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeButton(
                            label: 'Cash',
                            selected: _mode == UdhaarPaymentMode.cash,
                            accent: c.cash,
                            onTap: () =>
                                setState(() => _mode = UdhaarPaymentMode.cash),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ModeButton(
                            label: 'UPI',
                            selected: _mode == UdhaarPaymentMode.upi,
                            accent: c.upi,
                            onTap: () =>
                                setState(() => _mode = UdhaarPaymentMode.upi),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Note (optional)',
                      controller: _noteController,
                      hint: 'e.g. Paid by son',
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    AuthPrimaryButton(
                      label: 'Save payment',
                      isLoading: state.isSaving,
                      trailingIcon: Icons.check_rounded,
                      onPressed: _submit,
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
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.stage,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? accent : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? accent : c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: context.textTheme.labelMedium?.copyWith(
              color: selected ? AppColors.onAccent(accent) : c.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
