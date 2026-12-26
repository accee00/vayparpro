import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';

class RecordUdhaarResult extends Equatable {
  const RecordUdhaarResult({
    required this.customer,
    required this.entry,
  });

  final Customer customer;
  final UdhaarEntry entry;

  @override
  List<Object?> get props => [customer, entry];
}

abstract interface class UdhaarRepository {
  Future<Either<Failure, List<Customer>>> getCustomers();

  Future<Either<Failure, Customer>> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  });

  Future<Either<Failure, List<UdhaarEntry>>> getEntries({String? customerId});

  Future<Either<Failure, RecordUdhaarResult>> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  });
}
