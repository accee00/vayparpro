import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

class GetCustomersUseCase {
  const GetCustomersUseCase(this._repository);

  final UdhaarRepository _repository;

  Future<Either<Failure, List<Customer>>> call() => _repository.getCustomers();
}
