import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_theme.dart';
import 'package:vayparpro/core/widgets/app_bottom_nav_bar.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';
import 'package:vayparpro/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/log_out_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/home/presentation/screens/home_screen.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'helpers/fake_blocs.dart';
import 'package:vayparpro/features/home/presentation/screens/main_shell_screen.dart';
import 'package:vayparpro/features/home/presentation/screens/scan_placeholder_screen.dart';
import 'package:vayparpro/features/home/presentation/screens/tab_placeholder_screen.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/get_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/set_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Stream<Either<Failure, UserEntity?>> getCurrentUser() =>
      Stream.value(right(null));

  @override
  Future<Either<Failure, void>> logOut() async => right(null);

  @override
  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async => left(const Failure('unused'));

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async => left(const Failure('unused'));
}

class _FakeStoreRepository implements StoreSetupRepository {
  @override
  Future<Either<Failure, StoreProfile?>> getStoreProfile() async =>
      right(const StoreProfile(storeName: 'Sharma Kirana'));

  @override
  Future<Either<Failure, StoreProfile>> setStoreProfile(
    StoreProfile storeProfile,
  ) async => right(storeProfile);
}

Widget _shellApp({ThemeData? theme}) {
  final authRepo = _FakeAuthRepository();
  final storeRepo = _FakeStoreRepository();
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.scan,
        builder: (_, _) => const ScanPlaceholderScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShellScreen(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stock,
                builder: (_, _) => const TabPlaceholderScreen(
                  title: 'Stock',
                  subtitle: 'Inventory',
                  icon: Icons.inventory_2_outlined,
                  accentColor: Colors.orange,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.udhaar,
                builder: (_, _) => const TabPlaceholderScreen(
                  title: 'Udhaar',
                  subtitle: 'Ledgers',
                  icon: Icons.account_balance_wallet_outlined,
                  accentColor: Colors.red,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.bills,
                builder: (_, _) => const TabPlaceholderScreen(
                  title: 'Bills',
                  subtitle: 'Receipts',
                  icon: Icons.receipt_long_outlined,
                  accentColor: Colors.blue,
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>(
        create: (_) => AuthBloc(
          signUpUseCase: SignUpUseCase(authRepo),
          signInUseCase: SignInUseCase(authRepo),
          logOutUseCase: LogOutUseCase(authRepo),
          getCurrentUserUseCase: GetCurrentUserUseCase(authRepo),
        ),
      ),
      BlocProvider<StoreBloc>(
        create: (_) => StoreBloc(
          setStoreProfileUseCase: SetStoreProfileUseCase(storeRepo),
          getStoreProfileUseCase: GetStoreProfileUseCase(storeRepo),
        ),
      ),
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
  testWidgets('bottom nav switches tabs and opens scan screen on phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_shellApp());
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNavBar), findsOneWidget);
    expect(find.text('Sharma Kirana'), findsOneWidget);

    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
    expect(find.text('Inventory'), findsOneWidget);

    await tester.tap(find.text('Udhaar'));
    await tester.pumpAndSettle();
    expect(find.text('Ledgers'), findsOneWidget);

    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Receipts'), findsOneWidget);

    await tester.tap(find.byTooltip('Scan & bill'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanPlaceholderScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders NavigationRail cleanly on tablet in dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024 * 2, 768 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_shellApp(theme: AppTheme.darkTheme));
    await tester.pumpAndSettle();

    expect(find.byType(AppNavigationRail), findsOneWidget);
    expect(find.byType(AppBottomNavBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
