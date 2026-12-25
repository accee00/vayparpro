import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class CancelBillParams extends Equatable {
  const CancelBillParams({
    required this.bill,
    required this.reason,
    required this.productsById,
  });

  final Bill bill;
  final String reason;
  final Map<String, Product> productsById;

  @override
  List<Object?> get props => [bill, reason, productsById];
}

class CancelBillUseCase implements UseCase<CancelBillResult, CancelBillParams> {
  CancelBillUseCase(this._repository);

  final BillingRepository _repository;

  @override
  Future<Either<Failure, CancelBillResult>> call(CancelBillParams params) {
    return _repository.cancelBill(
      bill: params.bill,
      reason: params.reason,
      productsById: params.productsById,
    );
  }
}
