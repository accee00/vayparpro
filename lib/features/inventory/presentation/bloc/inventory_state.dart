part of 'inventory_bloc.dart';

enum InventoryStatus { initial, loading, loaded, adjusting, adjusted, failure }

enum MovementHistoryFilter {
  all('All'),
  restock('Restock'),
  loss('Damaged / Lost'),
  adjustment('Manual'),
  sales('Sales');

  const MovementHistoryFilter(this.label);

  final String label;
}

class InventoryState extends Equatable {
  const InventoryState({
    this.status = InventoryStatus.initial,
    this.movements = const [],
    this.filter = MovementHistoryFilter.all,
    this.lastUpdatedProduct,
    this.errorMessage,
    this.successMessage,
  });

  final InventoryStatus status;
  final List<StockMovement> movements;
  final MovementHistoryFilter filter;
  final Product? lastUpdatedProduct;
  final String? errorMessage;
  final String? successMessage;

  bool get isLoading => status == InventoryStatus.loading;
  bool get isAdjusting => status == InventoryStatus.adjusting;

  List<StockMovement> get filteredMovements {
    return movements
        .where((m) {
          return switch (filter) {
            MovementHistoryFilter.all => true,
            MovementHistoryFilter.restock =>
              m.type == StockMovementType.restock ||
                  m.type == StockMovementType.opening,
            MovementHistoryFilter.loss =>
              m.type == StockMovementType.damaged ||
                  m.type == StockMovementType.expired ||
                  m.type == StockMovementType.missing,
            MovementHistoryFilter.adjustment =>
              m.type == StockMovementType.adjustment,
            MovementHistoryFilter.sales =>
              m.type == StockMovementType.sale ||
                  m.type == StockMovementType.returnSale,
          };
        })
        .toList(growable: false);
  }

  InventoryState copyWith({
    InventoryStatus? status,
    List<StockMovement>? movements,
    MovementHistoryFilter? filter,
    Product? lastUpdatedProduct,
    String? errorMessage,
    String? successMessage,
  }) {
    return InventoryState(
      status: status ?? this.status,
      movements: movements ?? this.movements,
      filter: filter ?? this.filter,
      lastUpdatedProduct: lastUpdatedProduct ?? this.lastUpdatedProduct,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    movements,
    filter,
    lastUpdatedProduct,
    errorMessage,
    successMessage,
  ];
}
