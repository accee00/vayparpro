import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';

class GetBillByIdUseCase implements UseCase<Bill?, String> {
  const GetBillByIdUseCase(this._repository);

  final BillingRepository _repository;

  @override
  Future<Either<Failure, Bill?>> call(String billId) =>
      _repository.getBillById(billId);
}
