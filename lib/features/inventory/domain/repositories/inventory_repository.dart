import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Result of an atomic stock adjustment write.
class StockAdjustmentResult extends Equatable {
  const StockAdjustmentResult({
    required this.updatedProduct,
    required this.movement,
  });

  final Product updatedProduct;
  final StockMovement movement;

  @override
  List<Object?> get props => [updatedProduct, movement];
}

abstract interface class InventoryRepository {
  Future<Either<Failure, StockAdjustmentResult>> adjustStock({
    required Product product,
    required StockMovementType type,
    required double quantityDelta,
    String note = '',
  });

  Future<Either<Failure, List<StockMovement>>> getStockMovements({
    String? productId,
  });
}
