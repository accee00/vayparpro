import 'package:equatable/equatable.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

enum BillStatus {
  completed('Completed'),
  cancelled('Cancelled');

  const BillStatus(this.label);

  final String label;

  static BillStatus fromName(String? value) {
    return BillStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => BillStatus.completed,
    );
  }
}

enum PaymentMode {
  cash('Cash'),
  upi('UPI'),
  split('Split'),
  udhaar('Udhaar');

  const PaymentMode(this.label);

  final String label;

  static PaymentMode fromName(String? value) {
    return PaymentMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => PaymentMode.cash,
    );
  }
}

/// Immutable snapshot of a billed product line stored inside [Bill].
class BillLineItem extends Equatable {
  const BillLineItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.productType,
    required this.unitPrice,
    required this.quantity,
    this.itemDiscountAmount = 0,
    required this.lineTotal,
  });

  final String productId;
  final String name;
  final ProductUnit unit;
  final ProductType productType;
  final double unitPrice;
  final double quantity;
  final double itemDiscountAmount;
  final double lineTotal;

  String get formattedQty =>
      '${Product.formatQuantity(quantity)} ${unit.symbol}';

  @override
  List<Object?> get props => [
    productId,
    name,
    unit,
    productType,
    unitPrice,
    quantity,
    itemDiscountAmount,
    lineTotal,
  ];
}

/// Completed or cancelled sales bill with full store, item, and payment snapshots.
class Bill extends Equatable {
  const Bill({
    this.id = '',
    this.storeId = '',
    required this.billNumber,
    this.status = BillStatus.completed,
    this.customerId = '',
    this.customerName = '',
    this.customerPhone = '',
    required this.storeName,
    this.storePhone = '',
    this.storeAddress = '',
    this.storeGstin = '',
    this.storeUpiId = '',
    this.storeUpiName = '',
    this.receiptFooter = 'Thank you for shopping with us!',
    required this.items,
    required this.subtotal,
    this.itemDiscountTotal = 0,
    this.billDiscountType = DiscountType.none,
    this.billDiscountValue = 0,
    this.billDiscountAmount = 0,
    required this.total,
    this.paymentMode = PaymentMode.cash,
    this.cashAmount = 0,
    this.upiAmount = 0,
    this.udhaarAmount = 0,
    this.upiConfirmed = false,
    this.cancelReason = '',
    required this.createdAt,
    required this.updatedAt,
    this.cancelledAt,
  });

  final String id;
  final String storeId;
  final String billNumber;
  final BillStatus status;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String storeName;
  final String storePhone;
  final String storeAddress;
  final String storeGstin;
  final String storeUpiId;
  final String storeUpiName;
  final String receiptFooter;
  final List<BillLineItem> items;
  final double subtotal;
  final double itemDiscountTotal;
  final DiscountType billDiscountType;
  final double billDiscountValue;
  final double billDiscountAmount;
  final double total;
  final PaymentMode paymentMode;
  final double cashAmount;
  final double upiAmount;
  final double udhaarAmount;
  final bool upiConfirmed;
  final String cancelReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? cancelledAt;

  bool get isCancelled => status == BillStatus.cancelled;
  double get totalDiscount => itemDiscountTotal + billDiscountAmount;
  double get paidNow => cashAmount + upiAmount;
  double get totalItemCount =>
      items.fold<double>(0, (sum, i) => sum + i.quantity);

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return billNumber.toLowerCase().contains(q) ||
        customerName.toLowerCase().contains(q) ||
        customerPhone.toLowerCase().contains(q) ||
        items.any((i) => i.name.toLowerCase().contains(q));
  }

  /// Plain-text receipt formatted cleanly for WhatsApp, SMS, or copy-paste.
  String toReceiptText() {
    final buf = StringBuffer()
      ..writeln(storeName.trim())
      ..writelnIfNotEmpty(storeAddress.trim())
      ..writelnIfNotEmpty(
        storePhone.trim().isEmpty ? '' : '+91 ${storePhone.trim()}',
      )
      ..writelnIfNotEmpty(
        storeGstin.trim().isEmpty
            ? ''
            : 'GSTIN: ${storeGstin.trim().toUpperCase()}',
      )
      ..writeln('----------------------------')
      ..writeln('Bill: $billNumber')
      ..writeln('Date: ${_fmtDate(createdAt)}');

    if (customerName.trim().isNotEmpty) {
      buf.writeln(
        'Customer: ${customerName.trim()}${customerPhone.trim().isNotEmpty ? ' (${customerPhone.trim()})' : ''}',
      );
    }
    if (isCancelled) {
      buf.writeln('*** CANCELLED ***');
      if (cancelReason.trim().isNotEmpty) {
        buf.writeln('Reason: ${cancelReason.trim()}');
      }
    }
    buf.writeln('----------------------------');
    for (final item in items) {
      buf.writeln(
        '${item.name} (${item.formattedQty} x ${Product.formatRupees(item.unitPrice)}) = ${Product.formatRupees(item.lineTotal)}',
      );
      if (item.itemDiscountAmount > 0.001) {
        buf.writeln('  Discount: -${Product.formatRupees(item.itemDiscountAmount)}');
      }
    }
    buf.writeln('----------------------------');
    buf.writeln('Subtotal: ${Product.formatRupees(subtotal)}');
    if (totalDiscount > 0.001) {
      buf.writeln('Discount: -${Product.formatRupees(totalDiscount)}');
    }
    buf.writeln('TOTAL: ${Product.formatRupees(total)}');
    buf.writeln('Payment: ${paymentMode.label}');
    if (cashAmount > 0) buf.writeln('  Cash: ${Product.formatRupees(cashAmount)}');
    if (upiAmount > 0) {
      buf.writeln(
        '  UPI: ${Product.formatRupees(upiAmount)}${upiConfirmed ? ' (Confirmed)' : ''}',
      );
    }
    if (udhaarAmount > 0) {
      buf.writeln('  Udhaar due: ${Product.formatRupees(udhaarAmount)}');
    }
    if (storeUpiId.trim().isNotEmpty) {
      buf.writeln('UPI ID: ${storeUpiId.trim()}');
    }
    buf.writeln('----------------------------');
    buf.writeln(
      receiptFooter.trim().isEmpty
          ? 'Thank you for shopping with us!'
          : receiptFooter.trim(),
    );
    return buf.toString();
  }

  static String _fmtDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '$d/$m/${dt.year} $h:$min $ap';
  }

  Bill copyWith({
    String? id,
    String? storeId,
    String? billNumber,
    BillStatus? status,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? storeName,
    String? storePhone,
    String? storeAddress,
    String? storeGstin,
    String? storeUpiId,
    String? storeUpiName,
    String? receiptFooter,
    List<BillLineItem>? items,
    double? subtotal,
    double? itemDiscountTotal,
    DiscountType? billDiscountType,
    double? billDiscountValue,
    double? billDiscountAmount,
    double? total,
    PaymentMode? paymentMode,
    double? cashAmount,
    double? upiAmount,
    double? udhaarAmount,
    bool? upiConfirmed,
    String? cancelReason,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? cancelledAt,
  }) {
    return Bill(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      billNumber: billNumber ?? this.billNumber,
      status: status ?? this.status,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      storeName: storeName ?? this.storeName,
      storePhone: storePhone ?? this.storePhone,
      storeAddress: storeAddress ?? this.storeAddress,
      storeGstin: storeGstin ?? this.storeGstin,
      storeUpiId: storeUpiId ?? this.storeUpiId,
      storeUpiName: storeUpiName ?? this.storeUpiName,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      itemDiscountTotal: itemDiscountTotal ?? this.itemDiscountTotal,
      billDiscountType: billDiscountType ?? this.billDiscountType,
      billDiscountValue: billDiscountValue ?? this.billDiscountValue,
      billDiscountAmount: billDiscountAmount ?? this.billDiscountAmount,
      total: total ?? this.total,
      paymentMode: paymentMode ?? this.paymentMode,
      cashAmount: cashAmount ?? this.cashAmount,
      upiAmount: upiAmount ?? this.upiAmount,
      udhaarAmount: udhaarAmount ?? this.udhaarAmount,
      upiConfirmed: upiConfirmed ?? this.upiConfirmed,
      cancelReason: cancelReason ?? this.cancelReason,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    storeId,
    billNumber,
    status,
    customerId,
    customerName,
    customerPhone,
    storeName,
    storePhone,
    storeAddress,
    storeGstin,
    storeUpiId,
    storeUpiName,
    receiptFooter,
    items,
    subtotal,
    itemDiscountTotal,
    billDiscountType,
    billDiscountValue,
    billDiscountAmount,
    total,
    paymentMode,
    cashAmount,
    upiAmount,
    udhaarAmount,
    upiConfirmed,
    cancelReason,
    createdAt,
    updatedAt,
    cancelledAt,
  ];
}

extension on StringBuffer {
  void writelnIfNotEmpty(String text) {
    if (text.isNotEmpty) writeln(text);
  }
}
