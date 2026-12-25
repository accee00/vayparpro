import 'package:equatable/equatable.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Active cart line item before checkout, supporting packaged integer counts,
/// loose decimal quantities (e.g. `0.25` kg), product discount, and an optional
/// extra item-level discount at billing time.
class CartItem extends Equatable {
  const CartItem({
    required this.product,
    required this.quantity,
    this.extraDiscountType = DiscountType.none,
    this.extraDiscountValue = 0,
  });

  final Product product;
  final double quantity;
  final DiscountType extraDiscountType;
  final double extraDiscountValue;

  /// Gross line amount before any discounts (`sellingPrice * quantity`).
  double get grossAmount => product.sellingPrice * quantity;

  /// Product-configured discount multiplied by [quantity].
  double get productDiscountTotal => product.discountAmount * quantity;

  /// Subtotal after product discount before checkout extra discount.
  double get afterProductDiscount =>
      (grossAmount - productDiscountTotal).clamp(0, double.infinity).toDouble();

  /// Extra item-level discount applied inside the cart.
  double get extraDiscountAmount {
    if (afterProductDiscount <= 0 || extraDiscountValue <= 0) return 0;
    final raw = switch (extraDiscountType) {
      DiscountType.none => 0.0,
      DiscountType.percent =>
        afterProductDiscount * (extraDiscountValue.clamp(0, 100) / 100),
      DiscountType.flat => extraDiscountValue,
    };
    return raw.clamp(0, afterProductDiscount).toDouble();
  }

  /// Total discount on this line item (product + extra cart discount).
  double get totalDiscountAmount =>
      (productDiscountTotal + extraDiscountAmount)
          .clamp(0, grossAmount)
          .toDouble();

  /// Final net payable amount for this line item.
  double get lineTotal =>
      (grossAmount - totalDiscountAmount).clamp(0, double.infinity).toDouble();

  String get formattedQuantity =>
      '${Product.formatQuantity(quantity)} ${product.unit.symbol}';

  bool get exceedsStock => quantity > product.stockQuantity;

  CartItem copyWith({
    Product? product,
    double? quantity,
    DiscountType? extraDiscountType,
    double? extraDiscountValue,
  }) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      extraDiscountType: extraDiscountType ?? this.extraDiscountType,
      extraDiscountValue: extraDiscountValue ?? this.extraDiscountValue,
    );
  }

  @override
  List<Object?> get props => [
    product,
    quantity,
    extraDiscountType,
    extraDiscountValue,
  ];
}
