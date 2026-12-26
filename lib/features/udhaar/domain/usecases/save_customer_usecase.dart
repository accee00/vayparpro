import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

class SaveCustomerUseCase {
  const SaveCustomerUseCase(this._repository);

  final UdhaarRepository _repository;

  Future<Either<Failure, Customer>> call({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  }) => _repository.saveCustomer(
    customer: customer,
    openingDue: openingDue,
    openingNote: openingNote,
  );
}
