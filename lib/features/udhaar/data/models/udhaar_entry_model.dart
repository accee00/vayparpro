import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';

class UdhaarEntryModel extends UdhaarEntry {
  const UdhaarEntryModel({
    super.id,
    super.storeId,
    required super.customerId,
    required super.customerName,
    required super.type,
    required super.amountDelta,
    required super.previousDue,
    required super.newDue,
    super.paymentMode,
    super.billId,
    super.billNumber,
    super.note,
    required super.createdAt,
  });

  factory UdhaarEntryModel.fromJson(Map<String, dynamic> json) {
    return UdhaarEntryModel(
      id: json['id'] as String? ?? '',
      storeId: json['storeId'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      type: UdhaarEntryType.fromName(json['type'] as String?),
      amountDelta: (json['amountDelta'] as num?)?.toDouble() ?? 0,
      previousDue: (json['previousDue'] as num?)?.toDouble() ?? 0,
      newDue: (json['newDue'] as num?)?.toDouble() ?? 0,
      paymentMode: UdhaarPaymentMode.fromName(json['paymentMode'] as String?),
      billId: json['billId'] as String? ?? '',
      billNumber: json['billNumber'] as String? ?? '',
      note: json['note'] as String? ?? '',
      createdAt: _parseTimestamp(json['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'storeId': storeId,
      'customerId': customerId,
      'customerName': customerName.trim(),
      'type': type.name,
      'amountDelta': amountDelta,
      'previousDue': previousDue,
      'newDue': newDue,
      'paymentMode': paymentMode.name,
      'billId': billId,
      'billNumber': billNumber,
      'note': note.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
