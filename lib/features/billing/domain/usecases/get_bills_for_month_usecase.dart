import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';

class GetBillsForMonthUseCase implements UseCase<List<Bill>, DateTime> {
  const GetBillsForMonthUseCase(this._repository);

  final BillingRepository _repository;

  @override
  Future<Either<Failure, List<Bill>>> call(DateTime month) =>
      _repository.getBillsForMonth(month);
}
