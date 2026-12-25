import 'package:equatable/equatable.dart';

/// How a product is stocked and billed.
enum ProductType {
  packaged('Packaged'),
  loose('Loose');

  const ProductType(this.label);

  final String label;

  static ProductType fromName(String? value) {
    return ProductType.values.firstWhere(
      (t) => t.name == value || t.label.toLowerCase() == value?.toLowerCase(),
      orElse: () => ProductType.packaged,
    );
  }
}

/// Supported units for packaged and loose products.
enum ProductUnit {
  pcs('pcs', 'Piece', ProductType.packaged, allowsFraction: false),
  pack('pack', 'Pack', ProductType.packaged, allowsFraction: false),
  g('g', 'Gram', ProductType.loose, allowsFraction: true),
  kg('kg', 'Kilogram', ProductType.loose, allowsFraction: true),
  ml('ml', 'Millilitre', ProductType.loose, allowsFraction: true),
  l('l', 'Litre', ProductType.loose, allowsFraction: true);

  const ProductUnit(
    this.symbol,
    this.label,
    this.type, {
    required this.allowsFraction,
  });

  final String symbol;
  final String label;
  final ProductType type;
  final bool allowsFraction;

  static List<ProductUnit> unitsFor(ProductType type) =>
      ProductUnit.values.where((u) => u.type == type).toList(growable: false);

  static ProductUnit defaultFor(ProductType type) =>
      type == ProductType.packaged ? ProductUnit.pcs : ProductUnit.kg;

  static ProductUnit fromName(String? value, {ProductType? fallbackType}) {
    for (final unit in ProductUnit.values) {
      if (unit.name == value || unit.symbol == value) {
        return unit;
      }
    }
    return defaultFor(fallbackType ?? ProductType.packaged);
  }
}

/// Item-level discount type configured on a product.
enum DiscountType {
  none('None'),
  percent('%'),
  flat('₹');

  const DiscountType(this.label);

  final String label;

  static DiscountType fromName(String? value) {
    return DiscountType.values.firstWhere(
      (d) => d.name == value,
      orElse: () => DiscountType.none,
    );
  }
}

/// A catalogue item in a store (supports both packaged & loose goods).
class Product extends Equatable {
  const Product({
    this.id = '',
    this.storeId = '',
    required this.name,
    this.category = '',
    this.barcodes = const [],
    this.productType = ProductType.packaged,
    this.unit = ProductUnit.pcs,
    this.purchasePrice = 0,
    this.sellingPrice = 0,
    this.mrp = 0,
    this.discountType = DiscountType.none,
    this.discountValue = 0,
    this.stockQuantity = 0,
    this.lowStockThreshold = 0,
    this.isActive = true,
    this.imageUrl = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String storeId;
  final String name;
  final String category;
  final List<String> barcodes;
  final ProductType productType;
  final ProductUnit unit;
  final double purchasePrice;
  final double sellingPrice;
  final double mrp;
  final DiscountType discountType;
  final double discountValue;
  final double stockQuantity;
  final double lowStockThreshold;
  final bool isActive;
  final String imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Absolute discount per unit calculated from [sellingPrice].
  double get discountAmount {
    if (sellingPrice <= 0 || discountValue <= 0) return 0;
    final raw = switch (discountType) {
      DiscountType.none => 0.0,
      DiscountType.percent => sellingPrice * (discountValue.clamp(0, 100) / 100),
      DiscountType.flat => discountValue,
    };
    return raw.clamp(0, sellingPrice).toDouble();
  }

  /// Final selling price per unit after product discount.
  double get effectivePrice =>
      (sellingPrice - discountAmount).clamp(0, double.infinity).toDouble();

  /// True when a valid non-zero discount applies.
  bool get hasDiscount => discountAmount > 0.001;

  /// Gross margin per unit when [purchasePrice] is set.
  double get marginPerUnit => effectivePrice - purchasePrice;

  /// True when stock is completely depleted (for active products).
  bool get isOutOfStock => isActive && stockQuantity <= 0;

  /// True when stock is at or below [lowStockThreshold] (for active products).
  bool get isLowStock =>
      isActive &&
      stockQuantity > 0 &&
      lowStockThreshold > 0 &&
      stockQuantity <= lowStockThreshold;

  /// Inventory value based on purchase cost (falls back to selling price if cost is 0).
  double get inventoryValue {
    if (!isActive || stockQuantity <= 0) return 0;
    final basis = purchasePrice > 0 ? purchasePrice : sellingPrice;
    return basis * stockQuantity;
  }

  /// Price calculation for full or partial quantities (e.g. `0.25` kg, `3` pcs).
  double calculatePriceForQuantity(double quantity) {
    if (quantity <= 0) return 0;
    return effectivePrice * quantity;
  }

  /// Human-friendly stock string such as `12 pcs` or `2.5 kg`.
  String get formattedStock => '${formatQuantity(stockQuantity)} ${unit.symbol}';

  /// Formats a quantity trimming unnecessary trailing decimals.
  static String formatQuantity(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  /// Formats a currency value in rupees with minimal decimals.
  static String formatRupees(double value) {
    final abs = value.abs();
    final formatted = abs == abs.roundToDouble()
        ? abs.toInt().toString()
        : abs.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
    return '${value < 0 ? '-' : ''}₹$formatted';
  }

  /// Checks whether this product matches a user search query.
  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (name.toLowerCase().contains(q)) return true;
    if (category.toLowerCase().contains(q)) return true;
    return barcodes.any((b) => b.toLowerCase().contains(q));
  }

  Product copyWith({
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
    return Product(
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

  @override
  List<Object?> get props => [
    id,
    storeId,
    name,
    category,
    barcodes,
    productType,
    unit,
    purchasePrice,
    sellingPrice,
    mrp,
    discountType,
    discountValue,
    stockQuantity,
    lowStockThreshold,
    isActive,
    imageUrl,
    createdAt,
    updatedAt,
  ];
}
