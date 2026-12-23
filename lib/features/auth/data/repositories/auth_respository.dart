import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this._remoteDataSource});

  final AuthRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remoteDataSource.signUpWithEmailPassword(
        name: name,
        email: email,
        password: password,
      );
      return right(user);
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on FirebaseException catch (e) {
      return left(_mapFirebaseException(e));
    } catch (e) {
      return left(Failure('An unexpected error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      final user = await _remoteDataSource.signInWithEmailPassword(
        email: email,
        password: password,
      );
      return right(user);
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on FirebaseException catch (e) {
      return left(_mapFirebaseException(e));
    } catch (e) {
      return left(Failure('An unexpected error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    try {
      await _remoteDataSource.logOut();
      return right(null);
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } catch (e) {
      return left(Failure('Failed to log out: $e'));
    }
  }

  @override
  Stream<Either<Failure, UserEntity?>> getCurrentUser() async* {
    try {
      await for (final user in _remoteDataSource.getCurrentUser()) {
        yield right(user);
      }
    } on FirebaseAuthException catch (e) {
      yield left(_mapAuthException(e));
    } on FirebaseException catch (e) {
      yield left(_mapFirebaseException(e));
    } catch (e) {
      yield left(Failure('An unexpected error occurred: $e'));
    }
  }

  Failure _mapAuthException(FirebaseAuthException e) {
    return switch (e.code) {
      'email-already-in-use' => const Failure(
        'An account already exists with this email.',
        errorType: ErrorType.auth,
      ),
      'invalid-email' => const Failure(
        'Please enter a valid email address.',
        errorType: ErrorType.validation,
      ),
      'weak-password' => const Failure(
        'Password is too weak. Use a stronger password.',
        errorType: ErrorType.validation,
      ),
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        const Failure('Invalid email or password.', errorType: ErrorType.auth),
      'user-disabled' => const Failure(
        'This account has been disabled.',
        errorType: ErrorType.auth,
      ),
      'too-many-requests' => const Failure(
        'Too many attempts. Please try again later.',
        errorType: ErrorType.auth,
      ),
      'network-request-failed' => const Failure(
        'No internet connection. Please check your network.',
        errorType: ErrorType.network,
      ),
      _ => Failure(
        e.message ?? 'Authentication failed. Please try again.',
        errorType: ErrorType.auth,
      ),
    };
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to perform this action.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Requested record was not found.',
        errorType: ErrorType.notFound,
      ),
      'unavailable' => const Failure(
        'Service unavailable. Check your internet connection.',
        errorType: ErrorType.network,
      ),
      _ => Failure(e.message ?? 'A database error occurred.'),
    };
  }
}
