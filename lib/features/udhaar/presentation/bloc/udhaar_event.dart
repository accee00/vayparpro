part of 'udhaar_bloc.dart';

sealed class UdhaarEvent extends Equatable {
  const UdhaarEvent();

  @override
  List<Object?> get props => [];
}

class LoadCustomers extends UdhaarEvent {
  const LoadCustomers();
}

class UdhaarSearchChanged extends UdhaarEvent {
  const UdhaarSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

class UdhaarFilterChanged extends UdhaarEvent {
  const UdhaarFilterChanged(this.filter);

  final UdhaarFilter filter;

  @override
  List<Object?> get props => [filter];
}

class SaveCustomerRequested extends UdhaarEvent {
  const SaveCustomerRequested({
    required this.customer,
    this.openingDue = 0,
    this.openingNote = '',
  });

  final Customer customer;
  final double openingDue;
  final String openingNote;

  @override
  List<Object?> get props => [customer, openingDue, openingNote];
}

class LoadCustomerLedger extends UdhaarEvent {
  const LoadCustomerLedger(this.customerId);

  final String customerId;

  @override
  List<Object?> get props => [customerId];
}

class RecordUdhaarEntryRequested extends UdhaarEvent {
  const RecordUdhaarEntryRequested({
    required this.customer,
    required this.type,
    required this.amount,
    this.paymentMode = UdhaarPaymentMode.none,
    this.note = '',
  });

  final Customer customer;
  final UdhaarEntryType type;
  final double amount;
  final UdhaarPaymentMode paymentMode;
  final String note;

  @override
  List<Object?> get props => [customer, type, amount, paymentMode, note];
}

/// Fetches a bill associated with an udhaar ledger entry via Clean Architecture.
class LoadUdhaarBillRequested extends UdhaarEvent {
  const LoadUdhaarBillRequested(this.billId);

  final String billId;

  @override
  List<Object?> get props => [billId];
}

/// Syncs a customer balance locally after Checkout or Bill Cancel completes.
class CustomerSynced extends UdhaarEvent {
  const CustomerSynced(this.customer);

  final Customer customer;

  @override
  List<Object?> get props => [customer];
}

class ResetUdhaar extends UdhaarEvent {
  const ResetUdhaar();
}
