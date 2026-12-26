part of 'inventory_bloc.dart';

sealed class InventoryEvent extends Equatable {
  const InventoryEvent();

  @override
  List<Object?> get props => [];
}

final class LoadStockMovements extends InventoryEvent {
  const LoadStockMovements({this.productId});

  final String? productId;

  @override
  List<Object?> get props => [productId];
}

final class AdjustStockRequested extends InventoryEvent {
  const AdjustStockRequested({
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

final class MovementFilterChanged extends InventoryEvent {
  const MovementFilterChanged(this.filter);

  final MovementHistoryFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class ResetInventory extends InventoryEvent {
  const ResetInventory();
}
