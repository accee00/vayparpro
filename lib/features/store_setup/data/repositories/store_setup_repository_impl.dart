import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/store_setup/data/datasources/store_setup_datasource.dart';
import 'package:vayparpro/features/store_setup/data/models/store_profile_model.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';
import 'package:vayparpro/features/store_setup/domain/repositories/store_setup_repository.dart';

class StoreSetupRepositoryImpl implements StoreSetupRepository {
  StoreSetupRepositoryImpl({required this._remoteDataSource});

  final StoreSetupDatasource _remoteDataSource;

  @override
  Future<Either<Failure, StoreProfile>> setStoreProfile(
    StoreProfile storeProfile,
  ) async {
    logInfo(
      '[setStoreProfile] → request: storeName=${storeProfile.storeName.trim()}, businessType=${storeProfile.businessType.name}',
    );
    try {
      final saved = await _remoteDataSource.setStoreProfile(
        StoreProfileModel.fromEntity(storeProfile),
      );
      logInfo(
        '[setStoreProfile] ← response: ownerId=${saved.ownerId}, storeName=${saved.storeName}',
      );
      return right(saved);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[setStoreProfile] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to save your store details.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[setStoreProfile] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[setStoreProfile] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, StoreProfile?>> getStoreProfile() async {
    logInfo('[getStoreProfile] → request');
    try {
      final profile = await _remoteDataSource.getStoreProfile();
      logInfo(
        '[getStoreProfile] ← response: ${profile == null ? 'null' : 'storeName=${profile.storeName}'}',
      );
      return right(profile);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[getStoreProfile] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to load your store details.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[getStoreProfile] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getStoreProfile] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to access this store.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Store profile was not found.',
        errorType: ErrorType.notFound,
      ),
      'unavailable' => const Failure(
        'No internet connection. Please check your network.',
        errorType: ErrorType.network,
      ),
      _ => const Failure('Something went wrong. Please try again.'),
    };
  }
}
