import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/billing/domain/usecases/cancel_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/complete_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bill_by_id_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_usecase.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';
import 'package:vayparpro/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/get_products_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/save_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/toggle_product_active_usecase.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_customers_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_udhaar_entries_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/record_udhaar_entry_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/save_customer_usecase.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

class _EmptyProductRepo implements ProductRepository {
  @override
  Future<Either<Failure, List<Product>>> getProducts() async => right(const []);

  @override
  Future<Either<Failure, Product>> saveProduct(Product product) async =>
      right(product);

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async => right(null);

  @override
  Future<Either<Failure, void>> deleteProduct(String productId) async =>
      right(null);
}

class _EmptyBillingRepo implements BillingRepository {
  @override
  Future<Either<Failure, List<Bill>>> getBills() async => right(const []);

  @override
  Future<Either<Failure, List<Bill>>> getBillsForMonth(DateTime month) async =>
      right(const []);

  @override
  Future<Either<Failure, Bill?>> getBillById(String billId) async =>
      right(null);

  @override
  Future<Either<Failure, CompleteBillResult>> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, CancelBillResult>> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  }) => throw UnimplementedError();
}

class _EmptyUdhaarRepo implements UdhaarRepository {
  @override
  Future<Either<Failure, List<Customer>>> getCustomers() async =>
      right(const []);

  @override
  Future<Either<Failure, Customer>> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  }) async => right(customer);

  @override
  Future<Either<Failure, List<UdhaarEntry>>> getEntries({String? customerId}) async =>
      right(const []);

  @override
  Future<Either<Failure, RecordUdhaarResult>> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  }) => throw UnimplementedError();
}

ProductBloc createEmptyProductBloc() {
  final repo = _EmptyProductRepo();
  return ProductBloc(
    getProductsUseCase: GetProductsUseCase(repo),
    saveProductUseCase: SaveProductUseCase(repo),
    toggleProductActiveUseCase: ToggleProductActiveUseCase(repo),
    deleteProductUseCase: DeleteProductUseCase(repo),
  );
}

BillingBloc createEmptyBillingBloc() {
  final repo = _EmptyBillingRepo();
  return BillingBloc(
    getBillsUseCase: GetBillsUseCase(repo),
    completeBillUseCase: CompleteBillUseCase(repo),
    cancelBillUseCase: CancelBillUseCase(repo),
  );
}

UdhaarBloc createEmptyUdhaarBloc() {
  final repo = _EmptyUdhaarRepo();
  final billingRepo = _EmptyBillingRepo();
  return UdhaarBloc(
    getCustomersUseCase: GetCustomersUseCase(repo),
    saveCustomerUseCase: SaveCustomerUseCase(repo),
    getUdhaarEntriesUseCase: GetUdhaarEntriesUseCase(repo),
    recordUdhaarEntryUseCase: RecordUdhaarEntryUseCase(repo),
    getBillByIdUseCase: GetBillByIdUseCase(billingRepo),
  );
}
