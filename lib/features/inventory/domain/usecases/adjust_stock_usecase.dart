import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class AdjustStockParams extends Equatable {
  const AdjustStockParams({
    required this.product,
    required this.type,
    required this.quantityDelta,
    this.note = '',
  });

  final Product product;
  final StockMovementType type;
  final double quantityDelta;
  final String note;

  @override
  List<Object?> get props => [product, type, quantityDelta, note];
}

class AdjustStockUseCase
    implements UseCase<StockAdjustmentResult, AdjustStockParams> {
  AdjustStockUseCase(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Either<Failure, StockAdjustmentResult>> call(
    AdjustStockParams params,
  ) {
    return _repository.adjustStock(
      product: params.product,
      type: params.type,
      quantityDelta: params.quantityDelta,
      note: params.note,
    );
  }
}
