import 'package:equatable/equatable.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Reason/category for every inventory stock change.
enum StockMovementType {
  opening('Opening stock', isRemoval: false),
  restock('Restock', isRemoval: false),
  sale('Sale', isRemoval: true),
  damaged('Damaged', isRemoval: true),
  expired('Expired', isRemoval: true),
  missing('Missing', isRemoval: true),
  adjustment('Manual adjust', isRemoval: false),
  returnSale('Sale return', isRemoval: false);

  const StockMovementType(this.label, {required this.isRemoval});

  final String label;
  final bool isRemoval;

  /// Types selectable from the manual Adjust Stock sheet.
  static const List<StockMovementType> manualTypes = [
    StockMovementType.restock,
    StockMovementType.adjustment,
    StockMovementType.damaged,
    StockMovementType.expired,
    StockMovementType.missing,
  ];

  static StockMovementType fromName(String? value) {
    return StockMovementType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => StockMovementType.adjustment,
    );
  }
}

/// Immutable audit record of a single stock quantity change.
class StockMovement extends Equatable {
  const StockMovement({
    this.id = '',
    this.storeId = '',
    required this.productId,
    required this.productName,
    required this.unit,
    required this.type,
    required this.quantityDelta,
    required this.previousStock,
    required this.newStock,
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String storeId;
  final String productId;
  final String productName;
  final ProductUnit unit;
  final StockMovementType type;
  final double quantityDelta;
  final double previousStock;
  final double newStock;
  final String note;
  final DateTime createdAt;

  bool get isIncrease => quantityDelta > 0;

  /// Formatted signed delta such as `+10 pcs` or `-2.5 kg`.
  String get formattedDelta {
    final sign = quantityDelta > 0 ? '+' : '-';
    return '$sign${Product.formatQuantity(quantityDelta.abs())} ${unit.symbol}';
  }

  String get formattedTransition =>
      '${Product.formatQuantity(previousStock)} → ${Product.formatQuantity(newStock)} ${unit.symbol}';

  StockMovement copyWith({
    String? id,
    String? storeId,
    String? productId,
    String? productName,
    ProductUnit? unit,
    StockMovementType? type,
    double? quantityDelta,
    double? previousStock,
    double? newStock,
    String? note,
    DateTime? createdAt,
  }) {
    return StockMovement(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      unit: unit ?? this.unit,
      type: type ?? this.type,
      quantityDelta: quantityDelta ?? this.quantityDelta,
      previousStock: previousStock ?? this.previousStock,
      newStock: newStock ?? this.newStock,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    storeId,
    productId,
    productName,
    unit,
    type,
    quantityDelta,
    previousStock,
    newStock,
    note,
    createdAt,
  ];
}
