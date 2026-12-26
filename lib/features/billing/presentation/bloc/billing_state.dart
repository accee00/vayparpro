part of 'billing_bloc.dart';

enum BillingStatus {
  initial,
  loading,
  loaded,
  saving,
  completed,
  cancelled,
  failure,
}

enum BillHistoryFilter {
  all('All'),
  cash('Cash'),
  upi('UPI'),
  split('Split'),
  udhaar('Udhaar'),
  cancelled('Cancelled');

  const BillHistoryFilter(this.label);

  final String label;
}

class BillingState extends Equatable {
  const BillingState({
    this.status = BillingStatus.initial,
    this.cartItems = const [],
    this.billDiscountType = DiscountType.none,
    this.billDiscountValue = 0,
    this.customerName = '',
    this.customerPhone = '',
    this.bills = const [],
    this.searchQuery = '',
    this.activeFilter = BillHistoryFilter.all,
    this.lastCompletedBill,
    this.lastCancelledBill,
    this.lastUpdatedProducts = const [],
    this.lastUpdatedCustomer,
    this.errorMessage,
    this.successMessage,
  });

  final BillingStatus status;
  final List<CartItem> cartItems;
  final DiscountType billDiscountType;
  final double billDiscountValue;
  final String customerName;
  final String customerPhone;
  final List<Bill> bills;
  final String searchQuery;
  final BillHistoryFilter activeFilter;
  final Bill? lastCompletedBill;
  final Bill? lastCancelledBill;
  final List<Product> lastUpdatedProducts;
  final Customer? lastUpdatedCustomer;
  final String? errorMessage;
  final String? successMessage;

  bool get isLoading => status == BillingStatus.loading;
  bool get isSaving => status == BillingStatus.saving;
  bool get isCartEmpty => cartItems.isEmpty;

  /// Count of distinct line items in the cart (used by nav bar badge).
  int get cartLineCount => cartItems.length;

  /// Sum of gross prices before any discounts.
  double get subtotal =>
      cartItems.fold<double>(0, (sum, i) => sum + i.grossAmount);

  /// Sum of product + cart line-level discounts.
  double get itemDiscountTotal =>
      cartItems.fold<double>(0, (sum, i) => sum + i.totalDiscountAmount);

  /// Net cart amount after line-level discounts before bill discount.
  double get afterItemDiscounts =>
      (subtotal - itemDiscountTotal).clamp(0, double.infinity).toDouble();

  /// Bill-level discount in rupees.
  double get billDiscountAmount {
    if (afterItemDiscounts <= 0 || billDiscountValue <= 0) return 0;
    final raw = switch (billDiscountType) {
      DiscountType.none => 0.0,
      DiscountType.percent =>
        afterItemDiscounts * (billDiscountValue.clamp(0, 100) / 100),
      DiscountType.flat => billDiscountValue,
    };
    return raw.clamp(0, afterItemDiscounts).toDouble();
  }

  /// Final payable amount rounded to 2 decimal places.
  double get grandTotal => double.parse(
    (afterItemDiscounts - billDiscountAmount)
        .clamp(0, double.infinity)
        .toStringAsFixed(2),
  );

  List<Bill> get filteredBills {
    return bills
        .where((b) {
          if (!b.matchesQuery(searchQuery)) return false;
          return switch (activeFilter) {
            BillHistoryFilter.all => true,
            BillHistoryFilter.cash =>
              !b.isCancelled && b.paymentMode == PaymentMode.cash,
            BillHistoryFilter.upi =>
              !b.isCancelled && b.paymentMode == PaymentMode.upi,
            BillHistoryFilter.split =>
              !b.isCancelled && b.paymentMode == PaymentMode.split,
            BillHistoryFilter.udhaar => !b.isCancelled && b.udhaarAmount > 0,
            BillHistoryFilter.cancelled => b.isCancelled,
          };
        })
        .toList(growable: false);
  }

  double get todaySalesTotal {
    final now = DateTime.now();
    return bills
        .where(
          (b) =>
              !b.isCancelled &&
              b.createdAt.year == now.year &&
              b.createdAt.month == now.month &&
              b.createdAt.day == now.day,
        )
        .fold<double>(0, (sum, b) => sum + b.total);
  }

  int get completedBillsCount => bills.where((b) => !b.isCancelled).length;

  BillingState copyWith({
    BillingStatus? status,
    List<CartItem>? cartItems,
    DiscountType? billDiscountType,
    double? billDiscountValue,
    String? customerName,
    String? customerPhone,
    List<Bill>? bills,
    String? searchQuery,
    BillHistoryFilter? activeFilter,
    Bill? lastCompletedBill,
    Bill? lastCancelledBill,
    List<Product>? lastUpdatedProducts,
    Customer? lastUpdatedCustomer,
    bool clearUpdatedCustomer = false,
    String? errorMessage,
    String? successMessage,
  }) {
    return BillingState(
      status: status ?? this.status,
      cartItems: cartItems ?? this.cartItems,
      billDiscountType: billDiscountType ?? this.billDiscountType,
      billDiscountValue: billDiscountValue ?? this.billDiscountValue,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      bills: bills ?? this.bills,
      searchQuery: searchQuery ?? this.searchQuery,
      activeFilter: activeFilter ?? this.activeFilter,
      lastCompletedBill: lastCompletedBill ?? this.lastCompletedBill,
      lastCancelledBill: lastCancelledBill ?? this.lastCancelledBill,
      lastUpdatedProducts: lastUpdatedProducts ?? this.lastUpdatedProducts,
      lastUpdatedCustomer: clearUpdatedCustomer
          ? null
          : (lastUpdatedCustomer ?? this.lastUpdatedCustomer),
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    cartItems,
    billDiscountType,
    billDiscountValue,
    customerName,
    customerPhone,
    bills,
    searchQuery,
    activeFilter,
    lastCompletedBill,
    lastCancelledBill,
    lastUpdatedProducts,
    lastUpdatedCustomer,
    errorMessage,
    successMessage,
  ];
}
