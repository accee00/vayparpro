import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/usecases/get_current_user_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/log_out_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:vayparpro/features/auth/domain/usecases/sign_up_usecase.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required this._signUpUseCase,
    required this._signInUseCase,
    required this._logOutUseCase,
    required this._getCurrentUserUseCase,
  }) : super(const AuthState()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthSignUpRequested>(_onSignUpRequested);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthLogOutRequested>(_onLogOutRequested);
  }

  final SignUpUseCase _signUpUseCase;
  final SignInUseCase _signInUseCase;
  final LogOutUseCase _logOutUseCase;
  final GetCurrentUserUseCase _getCurrentUserUseCase;

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    await emit.forEach(
      _getCurrentUserUseCase(const NoParams()),
      onData: (result) {
        // Avoid letting mid-request Firebase auth emissions overwrite active
        // sign-in / sign-up loading states before the full user profile saves.
        if (state.status == AuthStatus.loading) {
          return state;
        }
        return result.fold(
          (failure) => state.copyWith(
            status: AuthStatus.failure,
            errorMessage: failure.message,
            errorType: failure.errorType,
          ),
          (user) => user == null
              ? state.copyWith(
                  status: AuthStatus.unauthenticated,
                  clearUser: true,
                  clearError: true,
                )
              : state.copyWith(
                  status: AuthStatus.authenticated,
                  user: user,
                  clearError: true,
                ),
        );
      },
    );
  }

  Future<void> _onSignUpRequested(
    AuthSignUpRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    final result = await _signUpUseCase(
      SignUpParams(
        name: event.name,
        email: event.email,
        password: event.password,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: failure.message,
          errorType: failure.errorType,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    final result = await _signInUseCase(
      SignInParams(email: event.email, password: event.password),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: failure.message,
          errorType: failure.errorType,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onLogOutRequested(
    AuthLogOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    final result = await _logOutUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.failure,
          errorMessage: failure.message,
          errorType: failure.errorType,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          clearError: true,
        ),
      ),
    );
  }
}
