import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_theme.dart';
import 'package:vayparpro/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:vayparpro/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:vayparpro/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:vayparpro/features/store_setup/presentation/screens/store_setup_screen.dart';

Widget _app(String initial, {ThemeData? theme}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(path: AppRoutes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: AppRoutes.signUp, builder: (_, _) => const SignUpScreen()),
      GoRoute(
        path: AppRoutes.storeSetup,
        builder: (_, _) => const StoreSetupScreen(),
      ),
    ],
  );
  return MaterialApp.router(
    theme: theme ?? AppTheme.lightTheme,
    routerConfig: router,
  );
}

void main() {
  testWidgets('onboarding advances through all slides on phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(AppRoutes.onboarding));

    expect(find.text('Bill in seconds.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('UPI & cash, split.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Udhaar, always clear.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding renders cleanly in dark mode', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(AppRoutes.onboarding, theme: AppTheme.darkTheme),
    );
    expect(find.text('Bill in seconds.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign in routes to store setup for now', (tester) async {
    await tester.pumpWidget(_app(AppRoutes.signIn));
    expect(find.text('Forgot password?'), findsOneWidget);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(StoreSetupScreen), findsOneWidget);
  });

  testWidgets('sign up routes to store setup for now', (tester) async {
    await tester.pumpWidget(_app(AppRoutes.signUp));
    await tester.ensureVisible(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.byType(StoreSetupScreen), findsOneWidget);
  });

  testWidgets('links switch between sign in and sign up', (tester) async {
    await tester.pumpWidget(_app(AppRoutes.signIn));
    await tester.ensureVisible(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
  });
}
