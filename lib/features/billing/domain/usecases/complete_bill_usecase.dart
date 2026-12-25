import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class CompleteBillParams extends Equatable {
  const CompleteBillParams({
    required this.bill,
    required this.productsById,
  });

  final Bill bill;
  final Map<String, Product> productsById;

  @override
  List<Object?> get props => [bill, productsById];
}

class CompleteBillUseCase
    implements UseCase<CompleteBillResult, CompleteBillParams> {
  CompleteBillUseCase(this._repository);

  final BillingRepository _repository;

  @override
  Future<Either<Failure, CompleteBillResult>> call(CompleteBillParams params) {
    return _repository.completeBill(
      bill: params.bill,
      productsById: params.productsById,
    );
  }
}
