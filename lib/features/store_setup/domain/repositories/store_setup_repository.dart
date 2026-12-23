import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';

abstract interface class StoreSetupRepository {
  Future<Either<Failure, StoreProfile>> setStoreProfile(
    StoreProfile storeProfile,
  );

  Future<Either<Failure, StoreProfile?>> getStoreProfile(String ownerId);
}
