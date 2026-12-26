part of 'billing_bloc.dart';

sealed class BillingEvent extends Equatable {
  const BillingEvent();

  @override
  List<Object?> get props => [];
}

final class LoadBills extends BillingEvent {
  const LoadBills({this.force = false});

  final bool force;

  @override
  List<Object?> get props => [force];
}

final class AddProductToCart extends BillingEvent {
  const AddProductToCart(this.product, {this.quantity});

  final Product product;
  final double? quantity;

  @override
  List<Object?> get props => [product, quantity];
}

final class UpdateCartItemQuantity extends BillingEvent {
  const UpdateCartItemQuantity({
    required this.productId,
    required this.quantity,
  });

  final String productId;
  final double quantity;

  @override
  List<Object?> get props => [productId, quantity];
}

final class UpdateCartItemDiscount extends BillingEvent {
  const UpdateCartItemDiscount({
    required this.productId,
    required this.discountType,
    required this.discountValue,
  });

  final String productId;
  final DiscountType discountType;
  final double discountValue;

  @override
  List<Object?> get props => [productId, discountType, discountValue];
}

final class RemoveCartItem extends BillingEvent {
  const RemoveCartItem(this.productId);

  final String productId;

  @override
  List<Object?> get props => [productId];
}

final class UpdateBillDiscount extends BillingEvent {
  const UpdateBillDiscount({
    required this.discountType,
    required this.discountValue,
  });

  final DiscountType discountType;
  final double discountValue;

  @override
  List<Object?> get props => [discountType, discountValue];
}

final class UpdateCartCustomer extends BillingEvent {
  const UpdateCartCustomer({required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  List<Object?> get props => [name, phone];
}

final class ClearCart extends BillingEvent {
  const ClearCart();
}

final class CompleteBillRequested extends BillingEvent {
  const CompleteBillRequested({
    required this.storeProfile,
    required this.productsById,
    required this.paymentMode,
    required this.cashAmount,
    required this.upiAmount,
    required this.udhaarAmount,
    required this.upiConfirmed,
    this.customerId = '',
    this.customerName,
    this.customerPhone,
  });

  final StoreProfile storeProfile;
  final Map<String, Product> productsById;
  final PaymentMode paymentMode;
  final double cashAmount;
  final double upiAmount;
  final double udhaarAmount;
  final bool upiConfirmed;
  final String customerId;
  final String? customerName;
  final String? customerPhone;

  @override
  List<Object?> get props => [
    storeProfile,
    productsById,
    paymentMode,
    cashAmount,
    upiAmount,
    udhaarAmount,
    upiConfirmed,
    customerId,
    customerName,
    customerPhone,
  ];
}

final class CancelBillRequested extends BillingEvent {
  const CancelBillRequested({
    required this.bill,
    required this.reason,
    required this.productsById,
  });

  final Bill bill;
  final String reason;
  final Map<String, Product> productsById;

  @override
  List<Object?> get props => [bill, reason, productsById];
}

final class BillSearchChanged extends BillingEvent {
  const BillSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class BillFilterChanged extends BillingEvent {
  const BillFilterChanged(this.filter);

  final BillHistoryFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class ResetBilling extends BillingEvent {
  const ResetBilling();
}
