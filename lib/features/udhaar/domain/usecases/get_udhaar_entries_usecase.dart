import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

class GetUdhaarEntriesUseCase {
  const GetUdhaarEntriesUseCase(this._repository);

  final UdhaarRepository _repository;

  Future<Either<Failure, List<UdhaarEntry>>> call({String? customerId}) =>
      _repository.getEntries(customerId: customerId);
}
