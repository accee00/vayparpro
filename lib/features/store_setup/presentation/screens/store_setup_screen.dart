import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/validators.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/core/widgets/app_text_field.dart';

import '../../domain/models/store_profile.dart';
import '../widgets/store_currency_sheet.dart';
import '../widgets/store_edit_sheets.dart';
import '../widgets/store_receipt_preview.dart';

/// Minimal 3-step first-time Store Setup.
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

  Future<void> _pickBusinessType() async {
    FocusScope.of(context).unfocus();
    final picked = await showBusinessTypeSheet(
      context,
      selected: _profile.businessType,
    );
    if (picked != null) {
      setState(() => _profile = _profile.copyWith(businessType: picked));
    }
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
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= _tabletBreakpoint;
            final maxWidth = isWide ? 900.0 : _mobileMaxWidth;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  children: [
                    _buildTopBar(context),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildStepContent(
                                      context,
                                      showReceiptInline: false,
                                    ),
                                  ),
                                  const SizedBox(width: 40),
                                  SizedBox(
                                    width: 340,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'LIVE PREVIEW',
                                          style: context.textTheme.labelSmall
                                              ?.copyWith(
                                                color: c.textTertiary,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.9,
                                                fontSize: 10.5,
                                              ),
                                        ),
                                        const SizedBox(height: 12),
                                        StoreReceiptPreview(profile: _profile),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : _buildStepContent(
                                context,
                                showReceiptInline: true,
                              ),
                      ),
                    ),
                    _buildBottomBar(context),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: _step > 0
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => _goToStep(_step - 1),
                        tooltip: 'Back',
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: c.textPrimary,
                        ),
                      ),
                    )
                  : null,
            ),
            const Spacer(),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(_stepCount, (i) {
                final active = i == _step;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: active ? 24 : 8,
                  height: 3.5,
                  margin: EdgeInsets.only(right: i < _stepCount - 1 ? 5 : 0),
                  decoration: BoxDecoration(
                    color: active
                        ? c.primary
                        : (i < _step ? c.textSecondary : c.borderStrong),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                );
              }),
            ),
            const Spacer(),
            SizedBox(
              width: 56,
              child: _step == 1
                  ? Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _onSkipPayments,
                        style: TextButton.styleFrom(
                          foregroundColor: c.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Skip',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: c.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(
    BuildContext context, {
    required bool showReceiptInline,
  }) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: switch (_step) {
        0 => KeyedSubtree(
          key: const ValueKey('setup-shop'),
          child: _buildShopStep(context),
        ),
        1 => KeyedSubtree(
          key: const ValueKey('setup-payments'),
          child: _buildPaymentsStep(context),
        ),
        _ => KeyedSubtree(
          key: const ValueKey('setup-preview'),
          child: _buildPreviewStep(
            context,
            showReceiptInline: showReceiptInline,
          ),
        ),
      },
    );
  }

  Widget _buildStepHeading(
    BuildContext context, {
    required String title,
    required String subtitle,
  }) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.textTheme.headlineMedium?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 28,
            height: 1.1,
            letterSpacing: -0.9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: context.textTheme.bodyMedium?.copyWith(
            color: c.textSecondary,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildShopStep(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeading(
          context,
          title: 'Your shop',
          subtitle: 'Basic details printed on every bill.',
        ),
        const SizedBox(height: 20),
        _MiniStoreBadge(profile: _profile, onLogoTap: _toggleLogo),
        const SizedBox(height: 22),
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
              const SizedBox(height: 16),
              _PickerFieldRow(
                label: 'Business type',
                value: _profile.businessType,
                onTap: _pickBusinessType,
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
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
        Text(
          'GSTIN, receipt notes & toggles can be added later in Settings.',
          style: context.textTheme.labelSmall?.copyWith(
            color: c.textTertiary,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsStep(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeading(
          context,
          title: 'Accept UPI',
          subtitle: 'Exact-amount QR codes work even offline.',
        ),
        const SizedBox(height: 20),
        _LiveUpiPass(profile: _profile),
        const SizedBox(height: 22),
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
              const SizedBox(height: 16),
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
              _PickerFieldRow(
                label: 'Currency',
                value: '${_profile.currency.code} (${_profile.currency.symbol})',
                onTap: _pickCurrency,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewStep(
    BuildContext context, {
    required bool showReceiptInline,
  }) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepHeading(
          context,
          title: 'Ready to bill',
          subtitle: 'Here is how your store appears on every bill.',
        ),
        const SizedBox(height: 20),
        if (showReceiptInline) ...[
          StoreReceiptPreview(profile: _profile),
          const SizedBox(height: 16),
        ],
        Text(
          'Edit logo, GSTIN, UPI or receipt notes anytime in Settings.',
          textAlign: TextAlign.center,
          style: context.textTheme.labelSmall?.copyWith(
            color: c.textTertiary,
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final c = context.colors;
    final isLast = _step == _stepCount - 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border(top: BorderSide(color: c.border, width: 1)),
      ),
      child: AuthPrimaryButton(
        label: isLast ? 'Start billing' : 'Continue',
        onPressed: _onContinue,
        trailingIcon: isLast
            ? Icons.check_rounded
            : Icons.arrow_forward_rounded,
      ),
    );
  }
}

/// Compact high-contrast inverted store header embedding the tappable logo tile.
class _MiniStoreBadge extends StatelessWidget {
  const _MiniStoreBadge({required this.profile, required this.onLogoTap});

  final StoreProfile profile;
  final VoidCallback onLogoTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;
    final bg = isDark ? c.surface : c.primary;
    final fg = isDark ? c.textPrimary : c.onPrimary;
    final fgMuted = fg.withValues(alpha: 0.62);
    final isEmpty = profile.storeName.trim().isEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(
          color: isDark ? c.borderStrong : c.primary,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onLogoTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.14),
                    border: Border.all(
                      color: fg.withValues(alpha: 0.25),
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: profile.hasLogo
                      ? Icon(Icons.storefront_rounded, size: 22, color: fg)
                      : Text(
                          profile.initials,
                          style: context.textTheme.titleSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: fg,
                      border: Border.all(color: bg, width: 1.5),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      profile.hasLogo
                          ? Icons.edit_rounded
                          : Icons.photo_camera_outlined,
                      size: 9.5,
                      color: bg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEmpty ? 'Your store name' : profile.storeName.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: isEmpty ? fgMuted : fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.hasLogo
                      ? '${profile.businessType} · Logo added'
                      : '${profile.businessType} · Tap icon for logo',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: fgMuted,
                    fontSize: 11.5,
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

/// Compact live UPI pass preview updating as the owner types on Step 2.
class _LiveUpiPass extends StatelessWidget {
  const _LiveUpiPass({required this.profile});

  final StoreProfile profile;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasVpa = profile.upiId.trim().isNotEmpty;
    final name = profile.effectiveUpiName.isEmpty
        ? 'Your Store Name'
        : profile.effectiveUpiName;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong, width: 1),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 2.5, color: c.upi),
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
                    dimension: 48,
                    child: CustomPaint(painter: _SetupMiniQrPainter()),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasVpa ? 'UPI QR READY' : 'UPI QR PREVIEW',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: hasVpa ? c.upi : c.textTertiary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          fontSize: 9.5,
                        ),
                      ),
                      const SizedBox(height: 3),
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
    );
  }
}

class _SetupMiniQrPainter extends CustomPainter {
  const _SetupMiniQrPainter();

  static const List<String> _matrix = [
    '111010111',
    '101000101',
    '111010111',
    '000101000',
    '101101101',
    '010010010',
    '111011010',
    '101001101',
    '111010011',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cols = _matrix.first.length;
    final cell = size.width / cols;
    final paint = Paint()..color = AppColors.textPrimaryLight;

    for (int r = 0; r < _matrix.length; r++) {
      for (int col = 0; col < cols; col++) {
        if (_matrix[r][col] == '1') {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, r * cell, cell * 0.95, cell * 0.95),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Crisp input-styled tappable row opening a picker sheet (Business type / Currency).
class _PickerFieldRow extends StatelessWidget {
  const _PickerFieldRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.border, width: 1),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
                Icon(
                  Icons.unfold_more_rounded,
                  size: 18,
                  color: c.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
