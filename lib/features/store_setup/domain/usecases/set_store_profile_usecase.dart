import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';

class SetStoreProfileUseCase implements UseCase<StoreProfile, StoreProfile> {
  SetStoreProfileUseCase(this._repository);

  final StoreSetupRepository _repository;

  @override
  Future<Either<Failure, StoreProfile>> call(StoreProfile params) {
    return _repository.setStoreProfile(params);
  }
}
