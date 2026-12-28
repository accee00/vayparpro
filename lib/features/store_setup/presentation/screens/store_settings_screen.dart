import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/di/init_di.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/services/printer/printer_device.dart';
import 'package:vayparpro/core/services/printer/printer_settings_sheet.dart';
import 'package:vayparpro/core/services/printer/thermal_printer_service.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/core/widgets/app_confirm_dialog.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';

import '../../domain/entities/store_profile.dart';
import '../bloc/store_setup_bloc.dart';
import '../widgets/store_edit_sheets.dart';
import '../widgets/store_identity_card.dart';
import '../widgets/store_receipt_preview.dart';

/// Profile-style Store Settings screen for quick single-field edits.
/// Bold Mono-Vivid identity card on top, compact tap-to-edit rows below,
/// and a Preview action opening the live thermal receipt.
class StoreSettingsScreen extends StatefulWidget {
  const StoreSettingsScreen({
    super.key,
    this.initialProfile = const StoreProfile(),
    this.onSave,
  });

  final StoreProfile initialProfile;
  final ValueChanged<StoreProfile>? onSave;

  @override
  State<StoreSettingsScreen> createState() => _StoreSettingsScreenState();
}

class _StoreSettingsScreenState extends State<StoreSettingsScreen> {
  static const double _tabletBreakpoint = 840;
  static const double _mobileMaxWidth = 480;
  static const int _totalEssential = 3;

  late StoreProfile _profile;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
  }

  int get _completedEssential {
    int count = 0;
    if (_profile.storeName.trim().isNotEmpty) count++;
    if (_profile.phone.trim().isNotEmpty) count++;
    if (_profile.address.trim().isNotEmpty) count++;
    return count;
  }

  Future<void> _editStoreName() async {
    final value = await showStoreTextFieldSheet(
      context,
      title: 'Store name',
      label: 'Store name',
      initialValue: _profile.storeName,
      hint: 'e.g. Sharma General Store',
      textCapitalization: TextCapitalization.words,
      validator: (v) => Validators.requiredField(v, 'Enter your store name'),
    );
    if (value != null) {
      setState(() => _profile = _profile.copyWith(storeName: value));
    }
  }

  Future<void> _editBusinessType() async {
    final picked = await showBusinessTypeSheet(
      context,
      selected: _profile.businessType,
    );
    if (picked != null) {
      setState(() => _profile = _profile.copyWith(businessType: picked));
    }
  }

  Future<void> _editPhone() async {
    final value = await showStoreTextFieldSheet(
      context,
      title: 'Phone number',
      label: 'Contact number',
      initialValue: _profile.phone,
      hint: '98765 43210',
      prefixText: '+91  ',
      keyboardType: TextInputType.phone,
      validator: Validators.phoneNumber,
    );
    if (value != null) {
      setState(() => _profile = _profile.copyWith(phone: value));
    }
  }

  Future<void> _editAddress() async {
    final value = await showStoreTextFieldSheet(
      context,
      title: 'Store address',
      label: 'Address',
      initialValue: _profile.address,
      hint: 'Shop no., street, city',
      maxLines: 2,
      textCapitalization: TextCapitalization.sentences,
      validator: (v) => Validators.requiredField(v, 'Enter your store address'),
    );
    if (value != null) {
      setState(() => _profile = _profile.copyWith(address: value));
    }
  }

  Future<void> _editGstin() async {
    final value = await showStoreTextFieldSheet(
      context,
      title: 'GSTIN',
      label: 'GSTIN (optional)',
      initialValue: _profile.gstin,
      hint: '15-character GST number',
      textCapitalization: TextCapitalization.characters,
      validator: Validators.gstinOptional,
    );
    if (value != null) {
      setState(() => _profile = _profile.copyWith(gstin: value.toUpperCase()));
    }
  }

  Future<void> _editUpi() async {
    final result = await showStoreUpiSheet(
      context,
      initialUpiId: _profile.upiId,
      initialDisplayName: _profile.upiDisplayName,
      storeNameFallback: _profile.storeName,
    );
    if (result != null) {
      setState(
        () => _profile = _profile.copyWith(
          upiId: result.upiId,
          upiDisplayName: result.displayName,
        ),
      );
    }
  }

  Future<void> _editFooter() async {
    final value = await showStoreTextFieldSheet(
      context,
      title: 'Receipt note',
      label: 'Footer message',
      initialValue: _profile.receiptFooter,
      hint: 'Thank you for shopping with us!',
      textCapitalization: TextCapitalization.sentences,
    );
    if (value != null) {
      setState(() => _profile = _profile.copyWith(receiptFooter: value));
    }
  }

  void _openPreview() {
    showReceiptPreviewSheet(context, profile: _profile);
  }

  Future<void> _confirmSignOut() async {
    final shouldLogout = await showAppConfirmDialog(
      context,
      icon: Icons.logout_rounded,
      title: 'Sign out?',
      message: 'You will need to sign in again to access your store.',
      confirmLabel: 'Sign out',
      isDestructive: true,
    );
    if (shouldLogout && mounted) {
      context.read<AuthBloc>().add(const AuthLogOutRequested());
    }
  }

  Future<void> _saveAndContinue() async {
    // Guide directly to the first missing essential detail instead of dead errors.
    if (_profile.storeName.trim().isEmpty) {
      await _editStoreName();
      return;
    }
    if (_profile.phone.trim().isEmpty) {
      await _editPhone();
      return;
    }
    if (_profile.address.trim().isEmpty) {
      await _editAddress();
      return;
    }
    if (widget.onSave != null) {
      widget.onSave!(_profile);
      return;
    }
    _submitted = true;
    context.read<StoreBloc>().add(UpdateStoreProfile(_profile));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<StoreBloc, StoreSetupState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
      listener: (context, state) {
        if (!_submitted) return;
        if (state.status == StoreSetupStatus.success) {
          _submitted = false;
          showAppSnackBar(context, 'Store settings saved');
        } else if (state.status == StoreSetupStatus.failure &&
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
        final isLoading = state.isLoading;

        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= _tabletBreakpoint;
                final maxWidth = isWide ? 940.0 : _mobileMaxWidth;

                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Column(
                      children: [
                        _buildTopBar(context, showPreviewAction: !isWide),
                        Expanded(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            child: isWide
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _buildProfileBody(context),
                                      ),
                                      const SizedBox(width: 28),
                                      SizedBox(
                                        width: 340,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'LIVE RECEIPT PREVIEW',
                                              style: context
                                                  .textTheme
                                                  .labelSmall
                                                  ?.copyWith(
                                                    color: c.textTertiary,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: 0.8,
                                                    fontSize: 10.5,
                                                  ),
                                            ),
                                            const SizedBox(height: 10),
                                            StoreReceiptPreview(
                                              profile: _profile,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                : _buildProfileBody(context),
                          ),
                        ),
                        _buildBottomBar(context, isLoading: isLoading),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, {required bool showPreviewAction}) {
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
                side: BorderSide(color: c.borderStrong, width: 1),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Store settings',
              style: context.textTheme.titleLarge?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: -0.6,
              ),
            ),
          ),
          if (showPreviewAction)
            OutlinedButton.icon(
              onPressed: _openPreview,
              icon: const Icon(Icons.receipt_long_outlined, size: 15),
              label: const Text('Preview'),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong, width: 1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: context.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileBody(BuildContext context) {
    final c = context.colors;
    final hasName = _profile.storeName.trim().isNotEmpty;
    final hasPhone = _profile.phone.trim().isNotEmpty;
    final hasAddress = _profile.address.trim().isNotEmpty;
    final hasGstin = _profile.gstin.trim().isNotEmpty;
    final hasUpi = _profile.upiId.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StoreIdentityCard(
          profile: _profile,
          completedCount: _completedEssential,
          totalRequired: _totalEssential,
          onEditNameTap: _editStoreName,
        ),
        const SizedBox(height: 18),
        const _SectionLabel('BUSINESS DETAILS'),
        const SizedBox(height: 7),
        _GroupCard(
          children: [
            _ProfileRow(
              icon: Icons.storefront_outlined,
              label: 'Store name',
              value: hasName ? _profile.storeName.trim() : 'Tap to add',
              isPlaceholder: !hasName,
              accentColor: hasName ? c.cash : null,
              onTap: _editStoreName,
            ),
            Divider(height: 1, color: c.border),
            _ProfileRow(
              icon: Icons.category_outlined,
              label: 'Business type',
              value: _profile.businessType.label,
              onTap: _editBusinessType,
            ),
            Divider(height: 1, color: c.border),
            _ProfileRow(
              icon: Icons.call_outlined,
              label: 'Phone number',
              value: hasPhone ? '+91 ${_profile.phone.trim()}' : 'Tap to add',
              isPlaceholder: !hasPhone,
              accentColor: hasPhone ? c.cash : null,
              onTap: _editPhone,
            ),
            Divider(height: 1, color: c.border),
            _ProfileRow(
              icon: Icons.location_on_outlined,
              label: 'Address',
              value: hasAddress ? _profile.address.trim() : 'Tap to add',
              isPlaceholder: !hasAddress,
              accentColor: hasAddress ? c.cash : null,
              onTap: _editAddress,
            ),
            Divider(height: 1, color: c.border),
            _ProfileRow(
              icon: Icons.badge_outlined,
              label: 'GSTIN',
              value: hasGstin ? _profile.gstin.trim() : 'Optional',
              isPlaceholder: !hasGstin,
              onTap: _editGstin,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _SectionLabel('PAYMENTS & RECEIPTS'),
        const SizedBox(height: 7),
        _GroupCard(
          children: [
            _ProfileRow(
              icon: Icons.qr_code_2_rounded,
              label: 'UPI ID (VPA)',
              value: hasUpi ? _profile.upiId.trim() : 'Tap to add',
              isPlaceholder: !hasUpi,
              accentColor: hasUpi ? c.upi : null,
              onTap: _editUpi,
            ),
            Divider(height: 1, color: c.border),
            _ProfileRow(
              icon: Icons.short_text_rounded,
              label: 'Receipt note',
              value: _profile.receiptFooter.trim().isEmpty
                  ? 'Optional'
                  : _profile.receiptFooter.trim(),
              isPlaceholder: _profile.receiptFooter.trim().isEmpty,
              onTap: _editFooter,
            ),
            Divider(height: 1, color: c.border),
            _ToggleRow(
              icon: Icons.image_outlined,
              label: 'Show logo on bills',
              value: _profile.showLogoOnReceipt,
              onChanged: (v) => setState(
                () => _profile = _profile.copyWith(showLogoOnReceipt: v),
              ),
            ),
            Divider(height: 1, color: c.border),
            _ToggleRow(
              icon: Icons.qr_code_scanner_rounded,
              label: 'UPI QR on bills',
              value: _profile.includeUpiOnReceipt,
              onChanged: (v) => setState(
                () => _profile = _profile.copyWith(includeUpiOnReceipt: v),
              ),
            ),
            Divider(height: 1, color: c.border),
            ValueListenableBuilder<PrinterDevice?>(
              valueListenable: sl<ThermalPrinterService>().connectedDevice,
              builder: (context, device, _) {
                return _ProfileRow(
                  icon: Icons.print_outlined,
                  label: 'Thermal printer',
                  value: device != null ? device.displayName : 'Not connected',
                  isPlaceholder: device == null,
                  accentColor: device != null ? c.cash : null,
                  onTap: () => showPrinterSettingsSheet(
                    context,
                    storeName: _profile.storeName,
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _SectionLabel('ACCOUNT'),
        const SizedBox(height: 7),
        _GroupCard(
          children: [
            _ProfileRow(
              icon: Icons.logout_rounded,
              label: 'Sign out',
              value: '',
              accentColor: c.error,
              onTap: _confirmSignOut,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, {required bool isLoading}) {
    final c = context.colors;
    final isReady = _completedEssential >= _totalEssential;
    final label = 'Save changes';

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: AuthPrimaryButton(
          label: label,
          onPressed: _saveAndContinue,
          isLoading: isLoading,
          trailingIcon: isReady
              ? Icons.check_rounded
              : Icons.arrow_forward_rounded,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text,
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colors.textTertiary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.isPlaceholder = false,
    this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isPlaceholder;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tileColor = accentColor != null
        ? accentColor!.withValues(alpha: 0.14)
        : c.surfaceMuted;
    final iconColor = accentColor ?? c.textSecondary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 16, color: iconColor),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: context.textTheme.bodySmall?.copyWith(
                  color: isPlaceholder ? c.textTertiary : c.textSecondary,
                  fontWeight: isPlaceholder ? FontWeight.w500 : FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, size: 17, color: c.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 8, 5),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 16, color: c.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
