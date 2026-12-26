import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class BillModel extends Bill {
  const BillModel({
    super.id,
    super.storeId,
    required super.billNumber,
    super.status,
    super.customerId,
    super.customerName,
    super.customerPhone,
    required super.storeName,
    super.storePhone,
    super.storeAddress,
    super.storeGstin,
    super.storeUpiId,
    super.storeUpiName,
    super.receiptFooter,
    required super.items,
    required super.subtotal,
    super.itemDiscountTotal,
    super.billDiscountType,
    super.billDiscountValue,
    super.billDiscountAmount,
    required super.total,
    super.paymentMode,
    super.cashAmount,
    super.upiAmount,
    super.udhaarAmount,
    super.upiConfirmed,
    super.cancelReason,
    required super.createdAt,
    required super.updatedAt,
    super.cancelledAt,
  });

  factory BillModel.fromEntity(Bill b) {
    return BillModel(
      id: b.id,
      storeId: b.storeId,
      billNumber: b.billNumber,
      status: b.status,
      customerId: b.customerId,
      customerName: b.customerName,
      customerPhone: b.customerPhone,
      storeName: b.storeName,
      storePhone: b.storePhone,
      storeAddress: b.storeAddress,
      storeGstin: b.storeGstin,
      storeUpiId: b.storeUpiId,
      storeUpiName: b.storeUpiName,
      receiptFooter: b.receiptFooter,
      items: List<BillLineItem>.from(b.items),
      subtotal: b.subtotal,
      itemDiscountTotal: b.itemDiscountTotal,
      billDiscountType: b.billDiscountType,
      billDiscountValue: b.billDiscountValue,
      billDiscountAmount: b.billDiscountAmount,
      total: b.total,
      paymentMode: b.paymentMode,
      cashAmount: b.cashAmount,
      upiAmount: b.upiAmount,
      udhaarAmount: b.udhaarAmount,
      upiConfirmed: b.upiConfirmed,
      cancelReason: b.cancelReason,
      createdAt: b.createdAt,
      updatedAt: b.updatedAt,
      cancelledAt: b.cancelledAt,
    );
  }

  factory BillModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = <BillLineItem>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          final m = Map<String, dynamic>.from(entry);
          final type = ProductType.fromName(m['productType'] as String?);
          items.add(
            BillLineItem(
              productId: (m['productId'] as String?) ?? '',
              name: (m['name'] as String?) ?? '',
              unit: ProductUnit.fromName(
                m['unit'] as String?,
                fallbackType: type,
              ),
              productType: type,
              unitPrice: _toDouble(m['unitPrice']),
              quantity: _toDouble(m['quantity']),
              itemDiscountAmount: _toDouble(m['itemDiscountAmount']),
              lineTotal: _toDouble(m['lineTotal']),
            ),
          );
        }
      }
    }

    return BillModel(
      id: (json['id'] as String?) ?? '',
      storeId: (json['storeId'] as String?) ?? '',
      billNumber: (json['billNumber'] as String?) ?? '',
      status: BillStatus.fromName(json['status'] as String?),
      customerId: (json['customerId'] as String?) ?? '',
      customerName: (json['customerName'] as String?) ?? '',
      customerPhone: (json['customerPhone'] as String?) ?? '',
      storeName: (json['storeName'] as String?) ?? 'Store',
      storePhone: (json['storePhone'] as String?) ?? '',
      storeAddress: (json['storeAddress'] as String?) ?? '',
      storeGstin: (json['storeGstin'] as String?) ?? '',
      storeUpiId: (json['storeUpiId'] as String?) ?? '',
      storeUpiName: (json['storeUpiName'] as String?) ?? '',
      receiptFooter:
          (json['receiptFooter'] as String?) ??
          'Thank you for shopping with us!',
      items: items,
      subtotal: _toDouble(json['subtotal']),
      itemDiscountTotal: _toDouble(json['itemDiscountTotal']),
      billDiscountType: DiscountType.fromName(
        json['billDiscountType'] as String?,
      ),
      billDiscountValue: _toDouble(json['billDiscountValue']),
      billDiscountAmount: _toDouble(json['billDiscountAmount']),
      total: _toDouble(json['total']),
      paymentMode: PaymentMode.fromName(json['paymentMode'] as String?),
      cashAmount: _toDouble(json['cashAmount']),
      upiAmount: _toDouble(json['upiAmount']),
      udhaarAmount: _toDouble(json['udhaarAmount']),
      upiConfirmed: (json['upiConfirmed'] as bool?) ?? false,
      cancelReason: (json['cancelReason'] as String?) ?? '',
      createdAt: _toDateTime(json['createdAt']) ?? DateTime.now(),
      updatedAt: _toDateTime(json['updatedAt']) ?? DateTime.now(),
      cancelledAt: _toDateTime(json['cancelledAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final maxDiscount = billDiscountType == DiscountType.percent
        ? 100.0
        : 10000000.0;

    return {
      'id': id,
      'storeId': storeId,
      'billNumber': billNumber.trim(),
      'status': status.name,
      if (customerId.trim().isNotEmpty) 'customerId': customerId.trim(),
      'customerName': customerName.trim(),
      'customerPhone': customerPhone.trim(),
      'storeName': storeName.trim().isEmpty ? 'Store' : storeName.trim(),
      'storePhone': storePhone.trim(),
      'storeAddress': storeAddress.trim(),
      'storeGstin': storeGstin.trim().toUpperCase(),
      'storeUpiId': storeUpiId.trim(),
      'storeUpiName': storeUpiName.trim(),
      'receiptFooter': receiptFooter.trim(),
      'items': [
        for (final item in items)
          {
            'productId': item.productId,
            'name': item.name.trim(),
            'unit': item.unit.name,
            'productType': item.productType.name,
            'unitPrice': item.unitPrice.clamp(0, 10000000).toDouble(),
            'quantity': item.quantity.clamp(0.001, 10000000).toDouble(),
            'itemDiscountAmount': item.itemDiscountAmount
                .clamp(0, 10000000)
                .toDouble(),
            'lineTotal': item.lineTotal.clamp(0, 10000000).toDouble(),
          },
      ],
      'subtotal': subtotal.clamp(0, 10000000).toDouble(),
      'itemDiscountTotal': itemDiscountTotal.clamp(0, 10000000).toDouble(),
      'billDiscountType': billDiscountType.name,
      'billDiscountValue': billDiscountType == DiscountType.none
          ? 0.0
          : billDiscountValue.clamp(0, maxDiscount).toDouble(),
      'billDiscountAmount': billDiscountAmount.clamp(0, 10000000).toDouble(),
      'total': total.clamp(0, 10000000).toDouble(),
      'paymentMode': paymentMode.name,
      'cashAmount': cashAmount.clamp(0, 10000000).toDouble(),
      'upiAmount': upiAmount.clamp(0, 10000000).toDouble(),
      'udhaarAmount': udhaarAmount.clamp(0, 10000000).toDouble(),
      'upiConfirmed': upiConfirmed,
      'cancelReason': cancelReason.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'cancelledAt': cancelledAt != null
          ? Timestamp.fromDate(cancelledAt!)
          : null,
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
