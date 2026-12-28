import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/billing/data/models/bill_model.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/entities/cart_item.dart';
import 'package:vayparpro/features/billing/domain/entities/upi_uri.dart';
import 'package:vayparpro/features/billing/domain/ledger_math.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/billing/domain/usecases/cancel_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/complete_bill_usecase.dart';
import 'package:vayparpro/features/billing/domain/usecases/get_bills_usecase.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/store_setup/domain/entities/store_profile.dart';

class _FakeBillingRepository implements BillingRepository {
  final List<Bill> _bills = [];

  @override
  Future<Either<Failure, List<Bill>>> getBills() async =>
      right(List<Bill>.from(_bills));

  @override
  Future<Either<Failure, List<Bill>>> getBillsForMonth(DateTime month) async =>
      right(
        _bills
            .where(
              (b) =>
                  b.createdAt.year == month.year &&
                  b.createdAt.month == month.month,
            )
            .toList(),
      );

  @override
  Future<Either<Failure, Bill?>> getBillById(String billId) async {
    for (final b in _bills) {
      if (b.id == billId) return right(b);
    }
    return right(null);
  }

  @override
  Future<Either<Failure, CompleteBillResult>> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) async {
    final saved = bill.copyWith(id: 'b${_bills.length + 1}', storeId: 'owner1');
    _bills.insert(0, saved);
    final updated = [
      for (final item in saved.items)
        if (productsById[item.productId] != null)
          productsById[item.productId]!.copyWith(
            stockQuantity:
                (productsById[item.productId]!.stockQuantity - item.quantity)
                    .clamp(0, 10000000)
                    .toDouble(),
          ),
    ];
    return right(CompleteBillResult(bill: saved, updatedProducts: updated));
  }

  @override
  Future<Either<Failure, CancelBillResult>> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  }) async {
    final cancelled = bill.copyWith(
      status: BillStatus.cancelled,
      cancelReason: reason,
      cancelledAt: DateTime(2026, 12, 25, 13),
    );
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    if (idx != -1) _bills[idx] = cancelled;
    final restored = [
      for (final item in bill.items)
        if (productsById[item.productId] != null)
          productsById[item.productId]!.copyWith(
            stockQuantity:
                productsById[item.productId]!.stockQuantity + item.quantity,
          ),
    ];
    return right(
      CancelBillResult(bill: cancelled, updatedProducts: restored),
    );
  }
}

void main() {
  group('UPI URI builder', () {
    test('creates dynamic bill QR URI and static store fallback URI', () {
      final dynamicUri = buildUpiPaymentUri(
        upiId: 'sharma@okaxis',
        payeeName: 'Sharma Kirana',
        amount: 288.5,
        note: 'VP-261225-1001',
      );
      expect(dynamicUri.scheme, 'upi');
      expect(dynamicUri.host, 'pay');
      expect(dynamicUri.queryParameters['pa'], 'sharma@okaxis');
      expect(dynamicUri.queryParameters['am'], '288.50');
      expect(dynamicUri.queryParameters['cu'], 'INR');

      final staticUri = buildUpiPaymentUri(
        upiId: 'sharma@okaxis',
        payeeName: 'Sharma Kirana',
      );
      expect(staticUri.queryParameters.containsKey('am'), isFalse);
    });
  });

  group('CartItem & BillModel', () {
    test('computes product + extra item discounts for loose products', () {
      const rice = Product(
        id: 'p1',
        name: 'Basmati Rice',
        productType: ProductType.loose,
        unit: ProductUnit.kg,
        sellingPrice: 100,
        discountType: DiscountType.percent,
        discountValue: 10, // ₹10/kg off
        stockQuantity: 10,
      );
      const item = CartItem(
        product: rice,
        quantity: 2.5,
        extraDiscountType: DiscountType.flat,
        extraDiscountValue: 15,
      );
      expect(item.grossAmount, 250);
      expect(item.productDiscountTotal, 25);
      expect(item.extraDiscountAmount, 15);
      expect(item.totalDiscountAmount, 40);
      expect(item.lineTotal, 210);
    });

    test('round-trips BillModel JSON and formats receipt text', () {
      final bill = BillModel(
        id: 'b1',
        storeId: 'u1',
        billNumber: 'VP-261225-1001',
        storeName: 'Sharma Kirana',
        storeUpiId: 'sharma@upi',
        items: const [
          BillLineItem(
            productId: 'p1',
            name: 'Sugar',
            unit: ProductUnit.kg,
            productType: ProductType.loose,
            unitPrice: 44,
            quantity: 1.5,
            lineTotal: 66,
          ),
        ],
        subtotal: 66,
        total: 66,
        paymentMode: PaymentMode.split,
        cashAmount: 20,
        upiAmount: 46,
        upiConfirmed: true,
        createdAt: DateTime(2026, 12, 25, 12, 15),
        updatedAt: DateTime(2026, 12, 25, 12, 15),
      );
      final parsed = BillModel.fromJson(bill.toJson());
      expect(parsed.billNumber, 'VP-261225-1001');
      expect(parsed.items.first.quantity, 1.5);
      expect(parsed.upiConfirmed, isTrue);
      expect(parsed.toReceiptText(), contains('UPI: ₹46 (Confirmed)'));
    });
  });

  group('BillingBloc', () {
    test('handles cart, UPI confirmation guard, completion, and cancel', () async {
      final repo = _FakeBillingRepository();
      final bloc = BillingBloc(
        getBillsUseCase: GetBillsUseCase(repo),
        completeBillUseCase: CompleteBillUseCase(repo),
        cancelBillUseCase: CancelBillUseCase(repo),
      );
      addTearDown(bloc.close);

      const atta = Product(
        id: 'p1',
        name: 'Atta',
        productType: ProductType.packaged,
        unit: ProductUnit.pack,
        sellingPrice: 200,
        stockQuantity: 10,
      );
      const profile = StoreProfile(
        storeName: 'Sharma Kirana',
        upiId: 'sharma@upi',
      );

      bloc.add(const AddProductToCart(atta, quantity: 2));
      bloc.add(
        const UpdateBillDiscount(
          discountType: DiscountType.flat,
          discountValue: 50,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.grandTotal, 350);
      expect(bloc.state.cartLineCount, 1);

      // Must confirm UPI before completing a UPI bill.
      bloc.add(
        const CompleteBillRequested(
          storeProfile: profile,
          productsById: {'p1': atta},
          paymentMode: PaymentMode.upi,
          cashAmount: 0,
          upiAmount: 350,
          udhaarAmount: 0,
          upiConfirmed: false,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.status, BillingStatus.failure);

      // Valid completion clears cart and returns updated product stock.
      bloc.add(
        const CompleteBillRequested(
          storeProfile: profile,
          productsById: {'p1': atta},
          paymentMode: PaymentMode.upi,
          cashAmount: 0,
          upiAmount: 350,
          udhaarAmount: 0,
          upiConfirmed: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.status, BillingStatus.completed);
      expect(bloc.state.cartItems, isEmpty);
      expect(bloc.state.lastUpdatedProducts.first.stockQuantity, 8);

      // Cancelling restores stock and retains the bill in history.
      final savedBill = bloc.state.lastCompletedBill!;
      bloc.add(
        CancelBillRequested(
          bill: savedBill,
          reason: 'Customer changed mind',
          productsById: {'p1': bloc.state.lastUpdatedProducts.first},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.status, BillingStatus.cancelled);
      expect(bloc.state.bills.first.isCancelled, isTrue);
      expect(bloc.state.lastUpdatedProducts.first.stockQuantity, 10);
    });
  });

  group('LedgerMath', () {
    test('clamps stock and udhaar deltas accurately', () {
      final stock = LedgerMath.applyStockDelta(previousStock: 2, delta: -5);
      expect(stock.nextStock, 0);
      expect(stock.actualDelta, -2);

      final due = LedgerMath.applyUdhaarDelta(previousDue: 1000, delta: 500);
      expect(due.nextDue, 1500);
      expect(due.actualDelta, 500);
    });

    test('validates udhaar customer phone and name', () {
      final now = DateTime(2026, 12, 27);
      final base = Bill(
        billNumber: 'VP-1',
        storeName: 'Test Store',
        items: const [],
        subtotal: 500,
        total: 500,
        udhaarAmount: 500,
        createdAt: now,
        updatedAt: now,
      );

      expect(LedgerMath.validateUdhaarCustomer(base), isNotNull);
      expect(
        LedgerMath.validateUdhaarCustomer(
          base.copyWith(customerPhone: '9876543210'),
        ),
        isNotNull,
      );
      expect(
        LedgerMath.validateUdhaarCustomer(
          base.copyWith(customerName: 'Raju', customerPhone: '+91 98765-43210'),
        ),
        isNull,
      );
    });
  });
}
