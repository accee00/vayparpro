import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/billing/data/models/bill_model.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/data/models/customer_model.dart';
import 'package:vayparpro/features/udhaar/data/models/udhaar_entry_model.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';

abstract interface class BillingRemoteDataSource {
  Future<List<BillModel>> getBills();

  Future<BillModel?> getBillById(String billId);

  Future<CompleteBillResult> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  });

  Future<CancelBillResult> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  });
}

class BillingRemoteDataSourceImpl implements BillingRemoteDataSource {
  BillingRemoteDataSourceImpl({required this._auth, required this._fireStore});

  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to manage bills.',
      );
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _billsRef(String uid) => _fireStore
      .collection(FirestoreCollections.stores)
      .doc(uid)
      .collection(FirestoreCollections.bills);

  DocumentReference<Map<String, dynamic>> _productRef(
    String uid,
    String productId,
  ) => _fireStore
      .collection(FirestoreCollections.stores)
      .doc(uid)
      .collection(FirestoreCollections.products)
      .doc(productId);

  CollectionReference<Map<String, dynamic>> _movementsRef(String uid) =>
      _fireStore
          .collection(FirestoreCollections.stores)
          .doc(uid)
          .collection(FirestoreCollections.stockMovements);

  CollectionReference<Map<String, dynamic>> _customersRef(String uid) =>
      _fireStore
          .collection(FirestoreCollections.stores)
          .doc(uid)
          .collection(FirestoreCollections.customers);

  CollectionReference<Map<String, dynamic>> _udhaarEntriesRef(String uid) =>
      _fireStore
          .collection(FirestoreCollections.stores)
          .doc(uid)
          .collection(FirestoreCollections.udhaarEntries);

  @override
  Future<List<BillModel>> getBills() async {
    final uid = _requireUid();
    final snapshot = await _billsRef(uid).get();
    final bills = snapshot.docs
        .map(
          (doc) => BillModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
    bills.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return bills.length > 200 ? bills.sublist(0, 200) : bills;
  }

  @override
  Future<BillModel?> getBillById(String billId) async {
    final cleanId = billId.trim();
    if (cleanId.isEmpty) return null;
    final uid = _requireUid();
    final doc = await _billsRef(uid).doc(cleanId).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return BillModel.fromJson({
      ...data,
      'id': doc.id,
      'storeId': data['storeId'] ?? uid,
    });
  }

  @override
  Future<CompleteBillResult> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final billRef = _billsRef(uid).doc();

    // Resolve or create a customer document atomically when bill has udhaar.
    Customer? updatedCustomer;
    String resolvedCustomerId = bill.customerId.trim();
    if (bill.udhaarAmount > 0.001) {
      final cleanName = bill.customerName.trim();
      final cleanPhone = Customer.normalizePhone(bill.customerPhone);
      if (resolvedCustomerId.isNotEmpty) {
        final existingSnap = await _customersRef(uid)
            .doc(resolvedCustomerId)
            .get();
        if (existingSnap.exists && existingSnap.data() != null) {
          final existing = CustomerModel.fromJson({
            ...existingSnap.data()!,
            'id': existingSnap.id,
            'storeId': existingSnap.data()!['storeId'] ?? uid,
          });
          final nextDue = (existing.totalDue + bill.udhaarAmount)
              .clamp(0, 100000000)
              .toDouble();
          updatedCustomer = existing.copyWith(
            totalDue: nextDue,
            lastActivityAt: now,
            updatedAt: now,
          );
        } else {
          resolvedCustomerId = '';
        }
      }

      if (resolvedCustomerId.isEmpty && cleanName.isNotEmpty) {
        final newCustomerRef = _customersRef(uid).doc();
        resolvedCustomerId = newCustomerRef.id;
        updatedCustomer = CustomerModel(
          id: resolvedCustomerId,
          storeId: uid,
          name: cleanName,
          phone: cleanPhone,
          totalDue: bill.udhaarAmount.clamp(0, 100000000).toDouble(),
          lastActivityAt: now,
          createdAt: now,
          updatedAt: now,
        );
      }
    }

    final savedBill = BillModel.fromEntity(
      bill.copyWith(
        id: billRef.id,
        storeId: uid,
        customerId: resolvedCustomerId,
        status: BillStatus.completed,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final batch = _fireStore.batch();
    batch.set(billRef, savedBill.toJson());

    if (updatedCustomer != null) {
      final customerRef = _customersRef(uid).doc(updatedCustomer.id);
      final isNewCustomer = updatedCustomer.createdAt == now;
      if (isNewCustomer) {
        batch.set(
          customerRef,
          CustomerModel.fromEntity(updatedCustomer).toJson(),
        );
      } else {
        batch.update(customerRef, {
          'totalDue': updatedCustomer.totalDue,
          'lastActivityAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        });
      }

      final prevDue = (updatedCustomer.totalDue - savedBill.udhaarAmount)
          .clamp(0, 100000000)
          .toDouble();
      final entryRef = _udhaarEntriesRef(uid).doc();
      final entry = UdhaarEntryModel(
        id: entryRef.id,
        storeId: uid,
        customerId: updatedCustomer.id,
        customerName: updatedCustomer.name,
        type: UdhaarEntryType.credit,
        amountDelta: savedBill.udhaarAmount,
        previousDue: prevDue,
        newDue: updatedCustomer.totalDue,
        paymentMode: UdhaarPaymentMode.none,
        billId: savedBill.id,
        billNumber: savedBill.billNumber,
        note: 'Bill ${savedBill.billNumber}',
        createdAt: now,
      );
      batch.set(entryRef, entry.toJson());
    }

    final updatedProducts = <Product>[];
    for (final item in savedBill.items) {
      final product = productsById[item.productId];
      if (product == null || product.id.isEmpty) continue;

      final prevStock = product.stockQuantity;
      final nextStock = (prevStock - item.quantity)
          .clamp(0, 10000000)
          .toDouble();
      final actualDelta = nextStock - prevStock;

      batch.update(_productRef(uid, product.id), {
        'stockQuantity': nextStock,
        'updatedAt': Timestamp.fromDate(now),
      });

      if (actualDelta != 0) {
        final moveRef = _movementsRef(uid).doc();
        final move = StockMovementModel(
          id: moveRef.id,
          storeId: uid,
          productId: product.id,
          productName: item.name.trim(),
          unit: item.unit,
          type: StockMovementType.sale,
          quantityDelta: actualDelta,
          previousStock: prevStock,
          newStock: nextStock,
          note: savedBill.billNumber,
          createdAt: now,
        );
        batch.set(moveRef, move.toJson());
      }

      updatedProducts.add(
        product.copyWith(stockQuantity: nextStock, updatedAt: now),
      );
    }

    await batch.commit();
    return CompleteBillResult(
      bill: savedBill,
      updatedProducts: updatedProducts,
      updatedCustomer: updatedCustomer,
    );
  }

  @override
  Future<CancelBillResult> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  }) async {
    if (bill.isCancelled) {
      throw StateError('This bill is already cancelled.');
    }
    final uid = _requireUid();
    final now = DateTime.now();
    final cleanReason = reason.trim();

    final batch = _fireStore.batch();
    batch.update(_billsRef(uid).doc(bill.id), {
      'status': BillStatus.cancelled.name,
      'cancelReason': cleanReason,
      'cancelledAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });

    Customer? updatedCustomer;
    if (bill.udhaarAmount > 0.001 && bill.customerId.trim().isNotEmpty) {
      final customerRef = _customersRef(uid).doc(bill.customerId.trim());
      final snap = await customerRef.get();
      if (snap.exists && snap.data() != null) {
        final existing = CustomerModel.fromJson({
          ...snap.data()!,
          'id': snap.id,
          'storeId': snap.data()!['storeId'] ?? uid,
        });
        final prevDue = existing.totalDue;
        final nextDue = (prevDue - bill.udhaarAmount)
            .clamp(0, 100000000)
            .toDouble();
        final actualDelta = nextDue - prevDue;
        updatedCustomer = existing.copyWith(
          totalDue: nextDue,
          lastActivityAt: now,
          updatedAt: now,
        );
        batch.update(customerRef, {
          'totalDue': nextDue,
          'lastActivityAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        });
        if (actualDelta != 0) {
          final entryRef = _udhaarEntriesRef(uid).doc();
          final entry = UdhaarEntryModel(
            id: entryRef.id,
            storeId: uid,
            customerId: existing.id,
            customerName: existing.name,
            type: UdhaarEntryType.billCancel,
            amountDelta: actualDelta,
            previousDue: prevDue,
            newDue: nextDue,
            paymentMode: UdhaarPaymentMode.none,
            billId: bill.id,
            billNumber: bill.billNumber,
            note: cleanReason.isEmpty
                ? 'Cancelled ${bill.billNumber}'
                : cleanReason,
            createdAt: now,
          );
          batch.set(entryRef, entry.toJson());
        }
      }
    }

    final updatedProducts = <Product>[];
    for (final item in bill.items) {
      final product = productsById[item.productId];
      if (product == null || product.id.isEmpty) continue;

      final prevStock = product.stockQuantity;
      final nextStock = (prevStock + item.quantity)
          .clamp(0, 10000000)
          .toDouble();
      final actualDelta = nextStock - prevStock;

      batch.update(_productRef(uid, product.id), {
        'stockQuantity': nextStock,
        'updatedAt': Timestamp.fromDate(now),
      });

      if (actualDelta != 0) {
        final moveRef = _movementsRef(uid).doc();
        final move = StockMovementModel(
          id: moveRef.id,
          storeId: uid,
          productId: product.id,
          productName: item.name.trim(),
          unit: item.unit,
          type: StockMovementType.returnSale,
          quantityDelta: actualDelta,
          previousStock: prevStock,
          newStock: nextStock,
          note: 'Cancelled ${bill.billNumber}',
          createdAt: now,
        );
        batch.set(moveRef, move.toJson());
      }

      updatedProducts.add(
        product.copyWith(stockQuantity: nextStock, updatedAt: now),
      );
    }

    await batch.commit();
    return CancelBillResult(
      bill: bill.copyWith(
        status: BillStatus.cancelled,
        cancelReason: cleanReason,
        cancelledAt: now,
        updatedAt: now,
      ),
      updatedProducts: updatedProducts,
      updatedCustomer: updatedCustomer,
    );
  }
}
