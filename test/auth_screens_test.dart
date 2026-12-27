import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_theme.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';
import 'package:vayparpro/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/log_out_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:vayparpro/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:vayparpro/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:vayparpro/features/auth/presentation/screens/splash_screen.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/home/presentation/screens/home_screen.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'helpers/fake_blocs.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/get_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/set_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/features/store_setup/presentation/screens/store_setup_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.failure, this.sessionUser, this.sessionFailure});

  final Failure? failure;
  final UserEntity? sessionUser;
  final Failure? sessionFailure;

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (failure != null) return left(failure!);
    return right(UserEntity(uid: 'uid-1', name: name, email: email));
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (failure != null) return left(failure!);
    return right(UserEntity(uid: 'uid-1', name: 'Rajesh', email: email));
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    if (failure != null) return left(failure!);
    return right(null);
  }

  @override
  Stream<Either<Failure, UserEntity?>> getCurrentUser() {
    if (sessionFailure != null) return Stream.value(left(sessionFailure!));
    return Stream.value(right(sessionUser));
  }
}

class _FakeStoreSetupRepository implements StoreSetupRepository {
  @override
  Future<Either<Failure, StoreProfile>> setStoreProfile(
    StoreProfile storeProfile,
  ) async => right(storeProfile);

  @override
  Future<Either<Failure, StoreProfile?>> getStoreProfile() async => right(null);
}

Widget _app(
  String initial, {
  ThemeData? theme,
  Failure? authFailure,
  UserEntity? sessionUser,
  Failure? sessionFailure,
  bool checkAuthOnStart = false,
}) {
  final repo = _FakeAuthRepository(
    failure: authFailure,
    sessionUser: sessionUser,
    sessionFailure: sessionFailure,
  );
  final bloc = AuthBloc(
    signUpUseCase: SignUpUseCase(repo),
    signInUseCase: SignInUseCase(repo),
    logOutUseCase: LogOutUseCase(repo),
    getCurrentUserUseCase: GetCurrentUserUseCase(repo),
  );
  if (checkAuthOnStart) {
    bloc.add(const AuthCheckRequested());
  }
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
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
      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
    ],
  );
  final storeRepo = _FakeStoreSetupRepository();
  final storeBloc = StoreBloc(
    setStoreProfileUseCase: SetStoreProfileUseCase(storeRepo),
    getStoreProfileUseCase: GetStoreProfileUseCase(storeRepo),
  );
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(create: (_) => bloc),
      BlocProvider<StoreBloc>(create: (_) => storeBloc),
      BlocProvider<ProductBloc>(create: (_) => createEmptyProductBloc()),
      BlocProvider<BillingBloc>(create: (_) => createEmptyBillingBloc()),
      BlocProvider<UdhaarBloc>(create: (_) => createEmptyUdhaarBloc()),
    ],
    child: MaterialApp.router(
      theme: theme ?? AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets(
    'splash routes authenticated user without store to store setup',
    (tester) async {
      await tester.pumpWidget(
        _app(
          AppRoutes.splash,
          checkAuthOnStart: true,
          sessionUser: const UserEntity(
            uid: 'uid-1',
            name: 'Rajesh',
            email: 'owner@store.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(StoreSetupScreen), findsOneWidget);
    },
  );

  testWidgets('splash routes authenticated user with store to home', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AppRoutes.splash,
        checkAuthOnStart: true,
        sessionUser: const UserEntity(
          uid: 'uid-1',
          name: 'Rajesh',
          email: 'owner@store.com',
          storeId: 'uid-1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('splash routes signed-out user to onboarding', (tester) async {
    await tester.pumpWidget(
      _app(AppRoutes.splash, checkAuthOnStart: true),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('splash shows snackbar and falls back to onboarding on failure', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AppRoutes.splash,
        checkAuthOnStart: true,
        sessionFailure: const Failure(
          'No internet connection.',
          errorType: ErrorType.network,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('No internet connection.'), findsOneWidget);
  });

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

  testWidgets('sign in validates and routes to store setup via AuthBloc', (
    tester,
  ) async {
    await tester.pumpWidget(_app(AppRoutes.signIn));
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your email address'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'owner@store.com');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(StoreSetupScreen), findsOneWidget);
  });

  testWidgets('sign up validates and routes to store setup via AuthBloc', (
    tester,
  ) async {
    await tester.pumpWidget(_app(AppRoutes.signUp));
    await tester.ensureVisible(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create account'));
    await tester.pump();
    expect(find.text('Enter your name'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Rajesh Sharma');
    await tester.enterText(fields.at(1), 'owner@store.com');
    await tester.enterText(fields.at(2), 'secret123');
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.byType(StoreSetupScreen), findsOneWidget);
  });

  testWidgets('sign in shows snackbar on AuthFailure', (tester) async {
    await tester.pumpWidget(
      _app(
        AppRoutes.signIn,
        authFailure: const Failure(
          'Invalid email or password.',
          errorType: ErrorType.auth,
        ),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'owner@store.com');
    await tester.enterText(fields.at(1), 'wrongpass');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.byType(SignInScreen), findsOneWidget);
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
