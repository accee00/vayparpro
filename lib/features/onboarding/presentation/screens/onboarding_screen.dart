import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _pageCount = 3;

  void _onNext() {
    if (_currentPage < _pageCount - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _onBack() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _jumpToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _finishOnboarding() {
    context.go(AppRoutes.home);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                children: [
                  _buildBillingSlide(context),
                  _buildPaymentSlide(context),
                  _buildUdhaarSlide(context),
                ],
              ),
            ),
            _buildBottomControls(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: context.colors.primary,
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Text(
                  'V',
                  style: context.textTheme.titleSmall?.copyWith(
                    color: context.colors.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Vaypar',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: context.colors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    TextSpan(
                      text: 'Pro',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        color: context.colors.textSecondary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          TextButton(
            onPressed: _finishOnboarding,
            style: TextButton.styleFrom(
              foregroundColor: context.colors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: Text(
              'Skip',
              style: context.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingSlide(BuildContext context) {
    return _buildSlideLayout(
      context: context,
      step: '01 / 03',
      badgeText: 'BILLING & SCANNING',
      accentColor: context.colors.cash,
      icon: Icons.qr_code_scanner,
      title: 'Fast Barcode Billing\nAt Point of Sale',
      description: 'Ring up items quickly using your phone camera scanner or instant search. Effortlessly manage packaged goods and loose items by weight.',
      highlights: const [
        'Camera barcode scanner & quick catalog lookup',
        'Packaged products & loose items by grams/kg',
        'Itemized discounts & instant thermal receipts',
      ],
    );
  }

  Widget _buildPaymentSlide(BuildContext context) {
    return _buildSlideLayout(
      context: context,
      step: '02 / 03',
      badgeText: 'UPI & PAYMENTS',
      accentColor: context.colors.upi,
      icon: Icons.qr_code_2,
      title: 'Dynamic UPI QR &\nMulti-Mode Payments',
      description: 'Show a dynamic UPI QR with the exact bill amount right on checkout. Support Cash, UPI, or split payments with clear transaction history.',
      highlights: const [
        'Dynamic bill QR for instant customer scanning',
        'Cash, UPI, and split payment tracking',
        'Integrated merchant VPA & payment display name',
      ],
    );
  }

  Widget _buildUdhaarSlide(BuildContext context) {
    return _buildSlideLayout(
      context: context,
      step: '03 / 03',
      badgeText: 'CREDIT & LEDGER',
      accentColor: context.colors.ochre,
      icon: Icons.menu_book_outlined,
      title: 'Smart Credit Ledger\nZero Forgotten Dues',
      description: 'Never lose track of customer credit. Record unpaid balances per bill, log full or partial repayments, and keep a clean running ledger.',
      highlights: const [
        'Customer-wise credit balance & ledger history',
        'Record partial repayments via Cash or UPI',
        'Clear visibility of outstanding store dues',
      ],
    );
  }

  Widget _buildSlideLayout({
    required BuildContext context,
    required String step,
    required String badgeText,
    required Color accentColor,
    required IconData icon,
    required String title,
    required String description,
    required List<String> highlights,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.12),
                            border: Border.all(color: accentColor, width: 1.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeText,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            border: Border.all(
                              color: context.colors.borderStrong,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            step,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: context.colors.textSecondary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        border: Border.all(
                          color: context.colors.borderStrong,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Icon(
                          icon,
                          size: 34,
                          color: context.colors.textPrimary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      title,
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: context.colors.textPrimary,
                        height: 1.18,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Text(
                      description,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: context.colors.textSecondary,
                        height: 1.5,
                        fontSize: 14.5,
                      ),
                    ),

                    const SizedBox(height: 22),

                    Column(
                      children: highlights.map((text) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: context.colors.border,
                              width: 1.2,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                Container(width: 4, color: accentColor),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 14,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            color: accentColor.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.star_rounded,
                                            size: 14,
                                            color: accentColor,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            text,
                                            style: context.textTheme.bodySmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .colors
                                                      .textPrimary,
                                                  fontSize: 13.5,
                                                  height: 1.3,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        children: [
          Row(
            children: List.generate(_pageCount, (index) {
              final isCurrent = index == _currentPage;
              return Expanded(
                child: GestureDetector(
                  onTap: () => _jumpToPage(index),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      height: isCurrent ? 4.5 : 3.5,
                      margin: EdgeInsets.only(
                        right: index < _pageCount - 1 ? 6 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? context.colors.primary
                            : context.colors.borderStrong,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),

          Row(
            children: [
              if (_currentPage > 0) ...[
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _onBack,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.colors.textPrimary,
                      side: BorderSide(
                        color: context.colors.borderStrong,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.arrow_back, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'BACK',
                          style: context.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _onNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.colors.primary,
                      foregroundColor: context.colors.onPrimary,
                      elevation: 0,
                      side: BorderSide(
                        color: context.colors.primary,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _currentPage == _pageCount - 1
                              ? 'GET STARTED'
                              : 'CONTINUE',
                          style: context.textTheme.labelLarge?.copyWith(
                            color: context.colors.onPrimary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          _currentPage == _pageCount - 1
                              ? Icons.arrow_forward
                              : Icons.chevron_right,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
