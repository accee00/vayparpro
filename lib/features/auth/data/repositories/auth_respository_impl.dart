import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:vayparpro/features/auth/domain/entities/user_entity.dart';
import 'package:vayparpro/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this._remoteDataSource});

  final AuthRemoteDataSource _remoteDataSource;

  static const Set<String> _expectedAuthCodes = {
    'email-already-in-use',
    'invalid-email',
    'weak-password',
    'user-not-found',
    'wrong-password',
    'invalid-credential',
  };

  @override
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    logInfo(
      '[signUpWithEmailPassword] → request: name=${name.trim()}, email=${email.trim()}',
    );
    try {
      final user = await _remoteDataSource.signUpWithEmailPassword(
        name: name,
        email: email,
        password: password,
      );
      logInfo(
        '[signUpWithEmailPassword] ← response: uid=${user.uid}, name=${user.name}, email=${user.email}',
      );
      return right(user);
    } on FirebaseAuthException catch (e, st) {
      _logAuthException('signUpWithEmailPassword', e, st);
      return left(_mapAuthException(e));
    } on FirebaseException catch (e, st) {
      _logFirebaseException('signUpWithEmailPassword', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[signUpWithEmailPassword] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    logInfo('[signInWithEmailPassword] → request: email=${email.trim()}');
    try {
      final user = await _remoteDataSource.signInWithEmailPassword(
        email: email,
        password: password,
      );
      logInfo(
        '[signInWithEmailPassword] ← response: uid=${user.uid}, name=${user.name}, email=${user.email}',
      );
      return right(user);
    } on FirebaseAuthException catch (e, st) {
      _logAuthException('signInWithEmailPassword', e, st);
      return left(_mapAuthException(e));
    } on FirebaseException catch (e, st) {
      _logFirebaseException('signInWithEmailPassword', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[signInWithEmailPassword] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, void>> logOut() async {
    logInfo('[logOut] → request');
    try {
      await _remoteDataSource.logOut();
      logInfo('[logOut] ← response: signed out');
      return right(null);
    } on FirebaseAuthException catch (e, st) {
      _logAuthException('logOut', e, st);
      return left(_mapAuthException(e));
    } catch (e, st) {
      logError('[logOut] Unexpected error', e, st);
      return left(const Failure('Failed to log out. Please try again.'));
    }
  }

  @override
  Stream<Either<Failure, UserEntity?>> getCurrentUser() async* {
    logInfo('[getCurrentUser] → subscribing to auth state stream');
    try {
      await for (final user in _remoteDataSource.getCurrentUser()) {
        logInfo(
          '[getCurrentUser] ← emit: ${user == null ? 'null' : 'uid=${user.uid}, name=${user.name}, email=${user.email}'}',
        );
        yield right(user);
      }
    } on FirebaseAuthException catch (e, st) {
      _logAuthException('getCurrentUser', e, st);
      yield left(_mapAuthException(e));
    } on FirebaseException catch (e, st) {
      _logFirebaseException('getCurrentUser', e, st);
      yield left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getCurrentUser] Unexpected error', e, st);
      yield left(const Failure('Something went wrong. Please try again.'));
    }
  }

  void _logAuthException(
    String operation,
    FirebaseAuthException e,
    StackTrace st,
  ) {
    final msg = '[$operation] FirebaseAuthException(${e.code}): ${e.message}';
    if (_expectedAuthCodes.contains(e.code)) {
      logWarning(msg);
    } else {
      logError(msg, e, st);
    }
  }

  void _logFirebaseException(
    String operation,
    FirebaseException e,
    StackTrace st,
  ) {
    logError('[$operation] FirebaseException(${e.code}): ${e.message}', e, st);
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
      _ => const Failure(
        'Authentication failed. Please try again.',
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
      _ => const Failure('Something went wrong. Please try again.'),
    };
  }
}
