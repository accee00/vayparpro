import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_bottom_nav_bar.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const double _tabletBreakpoint = 840;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _onScanTap(BuildContext context) {
    context.push(AppRoutes.scan);
  }

  void _onSettingsTap(BuildContext context) {
    context.push(AppRoutes.storeSettings);
  }

  bool _hasLowStockAlert(BuildContext context) {
    try {
      return context.select<ProductBloc, bool>(
        (bloc) => bloc.state.lowStockAlertCount > 0,
      );
    } catch (_) {
      return false;
    }
  }

  int _activeCartCount(BuildContext context) {
    try {
      return context.select<BillingBloc, int>(
        (bloc) => bloc.state.cartLineCount,
      );
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLowStockAlert = _hasLowStockAlert(context);
    final activeCartCount = _activeCartCount(context);

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.unauthenticated) {
          context.go(AppRoutes.onboarding);
        } else if (state.status == AuthStatus.failure &&
            state.errorMessage != null) {
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= _tabletBreakpoint;

          if (isWide) {
            return Scaffold(
              backgroundColor: context.colors.bg,
              body: Row(
                children: [
                  AppNavigationRail(
                    currentIndex: navigationShell.currentIndex,
                    onSelectTab: _onSelectTab,
                    onScanTap: () => _onScanTap(context),
                    onSettingsTap: () => _onSettingsTap(context),
                    activeCartCount: activeCartCount,
                    hasLowStockAlert: hasLowStockAlert,
                  ),
                  Expanded(
                    child: _AnimatedTabBranch(
                      index: navigationShell.currentIndex,
                      vertical: true,
                      child: navigationShell,
                    ),
                  ),
                ],
              ),
            );
          }

          return Scaffold(
            backgroundColor: context.colors.bg,
            body: _AnimatedTabBranch(
              index: navigationShell.currentIndex,
              child: navigationShell,
            ),
            bottomNavigationBar: AppBottomNavBar(
              currentIndex: navigationShell.currentIndex,
              onSelectTab: _onSelectTab,
              onScanTap: () => _onScanTap(context),
              activeCartCount: activeCartCount,
              hasLowStockAlert: hasLowStockAlert,
            ),
          );
        },
      ),
    );
  }
}

/// Applies a crisp directional fade + micro-slide whenever [index] changes
/// while keeping [child] mounted so `StatefulNavigationShell` preserves every
/// branch's scroll and form state.
class _AnimatedTabBranch extends StatefulWidget {
  const _AnimatedTabBranch({
    required this.index,
    required this.child,
    this.vertical = false,
  });

  final int index;
  final Widget child;
  final bool vertical;

  @override
  State<_AnimatedTabBranch> createState() => _AnimatedTabBranchState();
}

class _AnimatedTabBranchState extends State<_AnimatedTabBranch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );

  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  late final Animation<double> _opacity = Tween<double>(
    begin: 0.55,
    end: 1,
  ).animate(_curved);

  int _direction = 1;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabBranch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _direction = widget.index > oldWidget.index ? 1 : -1;
      if (_reduceMotion) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final beginOffset = widget.vertical
        ? Offset(0, 0.018 * _direction)
        : Offset(0.025 * _direction, 0);

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: beginOffset,
          end: Offset.zero,
        ).animate(_curved),
        child: widget.child,
      ),
    );
  }
}
