import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';

import '../bloc/auth_bloc.dart';
import '../widgets/brand_mark.dart';
import '../widgets/dot_grid_painter.dart';

/// Checks the persisted Firebase session on startup and routes accordingly.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleState(context.read<AuthBloc>().state);
    });
  }

  void _handleState(AuthState state) {
    if (_navigated || !mounted) return;

    switch (state.status) {
      case AuthStatus.authenticated:
        _navigated = true;
        final hasStore = state.user?.hasStore ?? false;
        context.go(hasStore ? AppRoutes.home : AppRoutes.storeSetup);
      case AuthStatus.unauthenticated:
        _navigated = true;
        context.go(AppRoutes.onboarding);
      case AuthStatus.failure:
        _navigated = true;
        if (state.errorMessage != null) {
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
        context.go(AppRoutes.onboarding);
      case AuthStatus.initial:
      case AuthStatus.loading:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isDark = context.isDarkMode;

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (_, state) => _handleState(state),
      child: Scaffold(
        backgroundColor: c.stage,
        body: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: CustomPaint(
                painter: DotGridPainter(
                  dotColor: c.textPrimary.withValues(
                    alpha: isDark ? 0.08 : 0.07,
                  ),
                  spacing: 16,
                  radius: 0.9,
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: 88,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          backgroundColor: c.borderStrong,
                          valueColor: AlwaysStoppedAnimation<Color>(c.primary),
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
  }
}
