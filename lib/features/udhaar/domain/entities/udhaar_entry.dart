import 'package:equatable/equatable.dart';

enum UdhaarEntryType {
  credit('Udhaar bill'),
  manualCredit('Added udhaar'),
  payment('Payment received'),
  billCancel('Bill cancelled');

  const UdhaarEntryType(this.label);

  final String label;

  bool get increasesDue =>
      this == UdhaarEntryType.credit || this == UdhaarEntryType.manualCredit;

  static UdhaarEntryType fromName(String? value) {
    return UdhaarEntryType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => UdhaarEntryType.credit,
    );
  }
}

enum UdhaarPaymentMode {
  none('—'),
  cash('Cash'),
  upi('UPI');

  const UdhaarPaymentMode(this.label);

  final String label;

  static UdhaarPaymentMode fromName(String? value) {
    return UdhaarPaymentMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => UdhaarPaymentMode.none,
    );
  }
}

/// Append-only ledger record capturing every change to a customer's udhaar due.
class UdhaarEntry extends Equatable {
  const UdhaarEntry({
    this.id = '',
    this.storeId = '',
    required this.customerId,
    required this.customerName,
    required this.type,
    required this.amountDelta,
    required this.previousDue,
    required this.newDue,
    this.paymentMode = UdhaarPaymentMode.none,
    this.billId = '',
    this.billNumber = '',
    this.note = '',
    required this.createdAt,
  });

  final String id;
  final String storeId;
  final String customerId;
  final String customerName;
  final UdhaarEntryType type;
  final double amountDelta;
  final double previousDue;
  final double newDue;
  final UdhaarPaymentMode paymentMode;
  final String billId;
  final String billNumber;
  final String note;
  final DateTime createdAt;

  bool get isCredit => amountDelta > 0;
  double get absAmount => amountDelta.abs();

  @override
  List<Object?> get props => [
    id,
    storeId,
    customerId,
    customerName,
    type,
    amountDelta,
    previousDue,
    newDue,
    paymentMode,
    billId,
    billNumber,
    note,
    createdAt,
  ];
}
