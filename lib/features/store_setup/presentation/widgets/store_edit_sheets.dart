import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';

import '../../domain/entities/store_profile.dart';
import 'store_receipt_preview.dart';

/// Shared sharp sheet container lifting cleanly above the software keyboard.
class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
            border: Border(top: BorderSide(color: c.borderStrong, width: 1)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: context.textTheme.titleMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: c.textSecondary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable single-field bottom sheet for editing store text details.
Future<String?> showStoreTextFieldSheet(
  BuildContext context, {
  required String title,
  required String label,
  required String initialValue,
  String? hint,
  String? prefixText,
  int maxLines = 1,
  TextInputType? keyboardType,
  TextCapitalization textCapitalization = TextCapitalization.none,
  FormFieldValidator<String>? validator,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => _TextFieldSheetBody(
      title: title,
      label: label,
      initialValue: initialValue,
      hint: hint,
      prefixText: prefixText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      validator: validator,
    ),
  );
}

class _TextFieldSheetBody extends StatefulWidget {
  const _TextFieldSheetBody({
    required this.title,
    required this.label,
    required this.initialValue,
    this.hint,
    this.prefixText,
    this.maxLines = 1,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
  });

  final String title;
  final String label;
  final String initialValue;
  final String? hint;
  final String? prefixText;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final FormFieldValidator<String>? validator;

  @override
  State<_TextFieldSheetBody> createState() => _TextFieldSheetBodyState();
}

class _TextFieldSheetBodyState extends State<_TextFieldSheetBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return _SheetScaffold(
      title: widget.title,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: widget.label,
              hint: widget.hint,
              prefixText: widget.prefixText,
              maxLines: widget.maxLines,
              controller: _controller,
              keyboardType: widget.keyboardType,
              textCapitalization: widget.textCapitalization,
              textInputAction: widget.maxLines == 1
                  ? TextInputAction.done
                  : TextInputAction.newline,
              validator: widget.validator,
              onSubmitted: widget.maxLines == 1 ? (_) => _save() : null,
            ),
            const SizedBox(height: 18),
            AuthPrimaryButton(
              label: 'Save',
              onPressed: _save,
              trailingIcon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

/// Combined bottom sheet for editing UPI ID (VPA) and display name together.
Future<({String upiId, String displayName})?> showStoreUpiSheet(
  BuildContext context, {
  required String initialUpiId,
  required String initialDisplayName,
  required String storeNameFallback,
}) {
  return showModalBottomSheet<({String upiId, String displayName})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => _UpiSheetBody(
      initialUpiId: initialUpiId,
      initialDisplayName: initialDisplayName,
      storeNameFallback: storeNameFallback,
    ),
  );
}

class _UpiSheetBody extends StatefulWidget {
  const _UpiSheetBody({
    required this.initialUpiId,
    required this.initialDisplayName,
    required this.storeNameFallback,
  });

  final String initialUpiId;
  final String initialDisplayName;
  final String storeNameFallback;

  @override
  State<_UpiSheetBody> createState() => _UpiSheetBodyState();
}

class _UpiSheetBodyState extends State<_UpiSheetBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _upiController;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _upiController = TextEditingController(text: widget.initialUpiId);
    _nameController = TextEditingController(text: widget.initialDisplayName);
  }

  @override
  void dispose() {
    _upiController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop((
      upiId: _upiController.text.trim(),
      displayName: _nameController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return _SheetScaffold(
      title: 'UPI payment details',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'UPI ID (VPA)',
              hint: 'yourshop@upi',
              controller: _upiController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.upiIdOptional,
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'Display name',
              hint: widget.storeNameFallback.trim().isEmpty
                  ? 'Name shown in UPI apps'
                  : widget.storeNameFallback.trim(),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 10),
            Text(
              'Stored locally so dynamic bill QR codes work even offline.',
              style: context.textTheme.labelSmall?.copyWith(
                color: c.textTertiary,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 18),
            AuthPrimaryButton(
              label: 'Save UPI details',
              onPressed: _save,
              trailingIcon: Icons.check_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

/// Sharp single-select sheet for choosing the business type.
Future<BusinessType?> showBusinessTypeSheet(
  BuildContext context, {
  required BusinessType selected,
}) {
  return showModalBottomSheet<BusinessType>(
    context: context,
    backgroundColor: context.colors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) {
      final c = sheetContext.colors;

      return _SheetScaffold(
        title: 'Business type',
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: c.border, width: 1),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < BusinessType.values.length; i++) ...[
                if (i > 0) Divider(height: 1, color: c.border),
                Builder(
                  builder: (_) {
                    final type = BusinessType.values[i];
                    final isSelected = type == selected;
                    return InkWell(
                      onTap: () => Navigator.of(sheetContext).pop(type),
                      child: Container(
                        color: isSelected ? c.surfaceMuted : c.surface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                type.label,
                                style: sheetContext.textTheme.bodyMedium
                                    ?.copyWith(
                                      color: c.textPrimary,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      fontSize: 14,
                                    ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: c.primary,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Modal preview displaying the live thermal receipt.
Future<void> showReceiptPreviewSheet(
  BuildContext context, {
  required StoreProfile profile,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) {
      return _SheetScaffold(
        title: 'Receipt preview',
        child: SingleChildScrollView(
          child: StoreReceiptPreview(profile: profile),
        ),
      );
    },
  );
}
