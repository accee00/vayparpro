import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';

class GetStockMovementsUseCase
    implements UseCase<List<StockMovement>, String?> {
  GetStockMovementsUseCase(this._repository);

  final InventoryRepository _repository;

  @override
  Future<Either<Failure, List<StockMovement>>> call(String? productId) {
    return _repository.getStockMovements(productId: productId);
  }
}
