import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bill_by_id_usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_customers_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/get_udhaar_entries_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/record_udhaar_entry_usecase.dart';
import 'package:vayparpro/features/udhaar/domain/usecases/save_customer_usecase.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

class _FakeUdhaarRepository implements UdhaarRepository {
  List<Customer> customers = [];
  List<UdhaarEntry> entries = [];
  Failure? nextFailure;

  @override
  Future<Either<Failure, List<Customer>>> getCustomers() async {
    if (nextFailure != null) return left(nextFailure!);
    return right(customers);
  }

  @override
  Future<Either<Failure, Customer>> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  }) async {
    if (nextFailure != null) return left(nextFailure!);
    final saved = customer.copyWith(id: 'c1', totalDue: openingDue);
    customers = [...customers, saved];
    return right(saved);
  }

  @override
  Future<Either<Failure, List<UdhaarEntry>>> getEntries({
    String? customerId,
  }) async {
    if (nextFailure != null) return left(nextFailure!);
    return right(
      customerId == null
          ? entries
          : entries.where((e) => e.customerId == customerId).toList(),
    );
  }

  @override
  Future<Either<Failure, RecordUdhaarResult>> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  }) async {
    if (nextFailure != null) return left(nextFailure!);
    final delta = type.increasesDue ? amount : -amount;
    final nextDue = (customer.totalDue + delta).clamp(0, 100000000).toDouble();
    final updated = customer.copyWith(totalDue: nextDue);
    final entry = UdhaarEntry(
      id: 'e${entries.length + 1}',
      customerId: customer.id,
      customerName: customer.name,
      type: type,
      amountDelta: delta,
      previousDue: customer.totalDue,
      newDue: nextDue,
      paymentMode: paymentMode,
      note: note,
      createdAt: DateTime(2026, 12, 26),
    );
    entries = [entry, ...entries];
    return right(RecordUdhaarResult(customer: updated, entry: entry));
  }
}

class _FakeBillingRepository implements BillingRepository {
  final Map<String, Bill> billsById = {};

  @override
  Future<Either<Failure, List<Bill>>> getBills() async =>
      right(billsById.values.toList());

  @override
  Future<Either<Failure, List<Bill>>> getBillsForMonth(DateTime month) async =>
      right(
        billsById.values
            .where(
              (b) =>
                  b.createdAt.year == month.year &&
                  b.createdAt.month == month.month,
            )
            .toList(),
      );

  @override
  Future<Either<Failure, Bill?>> getBillById(String billId) async =>
      right(billsById[billId]);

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

void main() {
  group('Customer entity', () {
    test('normalizes phone digits and matches search query', () {
      expect(Customer.normalizePhone('+91 98765-43210'), '9876543210');
      expect(Customer.normalizePhone('09876543210'), '9876543210');
      expect(Customer.isValidPhone('+91 98765-43210'), isTrue);
      expect(Customer.isValidPhone('12345'), isFalse);

      const ramesh = Customer(name: 'Ramesh Kumar', phone: '9876543210', totalDue: 1000);
      expect(ramesh.hasDue, isTrue);
      expect(ramesh.matchesQuery('ram'), isTrue);
      expect(ramesh.matchesQuery('43210'), isTrue);
      expect(ramesh.matchesQuery('suresh'), isFalse);
    });
  });

  group('UdhaarBloc cumulative balance', () {
    late _FakeUdhaarRepository repo;
    late _FakeBillingRepository billingRepo;
    late UdhaarBloc bloc;

    setUp(() {
      repo = _FakeUdhaarRepository();
      billingRepo = _FakeBillingRepository();
      bloc = UdhaarBloc(
        getCustomersUseCase: GetCustomersUseCase(repo),
        saveCustomerUseCase: SaveCustomerUseCase(repo),
        getUdhaarEntriesUseCase: GetUdhaarEntriesUseCase(repo),
        recordUdhaarEntryUseCase: RecordUdhaarEntryUseCase(repo),
        getBillByIdUseCase: GetBillByIdUseCase(billingRepo),
      );
    });

    tearDown(() => bloc.close());

    test('Ramesh 1k + 1k = 2k, then 500 payment = 1.5k', () async {
      const ramesh = Customer(id: 'c1', name: 'Ramesh', totalDue: 1000);
      repo.customers = const [ramesh];

      bloc.add(const LoadCustomers());
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<UdhaarState>(
            (s) => s.status == UdhaarStatus.loaded && s.totalDue == 1000,
          ),
        ),
      );

      bloc.add(
        const RecordUdhaarEntryRequested(
          customer: ramesh,
          type: UdhaarEntryType.manualCredit,
          amount: 1000,
          note: 'Next day items',
        ),
      );
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<UdhaarState>(
            (s) =>
                s.status == UdhaarStatus.saved &&
                s.customerById('c1')?.totalDue == 2000,
          ),
        ),
      );

      final updatedRamesh = bloc.state.customerById('c1')!;
      bloc.add(
        RecordUdhaarEntryRequested(
          customer: updatedRamesh,
          type: UdhaarEntryType.payment,
          amount: 500,
          paymentMode: UdhaarPaymentMode.cash,
        ),
      );
      await expectLater(
        bloc.stream,
        emitsThrough(
          predicate<UdhaarState>(
            (s) =>
                s.status == UdhaarStatus.saved &&
                s.customerById('c1')?.totalDue == 1500 &&
                s.entries.length == 2,
          ),
        ),
      );
    });
  });
}
