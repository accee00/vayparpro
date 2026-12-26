import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/usecases/adjust_stock_usecase.dart';
import 'package:vayparpro/features/inventory/domain/usecases/get_stock_movements_usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

part 'inventory_event.dart';
part 'inventory_state.dart';

class InventoryBloc extends Bloc<InventoryEvent, InventoryState> {
  InventoryBloc({
    required this._adjustStockUseCase,
    required this._getStockMovementsUseCase,
  }) : super(const InventoryState()) {
    on<LoadStockMovements>(_onLoadMovements);
    on<AdjustStockRequested>(_onAdjustStock);
    on<MovementFilterChanged>(_onFilterChanged);
    on<ResetInventory>((_, emit) => emit(const InventoryState()));
  }

  final AdjustStockUseCase _adjustStockUseCase;
  final GetStockMovementsUseCase _getStockMovementsUseCase;

  Future<void> _onLoadMovements(
    LoadStockMovements event,
    Emitter<InventoryState> emit,
  ) async {
    emit(state.copyWith(status: InventoryStatus.loading));
    final result = await _getStockMovementsUseCase(event.productId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: InventoryStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (items) => emit(
        state.copyWith(status: InventoryStatus.loaded, movements: items),
      ),
    );
  }

  Future<void> _onAdjustStock(
    AdjustStockRequested event,
    Emitter<InventoryState> emit,
  ) async {
    if (event.quantityDelta == 0) {
      emit(
        state.copyWith(
          status: InventoryStatus.failure,
          errorMessage: 'Enter a quantity greater than 0.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: InventoryStatus.adjusting));
    final result = await _adjustStockUseCase(
      AdjustStockParams(
        product: event.product,
        type: event.type,
        quantityDelta: event.quantityDelta,
        note: event.note,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: InventoryStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (saved) {
        final updatedList = [saved.movement, ...state.movements];
        emit(
          state.copyWith(
            status: InventoryStatus.adjusted,
            movements: updatedList,
            lastUpdatedProduct: saved.updatedProduct,
            successMessage:
                '${saved.updatedProduct.name}: ${saved.movement.formattedDelta}',
          ),
        );
      },
    );
  }

  void _onFilterChanged(
    MovementFilterChanged event,
    Emitter<InventoryState> emit,
  ) {
    emit(state.copyWith(filter: event.filter));
  }
}
