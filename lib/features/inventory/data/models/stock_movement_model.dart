import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class StockMovementModel extends StockMovement {
  const StockMovementModel({
    super.id,
    super.storeId,
    required super.productId,
    required super.productName,
    required super.unit,
    required super.type,
    required super.quantityDelta,
    required super.previousStock,
    required super.newStock,
    super.note,
    required super.createdAt,
  });

  factory StockMovementModel.fromJson(Map<String, dynamic> json) {
    return StockMovementModel(
      id: (json['id'] as String?) ?? '',
      storeId: (json['storeId'] as String?) ?? '',
      productId: (json['productId'] as String?) ?? '',
      productName: (json['productName'] as String?) ?? '',
      unit: ProductUnit.fromName(json['unit'] as String?),
      type: StockMovementType.fromName(json['type'] as String?),
      quantityDelta: _toDouble(json['quantityDelta']),
      previousStock: _toDouble(json['previousStock']),
      newStock: _toDouble(json['newStock']),
      note: (json['note'] as String?) ?? '',
      createdAt: _toDateTime(json['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storeId': storeId,
      'productId': productId,
      'productName': productName.trim(),
      'unit': unit.name,
      'type': type.name,
      'quantityDelta': quantityDelta.clamp(-10000000, 10000000).toDouble(),
      'previousStock': previousStock.clamp(0, 10000000).toDouble(),
      'newStock': newStock.clamp(0, 10000000).toDouble(),
      'note': note.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
