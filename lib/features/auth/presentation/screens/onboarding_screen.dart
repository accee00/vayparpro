import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';

import '../widgets/auth_primary_button.dart';
import '../widgets/brand_mark.dart';
import '../widgets/onboarding_preview_cards.dart';

class _SlideData {
  const _SlideData({
    required this.indexLabel,
    required this.title,
    required this.description,
    required this.visual,
  });

  final String indexLabel;
  final String title;
  final String description;
  final Widget visual;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const double _maxWidth = 460;

  static const List<_SlideData> _slides = [
    _SlideData(
      indexLabel: '01 · Billing',
      title: 'Bill in seconds.',
      description: 'Scan barcodes or search loose & packed stock.',
      visual: BillingPreviewCard(),
    ),
    _SlideData(
      indexLabel: '02 · Payments',
      title: 'UPI & cash, split.',
      description: 'Exact-amount QR codes with instant payment logs.',
      visual: UpiPreviewCard(),
    ),
    _SlideData(
      indexLabel: '03 · Ledger',
      title: 'Udhaar, always clear.',
      description: 'Track dues and partial repayments per customer.',
      visual: UdhaarPreviewCard(),
    ),
  ];

  void _onNext() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishOnboarding();
    }
  }

  void _onBack() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _jumpToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _finishOnboarding() {
    context.go(AppRoutes.signIn);
  }

  Color _accentForPage(BuildContext context, int page) {
    return switch (page) {
      0 => context.colors.cash,
      1 => context.colors.upi,
      _ => context.colors.ochre,
    };
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;
    final activeColor = _accentForPage(context, _currentPage);
    final currentSlide = _slides[_currentPage];

    return Scaffold(
      backgroundColor: context.colors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context, hideSkip: isLastPage),
                // Upper visual stage fills available height — zero dead space.
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) => _slides[index].visual,
                    ),
                  ),
                ),
                // Tight, anchored editorial copy + controls.
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.centerLeft,
                          children: [...previous, ?current],
                        ),
                        child: Column(
                          key: ValueKey<int>(_currentPage),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 16,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: activeColor,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  currentSlide.indexLabel.toUpperCase(),
                                  style: context.textTheme.labelSmall?.copyWith(
                                    color: context.colors.textTertiary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.9,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              currentSlide.title,
                              style: context.textTheme.headlineMedium?.copyWith(
                                color: context.colors.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                height: 1.1,
                                letterSpacing: -0.9,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              currentSlide.description,
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: context.colors.textSecondary,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: List.generate(_slides.length, (index) {
                          final isCurrent = index == _currentPage;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => _jumpToPage(index),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  height: 2.5,
                                  margin: EdgeInsets.only(
                                    right: index < _slides.length - 1 ? 6 : 0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCurrent
                                        ? activeColor
                                        : context.colors.borderStrong,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (_currentPage > 0) ...[
                            SizedBox.square(
                              dimension: 50,
                              child: OutlinedButton(
                                onPressed: _onBack,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: context.colors.textPrimary,
                                  backgroundColor: context.colors.surface,
                                  side: BorderSide(
                                    color: context.colors.borderStrong,
                                    width: 1,
                                  ),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  size: 19,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: AuthPrimaryButton(
                              label: isLastPage ? 'Get started' : 'Continue',
                              onPressed: _onNext,
                              trailingIcon: isLastPage
                                  ? Icons.arrow_forward_rounded
                                  : Icons.chevron_right_rounded,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, {required bool hideSkip}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 30, child: BrandMark()),
          AnimatedOpacity(
            opacity: hideSkip ? 0 : 1,
            duration: const Duration(milliseconds: 180),
            child: IgnorePointer(
              ignoring: hideSkip,
              child: TextButton(
                onPressed: _finishOnboarding,
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.textSecondary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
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
                  style: context.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: context.colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
