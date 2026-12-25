import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/inventory/data/datasources/inventory_remote_data_source.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl({required this._remoteDataSource});

  final InventoryRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, StockAdjustmentResult>> adjustStock({
    required Product product,
    required StockMovementType type,
    required double quantityDelta,
    String note = '',
  }) async {
    logInfo(
      '[adjustStock] → productId=${product.id}, type=${type.name}, delta=$quantityDelta',
    );
    try {
      final result = await _remoteDataSource.adjustStock(
        product: product,
        type: type,
        quantityDelta: quantityDelta,
        note: note,
      );
      logInfo(
        '[adjustStock] ← newStock=${result.updatedProduct.stockQuantity}, moveId=${result.movement.id}',
      );
      return right(result);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[adjustStock] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to adjust stock.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[adjustStock] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[adjustStock] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, List<StockMovement>>> getStockMovements({
    String? productId,
  }) async {
    logInfo('[getStockMovements] → productId=$productId');
    try {
      final list = await _remoteDataSource.getStockMovements(
        productId: productId,
      );
      logInfo('[getStockMovements] ← count=${list.length}');
      return right(list);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[getStockMovements] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to view stock history.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[getStockMovements] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getStockMovements] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to update inventory.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Product was not found.',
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
