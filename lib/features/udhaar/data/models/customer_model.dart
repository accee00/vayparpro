import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';

class CustomerModel extends Customer {
  const CustomerModel({
    super.id,
    super.storeId,
    required super.name,
    super.phone,
    super.totalDue,
    super.note,
    super.lastActivityAt,
    super.createdAt,
    super.updatedAt,
  });

  factory CustomerModel.fromEntity(Customer c) {
    return CustomerModel(
      id: c.id,
      storeId: c.storeId,
      name: c.name,
      phone: c.phone,
      totalDue: c.totalDue,
      note: c.note,
      lastActivityAt: c.lastActivityAt,
      createdAt: c.createdAt,
      updatedAt: c.updatedAt,
    );
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['id'] as String? ?? '',
      storeId: json['storeId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      totalDue: (json['totalDue'] as num?)?.toDouble() ?? 0,
      note: json['note'] as String? ?? '',
      lastActivityAt: _parseTimestamp(json['lastActivityAt']),
      createdAt: _parseTimestamp(json['createdAt']),
      updatedAt: _parseTimestamp(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    final now = DateTime.now();
    return {
      'id': id,
      'storeId': storeId,
      'name': name.trim(),
      'phone': Customer.normalizePhone(phone),
      'totalDue': totalDue,
      'note': note.trim(),
      'lastActivityAt': Timestamp.fromDate(lastActivityAt ?? now),
      'createdAt': Timestamp.fromDate(createdAt ?? now),
      'updatedAt': Timestamp.fromDate(updatedAt ?? now),
    };
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
