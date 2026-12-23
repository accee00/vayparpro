import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';

import '../repositories/auth_repository.dart';

class LogOutUseCase implements UseCase<void, NoParams> {
  LogOutUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) {
    return _repository.logOut();
  }
}
