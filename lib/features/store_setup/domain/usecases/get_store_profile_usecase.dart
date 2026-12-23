import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';

class GetStoreProfileUseCase implements UseCase<StoreProfile?, NoParams> {
  GetStoreProfileUseCase(this._repository);

  final StoreSetupRepository _repository;

  @override
  Future<Either<Failure, StoreProfile?>> call(NoParams params) {
    return _repository.getStoreProfile();
  }
}
