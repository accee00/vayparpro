import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/auth/presentation/widgets/brand_mark.dart';
import 'package:vayparpro/features/auth/presentation/widgets/dot_grid_painter.dart';

import '../../domain/models/store_profile.dart';
import '../widgets/store_currency_sheet.dart';
import '../widgets/store_receipt_preview.dart';
import '../widgets/store_setup_stage.dart';

/// Studio-styled 3-step first-time Store Setup matching Onboarding & Auth.
/// Returning owners edit individual fields via [StoreSettingsScreen].
class StoreSetupScreen extends StatefulWidget {
  const StoreSetupScreen({
    super.key,
    this.initialProfile = const StoreProfile(),
    this.onComplete,
  });

  final StoreProfile initialProfile;
  final ValueChanged<StoreProfile>? onComplete;

  @override
  State<StoreSetupScreen> createState() => _StoreSetupScreenState();
}

class _StoreSetupScreenState extends State<StoreSetupScreen> {
  static const int _stepCount = 3;
  static const double _tabletBreakpoint = 840;
  static const double _mobileMaxWidth = 460;

  final _shopFormKey = GlobalKey<FormState>();
  final _paymentFormKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _upiIdController;
  late final TextEditingController _upiNameController;

  late StoreProfile _profile;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _nameController = TextEditingController(text: _profile.storeName);
    _phoneController = TextEditingController(text: _profile.phone);
    _addressController = TextEditingController(text: _profile.address);
    _upiIdController = TextEditingController(text: _profile.upiId);
    _upiNameController = TextEditingController(text: _profile.upiDisplayName);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _upiIdController.dispose();
    _upiNameController.dispose();
    super.dispose();
  }

  Color _accentForStep(BuildContext context, int step) {
    return switch (step) {
      0 => context.colors.cash,
      1 => context.colors.upi,
      _ => context.colors.ochre,
    };
  }

  void _syncProfile() {
    setState(() {
      _profile = _profile.copyWith(
        storeName: _nameController.text,
        phone: _phoneController.text,
        address: _addressController.text,
        upiId: _upiIdController.text,
        upiDisplayName: _upiNameController.text,
      );
    });
  }

  void _goToStep(int next) {
    FocusScope.of(context).unfocus();
    setState(() => _step = next.clamp(0, _stepCount - 1));
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onContinue() {
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      if (!(_shopFormKey.currentState?.validate() ?? false)) return;
      _syncProfile();
      _goToStep(1);
    } else if (_step == 1) {
      if (!(_paymentFormKey.currentState?.validate() ?? false)) return;
      _syncProfile();
      _goToStep(2);
    } else {
      _finish();
    }
  }

  void _onSkipPayments() {
    _syncProfile();
    _goToStep(2);
  }

  void _finish() {
    _syncProfile();
    if (widget.onComplete != null) {
      widget.onComplete!(_profile);
      return;
    }
    // TODO(store-setup): persist StoreProfile to local cache & Firestore.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Store setup complete'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _toggleLogo() {
    // TODO(store-setup): integrate image picker & Firebase Storage upload.
    setState(() => _profile = _profile.copyWith(hasLogo: !_profile.hasLogo));
  }

  void _selectBusinessType(String type) {
    FocusScope.of(context).unfocus();
    setState(() => _profile = _profile.copyWith(businessType: type));
  }

  Future<void> _pickCurrency() async {
    FocusScope.of(context).unfocus();
    final picked = await showStoreCurrencySheet(
      context,
      selected: _profile.currency,
    );
    if (picked != null) {
      setState(() => _profile = _profile.copyWith(currency: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeAccent = _accentForStep(context, _step);

    return Scaffold(
      backgroundColor: context.colors.stage,
      body: StoreSetupStage(
        accentColor: activeAccent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= _tabletBreakpoint;
            final maxWidth = isWide ? 940.0 : _mobileMaxWidth;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopBar(context, activeAccent: activeAccent),
                    _buildProgressRail(context, activeAccent: activeAccent),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          isWide ? 24 : 16,
                          12,
                          isWide ? 24 : 16,
                          24,
                        ),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildStepSwitcher(
                                      context,
                                      activeAccent: activeAccent,
                                      showReceiptInline: false,
                                    ),
                                  ),
                                  const SizedBox(width: 28),
                                  SizedBox(
                                    width: 356,
                                    child: PreviewShowcaseFrame(
                                      label: 'LIVE PREVIEW',
                                      accentColor: activeAccent,
                                      child: StoreReceiptPreview(
                                        profile: _profile,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : _buildStepSwitcher(
                                context,
                                activeAccent: activeAccent,
                                showReceiptInline: true,
                              ),
                      ),
                    ),
                    _buildBottomDock(context, isWide: isWide),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, {required Color activeAccent}) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: SizedBox(
        height: 36,
        child: Row(
          children: [
            const SizedBox(height: 28, child: BrandMark()),
            const Spacer(),
            if (_step == 1)
              OutlinedButton(
                onPressed: _onSkipPayments,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textSecondary,
                  backgroundColor: c.surface.withValues(alpha: 0.72),
                  side: BorderSide(color: c.borderStrong, width: 1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: Text(
                  'Skip',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: c.surface.withValues(alpha: 0.7),
                  border: Border.all(color: c.border, width: 1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: activeAccent,
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_step + 1} / $_stepCount',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressRail(
    BuildContext context, {
    required Color activeAccent,
  }) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Row(
        children: List.generate(_stepCount, (index) {
          final isCurrent = index == _step;
          final isPast = index < _step;

          return Expanded(
            child: GestureDetector(
              onTap: isPast ? () => _goToStep(index) : null,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  height: 2.5,
                  margin: EdgeInsets.only(
                    right: index < _stepCount - 1 ? 6 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? activeAccent
                        : (isPast
                              ? c.textPrimary.withValues(alpha: 0.45)
                              : c.borderStrong),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepSwitcher(
    BuildContext context, {
    required Color activeAccent,
    required bool showReceiptInline,
  }) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: switch (_step) {
        0 => KeyedSubtree(
          key: const ValueKey('setup-shop'),
          child: _buildShopStep(context, activeAccent: activeAccent),
        ),
        1 => KeyedSubtree(
          key: const ValueKey('setup-payments'),
          child: _buildPaymentsStep(context, activeAccent: activeAccent),
        ),
        _ => KeyedSubtree(
          key: const ValueKey('setup-preview'),
          child: _buildPreviewStep(
            context,
            activeAccent: activeAccent,
            showReceiptInline: showReceiptInline,
          ),
        ),
      },
    );
  }

  Widget _buildShopStep(BuildContext context, {required Color activeAccent}) {
    final c = context.colors;

    return SetupStudioCard(
      accentColor: activeAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetupStepHeader(
            indexLabel: '01 · Shop details',
            title: 'Your shop',
            subtitle: 'Basic details printed on every bill.',
            accentColor: activeAccent,
          ),
          const SizedBox(height: 18),
          _StoreIdentityStrip(
            profile: _profile,
            accentColor: activeAccent,
            onLogoTap: _toggleLogo,
          ),
          const SizedBox(height: 18),
          Form(
            key: _shopFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Store name',
                  hint: 'Sharma General Store',
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      Validators.requiredField(v, 'Enter your store name'),
                  onChanged: (_) => _syncProfile(),
                ),
                const SizedBox(height: 15),
                _BusinessTypeSelector(
                  selected: _profile.businessType,
                  accentColor: activeAccent,
                  onSelected: _selectBusinessType,
                ),
                const SizedBox(height: 15),
                AppTextField(
                  label: 'Phone number',
                  hint: '98765 43210',
                  prefixText: _profile.currency.code == 'INR' ? '+91  ' : null,
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: Validators.phoneNumber,
                  onChanged: (_) => _syncProfile(),
                ),
                const SizedBox(height: 15),
                AppTextField(
                  label: 'Address',
                  hint: 'Shop no., street, city',
                  controller: _addressController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  maxLines: 2,
                  validator: (v) =>
                      Validators.requiredField(v, 'Enter your store address'),
                  onChanged: (_) => _syncProfile(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 13.5, color: c.textTertiary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'GSTIN & receipt notes can be added later in Settings.',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textTertiary,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsStep(
    BuildContext context, {
    required Color activeAccent,
  }) {
    final c = context.colors;

    return SetupStudioCard(
      accentColor: activeAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetupStepHeader(
            indexLabel: '02 · Payments',
            title: 'Accept UPI',
            subtitle: 'Exact-amount QR codes work even offline.',
            accentColor: activeAccent,
          ),
          const SizedBox(height: 18),
          _LiveUpiPass(profile: _profile),
          const SizedBox(height: 18),
          Form(
            key: _paymentFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'UPI ID (VPA)',
                  hint: 'yourshop@upi',
                  controller: _upiIdController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.upiIdOptional,
                  onChanged: (_) => _syncProfile(),
                  labelTrailing: Text(
                    'Optional',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                AppTextField(
                  label: 'Payment display name',
                  hint: _profile.storeName.trim().isEmpty
                      ? 'Name shown in UPI app'
                      : _profile.storeName.trim(),
                  controller: _upiNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => _syncProfile(),
                ),
                const SizedBox(height: 16),
                _CompactCurrencyRow(
                  currency: _profile.currency,
                  onTap: _pickCurrency,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewStep(
    BuildContext context, {
    required Color activeAccent,
    required bool showReceiptInline,
  }) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SetupStudioCard(
          accentColor: activeAccent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SetupStepHeader(
                indexLabel: '03 · Review',
                title: 'Ready to bill',
                subtitle: 'Check your bill header before starting.',
                accentColor: activeAccent,
              ),
              const SizedBox(height: 16),
              _SetupSummaryChecklist(
                profile: _profile,
                onEditShop: () => _goToStep(0),
                onEditPayments: () => _goToStep(1),
              ),
              if (showReceiptInline) ...[
                const SizedBox(height: 16),
                PreviewShowcaseFrame(
                  label: 'BILL PREVIEW',
                  accentColor: activeAccent,
                  child: StoreReceiptPreview(profile: _profile),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.settings_outlined,
                    size: 13,
                    color: c.textTertiary,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Edit logo, GSTIN, UPI or notes anytime in Settings.',
                      textAlign: TextAlign.center,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textTertiary,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomDock(BuildContext context, {required bool isWide}) {
    final c = context.colors;
    final isLast = _step == _stepCount - 1;

    return Container(
      padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 10, isWide ? 24 : 16, 14),
      decoration: BoxDecoration(
        color: c.stage.withValues(alpha: 0.92),
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: Row(
        children: [
          if (_step > 0) ...[
            SizedBox.square(
              dimension: 50,
              child: OutlinedButton(
                onPressed: () => _goToStep(_step - 1),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  backgroundColor: c.surface,
                  side: BorderSide(color: c.borderStrong, width: 1),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: const Icon(Icons.arrow_back_rounded, size: 19),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: AuthPrimaryButton(
              label: isLast ? 'Start billing' : 'Continue',
              onPressed: _onContinue,
              trailingIcon: isLast
                  ? Icons.check_rounded
                  : Icons.arrow_forward_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

/// Light-weighted studio identity strip with tactile logo/monogram tile.
/// Keeps visual weight balanced so the bottom CTA stays the sole hero action.
class _StoreIdentityStrip extends StatelessWidget {
  const _StoreIdentityStrip({
    required this.profile,
    required this.accentColor,
    required this.onLogoTap,
  });

  final StoreProfile profile;
  final Color accentColor;
  final VoidCallback onLogoTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final isEmpty = profile.storeName.trim().isEmpty;

    return Material(
      color: c.surfaceMuted.withValues(alpha: isDark ? 0.6 : 0.8),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onLogoTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong, width: 1),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: profile.hasLogo
                          ? accentColor.withValues(alpha: 0.14)
                          : c.surface,
                      border: Border.all(
                        color: profile.hasLogo ? accentColor : c.borderStrong,
                        width: 1.2,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    alignment: Alignment.center,
                    child: profile.hasLogo
                        ? Icon(
                            Icons.storefront_rounded,
                            size: 22,
                            color: accentColor,
                          )
                        : Text(
                            profile.initials,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: profile.hasLogo ? accentColor : c.primary,
                        border: Border.all(color: c.surface, width: 1.5),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(
                        profile.hasLogo
                            ? Icons.edit_rounded
                            : Icons.photo_camera_outlined,
                        size: 10.5,
                        color: profile.hasLogo
                            ? AppColors.surfaceLight
                            : c.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEmpty ? 'Your store name' : profile.storeName.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleSmall?.copyWith(
                        color: isEmpty ? c.textTertiary : c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${profile.businessType} · ${profile.currency.code} (${profile.currency.symbol})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border.all(color: c.border, width: 1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  profile.hasLogo ? 'Change' : 'Add logo',
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Instant one-tap selector exposing all business types without a modal sheet.
class _BusinessTypeSelector extends StatelessWidget {
  const _BusinessTypeSelector({
    required this.selected,
    required this.accentColor,
    required this.onSelected,
  });

  final String selected;
  final Color accentColor;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business type',
          style: context.textTheme.labelMedium?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final type in StoreProfile.businessTypes)
              _BusinessTypeChip(
                label: type,
                isSelected: type == selected,
                accentColor: accentColor,
                onTap: () => onSelected(type),
              ),
          ],
        ),
      ],
    );
  }
}

class _BusinessTypeChip extends StatelessWidget {
  const _BusinessTypeChip({
    required this.label,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return Material(
      color: isSelected
          ? accentColor.withValues(alpha: isDark ? 0.16 : 0.1)
          : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7.5),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? accentColor : c.border,
              width: isSelected ? 1.2 : 1,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Container(
                  width: 5.5,
                  height: 5.5,
                  decoration: BoxDecoration(
                    color: accentColor,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: context.textTheme.labelMedium?.copyWith(
                  color: isSelected ? c.textPrimary : c.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Framed live UPI pass preview with realistic QR finder squares.
class _LiveUpiPass extends StatelessWidget {
  const _LiveUpiPass({required this.profile});

  final StoreProfile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final hasVpa = profile.upiId.trim().isNotEmpty;
    final name = profile.effectiveUpiName.isEmpty
        ? 'Your Store Name'
        : profile.effectiveUpiName;

    return Container(
      decoration: BoxDecoration(
        color: c.surfaceMuted.withValues(alpha: isDark ? 0.65 : 0.72),
        border: Border.all(
          color: hasVpa ? c.upi.withValues(alpha: 0.6) : c.borderStrong,
          width: 1,
        ),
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
                    alpha: isDark ? 0.06 : 0.045,
                  ),
                  spacing: 12,
                  radius: 0.75,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 2.5, color: hasVpa ? c.upi : c.borderStrong),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        border: Border.all(
                          color: hasVpa ? c.upi : c.borderStrong,
                          width: 1.2,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const SizedBox.square(
                        dimension: 54,
                        child: CustomPaint(painter: _SetupQrPainter()),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6.5,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: hasVpa
                                  ? c.upi.withValues(alpha: isDark ? 0.2 : 0.1)
                                  : c.surface,
                              border: Border.all(
                                color: hasVpa ? c.upi : c.border,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: hasVpa ? c.upi : c.textTertiary,
                                    borderRadius: BorderRadius.circular(1),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    hasVpa ? 'UPI QR READY' : 'UPI QR PREVIEW',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.textTheme.labelSmall
                                        ?.copyWith(
                                          color: hasVpa
                                              ? c.upi
                                              : c.textTertiary,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.5,
                                          fontSize: 9.2,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.titleSmall?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            hasVpa ? profile.upiId.trim() : 'yourshop@upi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: hasVpa ? c.textSecondary : c.textTertiary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Secondary currency selector strip keeping visual focus on UPI setup.
class _CompactCurrencyRow extends StatelessWidget {
  const _CompactCurrencyRow({required this.currency, required this.onTap});

  final StoreCurrency currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: c.surfaceMuted.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: c.border, width: 1),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 24,
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border.all(color: c.borderStrong, width: 1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                alignment: Alignment.center,
                child: Text(
                  currency.symbol,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Billing currency',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                currency.code,
                style: context.textTheme.labelMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.unfold_more_rounded, size: 16, color: c.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive Step 3 summary checklist giving instant jump-back editing
/// and eliminating the empty left column on tablet/wide viewports.
class _SetupSummaryChecklist extends StatelessWidget {
  const _SetupSummaryChecklist({
    required this.profile,
    required this.onEditShop,
    required this.onEditPayments,
  });

  final StoreProfile profile;
  final VoidCallback onEditShop;
  final VoidCallback onEditPayments;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasUpi = profile.upiId.trim().isNotEmpty;
    final phone = profile.phone.trim();
    final shopSummary = phone.isEmpty
        ? profile.businessType
        : '${profile.businessType} · ${profile.currency.code == 'INR' ? '+91 $phone' : phone}';

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _SummaryRow(
            dotColor: c.cash,
            label: 'Shop identity',
            value: shopSummary,
            actionLabel: 'Edit',
            onAction: onEditShop,
          ),
          Divider(height: 1, color: c.border),
          _SummaryRow(
            dotColor: hasUpi ? c.upi : c.textTertiary,
            label: 'UPI payments',
            value: hasUpi
                ? 'QR enabled · ${profile.currency.code}'
                : 'Skipped · ${profile.currency.code}',
            actionLabel: hasUpi ? 'Edit' : 'Add',
            onAction: onEditPayments,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.dotColor,
    required this.label,
    required this.value,
    required this.actionLabel,
    required this.onAction,
  });

  final Color dotColor;
  final String label;
  final String value;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: c.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: c.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            child: Text(
              actionLabel,
              style: context.textTheme.labelSmall?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp QR motif with authentic 3-corner finder squares for the UPI pass.
class _SetupQrPainter extends CustomPainter {
  const _SetupQrPainter();

  static const List<String> _data = [
    '00000001010000000',
    '00000000100000000',
    '00000001110000000',
    '00000000100000000',
    '00000001010000000',
    '00000000010000000',
    '00000001010000000',
    '10101010101010101',
    '01100101101101010',
    '10011010010010110',
    '00000001101011001',
    '00000000010100110',
    '00000001101101010',
    '00000000100010101',
    '00000001011101100',
    '00000001100100110',
    '00000000110110011',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const n = 17;
    final cell = size.width / n;
    final paint = Paint()..color = AppColors.textPrimaryLight;

    void drawFinder(int ox, int oy) {
      for (int r = 0; r < 6; r++) {
        for (int c = 0; c < 6; c++) {
          final isOuter = r == 0 || r == 5 || c == 0 || c == 5;
          final isInner = r >= 2 && r <= 3 && c >= 2 && c <= 3;
          if (isOuter || isInner) {
            canvas.drawRect(
              Rect.fromLTWH(
                (ox + c) * cell,
                (oy + r) * cell,
                cell * 0.96,
                cell * 0.96,
              ),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(n - 6, 0);
    drawFinder(0, n - 6);

    for (int r = 0; r < _data.length; r++) {
      for (int c = 0; c < _data[r].length; c++) {
        if (_data[r][c] == '1') {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell * 0.96, cell * 0.96),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
