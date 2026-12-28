import 'package:equatable/equatable.dart';

/// A store customer with a cumulative running udhaar balance (`totalDue`).
class Customer extends Equatable {
  const Customer({
    this.id = '',
    this.storeId = '',
    required this.name,
    this.phone = '',
    this.totalDue = 0,
    this.note = '',
    this.lastActivityAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String storeId;
  final String name;
  final String phone;
  final double totalDue;
  final String note;
  final DateTime? lastActivityAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasDue => totalDue > 0.001;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || phone.toLowerCase().contains(q);
  }

  /// Normalizes phone strings to a canonical 10-digit Indian mobile number
  /// when possible (strips `+91`, leading `0`, spaces, and dashes).
  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  /// Returns true when [raw] normalizes to exactly 10 digits.
  static bool isValidPhone(String raw) => normalizePhone(raw).length == 10;

  Customer copyWith({
    String? id,
    String? storeId,
    String? name,
    String? phone,
    double? totalDue,
    String? note,
    DateTime? lastActivityAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      totalDue: totalDue ?? this.totalDue,
      note: note ?? this.note,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    storeId,
    name,
    phone,
    totalDue,
    note,
    lastActivityAt,
    createdAt,
    updatedAt,
  ];
}
