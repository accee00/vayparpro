import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';

class CompleteBillResult extends Equatable {
  const CompleteBillResult({
    required this.bill,
    required this.updatedProducts,
    this.updatedCustomer,
  });

  final Bill bill;
  final List<Product> updatedProducts;
  final Customer? updatedCustomer;

  @override
  List<Object?> get props => [bill, updatedProducts, updatedCustomer];
}

class CancelBillResult extends Equatable {
  const CancelBillResult({
    required this.bill,
    required this.updatedProducts,
    this.updatedCustomer,
  });

  final Bill bill;
  final List<Product> updatedProducts;
  final Customer? updatedCustomer;

  @override
  List<Object?> get props => [bill, updatedProducts, updatedCustomer];
}

abstract interface class BillingRepository {
  Future<Either<Failure, List<Bill>>> getBills();

  Future<Either<Failure, List<Bill>>> getBillsForMonth(DateTime month);

  Future<Either<Failure, Bill?>> getBillById(String billId);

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
