import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

class RecordUdhaarEntryUseCase {
  const RecordUdhaarEntryUseCase(this._repository);

  final UdhaarRepository _repository;

  Future<Either<Failure, RecordUdhaarResult>> call({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  }) => _repository.recordEntry(
    customer: customer,
    type: type,
    amount: amount,
    paymentMode: paymentMode,
    note: note,
  );
}
