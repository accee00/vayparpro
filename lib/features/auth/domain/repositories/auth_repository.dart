import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';

import '../entities/user_entity.dart';

abstract interface class AuthRepository {
  Future<Either<Failure, UserEntity>> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  });

  Future<Either<Failure, UserEntity>> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<Either<Failure, void>> logOut();

  Stream<Either<Failure, UserEntity?>> getCurrentUser();
}
