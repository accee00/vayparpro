import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';

/// Pure-Dart validation and transition math for bills, stock quantities, and
/// customer udhaar balances.
///
/// Kept free of Firestore imports so business rules are unit-testable and can
/// be safely reused inside `runTransaction` callbacks on fresh snapshots.
abstract final class LedgerMath {
  static const double maxStock = 10000000;
  static const double maxDue = 100000000;

  /// Validates required customer fields when a bill carries an udhaar amount.
  /// Returns an error message when invalid, or `null` when valid.
  static String? validateUdhaarCustomer(Bill bill) {
    if (bill.udhaarAmount <= 0.001) return null;
    if (!Customer.isValidPhone(bill.customerPhone)) {
      return 'Enter a valid 10-digit phone number for udhaar.';
    }
    if (bill.customerName.trim().isEmpty) {
      return 'Enter customer name for udhaar.';
    }
    return null;
  }

  /// Applies a signed stock [delta] to [previousStock], clamped to `[0, maxStock]`.
  static ({double previousStock, double nextStock, double actualDelta})
  applyStockDelta({required double previousStock, required double delta}) {
    final nextStock = (previousStock + delta).clamp(0, maxStock).toDouble();
    return (
      previousStock: previousStock,
      nextStock: nextStock,
      actualDelta: nextStock - previousStock,
    );
  }

  /// Applies a signed udhaar [delta] to [previousDue], clamped to `[0, maxDue]`.
  static ({double previousDue, double nextDue, double actualDelta})
  applyUdhaarDelta({required double previousDue, required double delta}) {
    final nextDue = (previousDue + delta).clamp(0, maxDue).toDouble();
    return (
      previousDue: previousDue,
      nextDue: nextDue,
      actualDelta: nextDue - previousDue,
    );
  }

  /// Computes the updated [Customer] and credit [UdhaarEntry] for a completed
  /// bill carrying udhaar.
  static ({Customer customer, UdhaarEntry entry, bool isNew})
  applyUdhaarForBill({
    required String storeId,
    required String billId,
    required String billNumber,
    required double udhaarAmount,
    required String customerName,
    required String cleanPhone,
    required String newCustomerId,
    required String newEntryId,
    required Customer? existingCustomer,
    required DateTime now,
  }) {
    final isNew = existingCustomer == null;
    final prevDue = existingCustomer?.totalDue ?? 0.0;
    final calc = applyUdhaarDelta(previousDue: prevDue, delta: udhaarAmount);

    final customer = isNew
        ? Customer(
            id: newCustomerId,
            storeId: storeId,
            name: customerName.trim(),
            phone: cleanPhone,
            totalDue: calc.nextDue,
            lastActivityAt: now,
            createdAt: now,
            updatedAt: now,
          )
        : existingCustomer.copyWith(
            totalDue: calc.nextDue,
            lastActivityAt: now,
            updatedAt: now,
          );

    final entry = UdhaarEntry(
      id: newEntryId,
      storeId: storeId,
      customerId: customer.id,
      customerName: customer.name,
      type: UdhaarEntryType.credit,
      amountDelta: calc.actualDelta,
      previousDue: calc.previousDue,
      newDue: calc.nextDue,
      paymentMode: UdhaarPaymentMode.none,
      billId: billId,
      billNumber: billNumber,
      note: 'Bill $billNumber',
      createdAt: now,
    );

    return (customer: customer, entry: entry, isNew: isNew);
  }

  /// Computes the updated [Customer] and optional reversal [UdhaarEntry] when
  /// an udhaar bill is cancelled.
  static ({Customer customer, UdhaarEntry? entry}) reverseUdhaarForCancel({
    required String storeId,
    required Bill bill,
    required String cleanReason,
    required String newEntryId,
    required Customer existingCustomer,
    required DateTime now,
  }) {
    final calc = applyUdhaarDelta(
      previousDue: existingCustomer.totalDue,
      delta: -bill.udhaarAmount,
    );

    final customer = existingCustomer.copyWith(
      totalDue: calc.nextDue,
      lastActivityAt: now,
      updatedAt: now,
    );

    final entry = calc.actualDelta == 0
        ? null
        : UdhaarEntry(
            id: newEntryId,
            storeId: storeId,
            customerId: existingCustomer.id,
            customerName: existingCustomer.name,
            type: UdhaarEntryType.billCancel,
            amountDelta: calc.actualDelta,
            previousDue: calc.previousDue,
            newDue: calc.nextDue,
            paymentMode: UdhaarPaymentMode.none,
            billId: bill.id,
            billNumber: bill.billNumber,
            note: cleanReason.isEmpty
                ? 'Cancelled ${bill.billNumber}'
                : cleanReason,
            createdAt: now,
          );

    return (customer: customer, entry: entry);
  }

  /// Computes the updated [Product] and optional [StockMovement] for a single
  /// billed line item.
  static ({Product product, StockMovement? movement}) applyStockForLineItem({
    required String storeId,
    required Product product,
    required BillLineItem item,
    required StockMovementType type,
    required double delta,
    required String note,
    required String newMovementId,
    required DateTime now,
  }) {
    final calc = applyStockDelta(
      previousStock: product.stockQuantity,
      delta: delta,
    );
    final updatedProduct = product.copyWith(
      stockQuantity: calc.nextStock,
      updatedAt: now,
    );

    final movement = calc.actualDelta == 0
        ? null
        : StockMovement(
            id: newMovementId,
            storeId: storeId,
            productId: product.id,
            productName: item.name.trim(),
            unit: item.unit,
            type: type,
            quantityDelta: calc.actualDelta,
            previousStock: calc.previousStock,
            newStock: calc.nextStock,
            note: note,
            createdAt: now,
          );

    return (product: updatedProduct, movement: movement);
  }
}
