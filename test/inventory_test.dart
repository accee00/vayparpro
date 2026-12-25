import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:vayparpro/features/inventory/domain/usecases/adjust_stock_usecase.dart';
import 'package:vayparpro/features/inventory/domain/usecases/get_stock_movements_usecase.dart';
import 'package:vayparpro/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class _FakeInventoryRepository implements InventoryRepository {
  final List<StockMovement> _log = [];

  @override
  Future<Either<Failure, StockAdjustmentResult>> adjustStock({
    required Product product,
    required StockMovementType type,
    required double quantityDelta,
    String note = '',
  }) async {
    final next = (product.stockQuantity + quantityDelta).clamp(0, 10000000).toDouble();
    final updated = product.copyWith(stockQuantity: next);
    final movement = StockMovement(
      id: 'm${_log.length + 1}',
      storeId: 'owner1',
      productId: product.id,
      productName: product.name,
      unit: product.unit,
      type: type,
      quantityDelta: next - product.stockQuantity,
      previousStock: product.stockQuantity,
      newStock: next,
      note: note,
      createdAt: DateTime(2026, 12, 25, 12),
    );
    _log.insert(0, movement);
    return right(
      StockAdjustmentResult(updatedProduct: updated, movement: movement),
    );
  }

  @override
  Future<Either<Failure, List<StockMovement>>> getStockMovements({
    String? productId,
  }) async {
    if (productId == null) return right(List.from(_log));
    return right(_log.where((m) => m.productId == productId).toList());
  }
}

void main() {
  group('StockMovement', () {
    test('formats signed deltas and transitions cleanly', () {
      final move = StockMovement(
        id: 'm1',
        productId: 'p1',
        productName: 'Sugar',
        unit: ProductUnit.kg,
        type: StockMovementType.damaged,
        quantityDelta: -2.5,
        previousStock: 10,
        newStock: 7.5,
        createdAt: DateTime(2026, 12, 25),
      );
      expect(move.isIncrease, isFalse);
      expect(move.formattedDelta, '-2.5 kg');
      expect(move.formattedTransition, '10 → 7.5 kg');
    });

    test('round-trips StockMovementModel JSON accurately', () {
      final model = StockMovementModel(
        id: 'm2',
        storeId: 'u1',
        productId: 'p2',
        productName: 'Tata Salt',
        unit: ProductUnit.pcs,
        type: StockMovementType.restock,
        quantityDelta: 12,
        previousStock: 4,
        newStock: 16,
        note: 'Supplier #9',
        createdAt: DateTime(2026, 12, 25),
      );
      final parsed = StockMovementModel.fromJson(model.toJson());
      expect(parsed.type, StockMovementType.restock);
      expect(parsed.quantityDelta, 12);
      expect(parsed.note, 'Supplier #9');
    });
  });

  group('InventoryBloc', () {
    test('adjusts stock, filters movements, and rejects zero delta', () async {
      final repo = _FakeInventoryRepository();
      final bloc = InventoryBloc(
        adjustStockUseCase: AdjustStockUseCase(repo),
        getStockMovementsUseCase: GetStockMovementsUseCase(repo),
      );
      addTearDown(bloc.close);

      const atta = Product(
        id: 'p1',
        name: 'Aashirvaad Atta',
        productType: ProductType.packaged,
        unit: ProductUnit.pack,
        stockQuantity: 4,
      );

      bloc.add(
        const AdjustStockRequested(
          product: atta,
          type: StockMovementType.restock,
          quantityDelta: 0,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.status, InventoryStatus.failure);

      bloc.add(
        const AdjustStockRequested(
          product: atta,
          type: StockMovementType.restock,
          quantityDelta: 6,
          note: 'Fresh batch',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.status, InventoryStatus.adjusted);
      expect(bloc.state.lastUpdatedProduct?.stockQuantity, 10);

      bloc.add(
        AdjustStockRequested(
          product: bloc.state.lastUpdatedProduct!,
          type: StockMovementType.damaged,
          quantityDelta: -2,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.movements.length, 2);

      bloc.add(const MovementFilterChanged(MovementHistoryFilter.loss));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.filteredMovements.length, 1);
      expect(
        bloc.state.filteredMovements.first.type,
        StockMovementType.damaged,
      );
    });
  });
}
