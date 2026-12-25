import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class ProductModel extends Product {
  const ProductModel({
    super.id,
    super.storeId,
    required super.name,
    super.category,
    super.barcodes,
    super.productType,
    super.unit,
    super.purchasePrice,
    super.sellingPrice,
    super.mrp,
    super.discountType,
    super.discountValue,
    super.stockQuantity,
    super.lowStockThreshold,
    super.isActive,
    super.imageUrl,
    super.createdAt,
    super.updatedAt,
  });

  factory ProductModel.fromEntity(Product product) {
    return ProductModel(
      id: product.id,
      storeId: product.storeId,
      name: product.name,
      category: product.category,
      barcodes: List<String>.from(product.barcodes),
      productType: product.productType,
      unit: product.unit,
      purchasePrice: product.purchasePrice,
      sellingPrice: product.sellingPrice,
      mrp: product.mrp,
      discountType: product.discountType,
      discountValue: product.discountValue,
      stockQuantity: product.stockQuantity,
      lowStockThreshold: product.lowStockThreshold,
      isActive: product.isActive,
      imageUrl: product.imageUrl,
      createdAt: product.createdAt,
      updatedAt: product.updatedAt,
    );
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final type = ProductType.fromName(json['productType'] as String?);
    final rawBarcodes = json['barcodes'];
    final barcodes = rawBarcodes is List
        ? rawBarcodes
              .whereType<String>()
              .map((b) => b.trim())
              .where((b) => b.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return ProductModel(
      id: (json['id'] as String?) ?? '',
      storeId: (json['storeId'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      barcodes: barcodes,
      productType: type,
      unit: ProductUnit.fromName(json['unit'] as String?, fallbackType: type),
      purchasePrice: _toDouble(json['purchasePrice']),
      sellingPrice: _toDouble(json['sellingPrice']),
      mrp: _toDouble(json['mrp']),
      discountType: DiscountType.fromName(json['discountType'] as String?),
      discountValue: _toDouble(json['discountValue']),
      stockQuantity: _toDouble(json['stockQuantity']),
      lowStockThreshold: _toDouble(json['lowStockThreshold']),
      isActive: (json['isActive'] as bool?) ?? true,
      imageUrl: (json['imageUrl'] as String?) ?? '',
      createdAt: _toDateTime(json['createdAt']),
      updatedAt: _toDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final now = DateTime.now();
    final created = createdAt ?? now;
    final updated = updatedAt ?? now;
    final validUnit = unit.type == productType
        ? unit
        : ProductUnit.defaultFor(productType);
    final maxDiscount = discountType == DiscountType.percent
        ? 100.0
        : 10000000.0;

    return {
      'id': id,
      'storeId': storeId,
      'name': name.trim(),
      'category': category.trim(),
      'barcodes': barcodes,
      'productType': productType.name,
      'unit': validUnit.name,
      'purchasePrice': purchasePrice.clamp(0, 10000000).toDouble(),
      'sellingPrice': sellingPrice.clamp(0, 10000000).toDouble(),
      'mrp': mrp.clamp(0, 10000000).toDouble(),
      'discountType': discountType.name,
      'discountValue': discountType == DiscountType.none
          ? 0.0
          : discountValue.clamp(0, maxDiscount).toDouble(),
      'stockQuantity': stockQuantity.clamp(0, 10000000).toDouble(),
      'lowStockThreshold': lowStockThreshold.clamp(0, 10000000).toDouble(),
      'isActive': isActive,
      'imageUrl': imageUrl.trim(),
      'createdAt': Timestamp.fromDate(created),
      'updatedAt': Timestamp.fromDate(updated),
    };
  }

  @override
  ProductModel copyWith({
    String? id,
    String? storeId,
    String? name,
    String? category,
    List<String>? barcodes,
    ProductType? productType,
    ProductUnit? unit,
    double? purchasePrice,
    double? sellingPrice,
    double? mrp,
    DiscountType? discountType,
    double? discountValue,
    double? stockQuantity,
    double? lowStockThreshold,
    bool? isActive,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      category: category ?? this.category,
      barcodes: barcodes ?? this.barcodes,
      productType: productType ?? this.productType,
      unit: unit ?? this.unit,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      mrp: mrp ?? this.mrp,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isActive: isActive ?? this.isActive,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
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
