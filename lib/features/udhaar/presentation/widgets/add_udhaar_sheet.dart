import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

/// Opens a modal bottom sheet to manually add udhaar without creating a bill.
Future<void> showAddUdhaarSheet(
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
      child: _AddUdhaarSheetBody(customer: customer),
    ),
  );
}

class _AddUdhaarSheetBody extends StatefulWidget {
  const _AddUdhaarSheetBody({required this.customer});

  final Customer customer;

  @override
  State<_AddUdhaarSheetBody> createState() => _AddUdhaarSheetBodyState();
}

class _AddUdhaarSheetBodyState extends State<_AddUdhaarSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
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
        type: UdhaarEntryType.manualCredit,
        amount: amount,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<UdhaarBloc, UdhaarState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == UdhaarStatus.saved) {
          _submitted = false;
          Navigator.of(context).pop();
          showAppSnackBar(context, state.lastMessage ?? 'Udhaar added');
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
                      'Add udhaar',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Add a pending amount to ${widget.customer.name}\'s balance without creating a bill.',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Amount *',
                      controller: _amountController,
                      hint: '0',
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim());
                        if (val == null || val <= 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Note (optional)',
                      controller: _noteController,
                      hint: 'e.g. Old balance / milk & bread',
                      textCapitalization: TextCapitalization.sentences,
                    ),
                    const SizedBox(height: 16),
                    AuthPrimaryButton(
                      label: 'Add to udhaar',
                      isLoading: state.isSaving,
                      trailingIcon: Icons.add_rounded,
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
