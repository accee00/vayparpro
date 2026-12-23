import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/di/init_di.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';
import 'package:vayparpro/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/log_out_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/get_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/domain/usecases/set_store_profile_usecase.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/main.dart';

class _SignedOutAuthRepository implements AuthRepository {
  @override
  Stream<Either<Failure, UserEntity?>> getCurrentUser() =>
      Stream.value(right(null));

  @override
  Future<Either<Failure, void>> logOut() async => right(null);

  @override
  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async => left(const Failure('Not implemented'));

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async => left(const Failure('Not implemented'));
}

class _FakeStoreSetupRepository implements StoreSetupRepository {
  @override
  Future<Either<Failure, StoreProfile>> setStoreProfile(
    StoreProfile storeProfile,
  ) async => right(storeProfile);

  @override
  Future<Either<Failure, StoreProfile?>> getStoreProfile() async => right(null);
}

void main() {
  setUp(() {
    final repo = _SignedOutAuthRepository();
    final storeRepo = _FakeStoreSetupRepository();
    sl
      ..registerFactory<AuthBloc>(
        () => AuthBloc(
          signUpUseCase: SignUpUseCase(repo),
          signInUseCase: SignInUseCase(repo),
          logOutUseCase: LogOutUseCase(repo),
          getCurrentUserUseCase: GetCurrentUserUseCase(repo),
        ),
      )
      ..registerFactory<StoreBloc>(
        () => StoreBloc(
          setStoreProfileUseCase: SetStoreProfileUseCase(storeRepo),
          getStoreProfileUseCase: GetStoreProfileUseCase(storeRepo),
        ),
      );
  });

  tearDown(() => sl.reset());

  testWidgets('App routes signed-out user from splash to onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('V'), findsWidgets);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });
}
