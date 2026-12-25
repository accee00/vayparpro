import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class CompleteBillResult extends Equatable {
  const CompleteBillResult({
    required this.bill,
    required this.updatedProducts,
  });

  final Bill bill;
  final List<Product> updatedProducts;

  @override
  List<Object?> get props => [bill, updatedProducts];
}

class CancelBillResult extends Equatable {
  const CancelBillResult({
    required this.bill,
    required this.updatedProducts,
  });

  final Bill bill;
  final List<Product> updatedProducts;

  @override
  List<Object?> get props => [bill, updatedProducts];
}

abstract interface class BillingRepository {
  Future<Either<Failure, List<Bill>>> getBills();

  Future<Either<Failure, CompleteBillResult>> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  });

  Future<Either<Failure, CancelBillResult>> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  });
}
