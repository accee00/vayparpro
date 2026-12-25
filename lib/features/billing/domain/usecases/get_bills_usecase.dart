import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';

class GetBillsUseCase implements UseCase<List<Bill>, NoParams> {
  GetBillsUseCase(this._repository);

  final BillingRepository _repository;

  @override
  Future<Either<Failure, List<Bill>>> call(NoParams params) =>
      _repository.getBills();
}
