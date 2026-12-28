import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

/// Opens a modal bottom sheet to create a customer (with optional phone and
/// optional opening udhaar balance).
Future<Customer?> showAddCustomerSheet(BuildContext context) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => BlocProvider.value(
      value: context.read<UdhaarBloc>(),
      child: const _AddCustomerSheetBody(),
    ),
  );
}

class _AddCustomerSheetBody extends StatefulWidget {
  const _AddCustomerSheetBody();

  @override
  State<_AddCustomerSheetBody> createState() => _AddCustomerSheetBodyState();
}

class _AddCustomerSheetBodyState extends State<_AddCustomerSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _openingDueController = TextEditingController();
  final _noteController = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _openingDueController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final rawPhone = Customer.normalizePhone(_phoneController.text);
    final existing = context.read<UdhaarBloc>().state.customers;
    for (final c in existing) {
      if (c.phone.isNotEmpty && Customer.normalizePhone(c.phone) == rawPhone) {
        showAppSnackBar(
          context,
          '${c.name} already uses this phone number',
          type: SnackBarType.failure,
        );
        return;
      }
    }

    final openingDue = double.tryParse(_openingDueController.text.trim()) ?? 0;
    _submitted = true;
    context.read<UdhaarBloc>().add(
      SaveCustomerRequested(
        customer: Customer(
          name: _nameController.text.trim(),
          phone: rawPhone,
          note: _noteController.text.trim(),
        ),
        openingDue: openingDue,
        openingNote: _noteController.text.trim().isEmpty
            ? 'Opening udhaar'
            : _noteController.text.trim(),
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
        if (state.status == UdhaarStatus.saved &&
            state.lastSavedCustomer != null) {
          _submitted = false;
          Navigator.of(context).pop(state.lastSavedCustomer);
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
                      'Add customer',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Phone number is required so each customer keeps a single udhaar ledger with no duplicates.',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Customer name *',
                      controller: _nameController,
                      hint: 'e.g. Ramesh Kumar',
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          Validators.requiredField(v, 'Enter customer name'),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Phone number *',
                      controller: _phoneController,
                      hint: '98765 43210',
                      prefixText: '+91  ',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: (v) => Customer.isValidPhone(v ?? '')
                          ? null
                          : 'Enter a valid 10-digit phone number',
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Opening udhaar (optional)',
                      controller: _openingDueController,
                      hint: '0',
                      prefixText: '₹ ',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final raw = (v ?? '').trim();
                        if (raw.isEmpty) return null;
                        final val = double.tryParse(raw);
                        if (val == null || val < 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: 'Note (optional)',
                      controller: _noteController,
                      hint: 'e.g. Lives near temple',
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: 16),
                    AuthPrimaryButton(
                      label: 'Save customer',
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
