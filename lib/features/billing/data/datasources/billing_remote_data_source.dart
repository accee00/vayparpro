import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/billing/data/models/bill_model.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/data/models/customer_model.dart';
import 'package:vayparpro/features/udhaar/data/models/udhaar_entry_model.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';

abstract interface class BillingRemoteDataSource {
  Future<List<BillModel>> getBills();

  Future<List<BillModel>> getBillsForMonth(DateTime month);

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
    final snapshot = await _billsRef(uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    return snapshot.docs
        .map(
          (doc) => BillModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
  }

  @override
  Future<List<BillModel>> getBillsForMonth(DateTime month) async {
    final uid = _requireUid();
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final snapshot = await _billsRef(uid)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs
        .map(
          (doc) => BillModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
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

    return _fireStore.runTransaction<CompleteBillResult>((tx) async {
      // 1. ALL reads must happen before any writes inside a Firestore transaction.
      CustomerModel? existingCustomer;
      final requestedCustomerId = bill.customerId.trim();
      if (bill.udhaarAmount > 0.001 && requestedCustomerId.isNotEmpty) {
        final custSnap = await tx.get(
          _customersRef(uid).doc(requestedCustomerId),
        );
        final custData = custSnap.data();
        if (custSnap.exists && custData != null) {
          existingCustomer = CustomerModel.fromJson({
            ...custData,
            'id': custSnap.id,
            'storeId': custData['storeId'] ?? uid,
          });
        }
      }

      final freshProducts = <String, ProductModel>{};
      final uniqueProductIds = <String>{
        for (final item in bill.items)
          if (item.productId.trim().isNotEmpty) item.productId.trim(),
      };
      for (final productId in uniqueProductIds) {
        final prodSnap = await tx.get(_productRef(uid, productId));
        final prodData = prodSnap.data();
        if (prodSnap.exists && prodData != null) {
          freshProducts[productId] = ProductModel.fromJson({
            ...prodData,
            'id': prodSnap.id,
            'storeId': prodData['storeId'] ?? uid,
          });
        }
      }

      // 2. Compute updated customer balance from fresh server state.
      Customer? updatedCustomer;
      String resolvedCustomerId = '';
      var prevDue = 0.0;
      if (bill.udhaarAmount > 0.001) {
        final cleanName = bill.customerName.trim();
        final cleanPhone = Customer.normalizePhone(bill.customerPhone);
        if (existingCustomer != null) {
          resolvedCustomerId = existingCustomer.id;
          prevDue = existingCustomer.totalDue;
          final nextDue = (prevDue + bill.udhaarAmount)
              .clamp(0, 100000000)
              .toDouble();
          updatedCustomer = existingCustomer.copyWith(
            totalDue: nextDue,
            lastActivityAt: now,
            updatedAt: now,
          );
        } else if (cleanName.isNotEmpty) {
          final newCustomerRef = _customersRef(uid).doc();
          resolvedCustomerId = newCustomerRef.id;
          prevDue = 0.0;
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

      // 3. Perform all atomic writes.
      tx.set(billRef, savedBill.toJson());

      if (updatedCustomer != null) {
        final customerRef = _customersRef(uid).doc(updatedCustomer.id);
        if (existingCustomer == null) {
          tx.set(
            customerRef,
            CustomerModel.fromEntity(updatedCustomer).toJson(),
          );
        } else {
          tx.update(customerRef, {
            'totalDue': updatedCustomer.totalDue,
            'lastActivityAt': Timestamp.fromDate(now),
            'updatedAt': Timestamp.fromDate(now),
          });
        }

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
        tx.set(entryRef, entry.toJson());
      }

      final updatedProducts = <Product>[];
      for (final item in savedBill.items) {
        final product = freshProducts[item.productId];
        if (product == null || product.id.isEmpty) continue;

        final prevStock = product.stockQuantity;
        final nextStock = (prevStock - item.quantity)
            .clamp(0, 10000000)
            .toDouble();
        final actualDelta = nextStock - prevStock;
        final updatedProduct = product.copyWith(
          stockQuantity: nextStock,
          updatedAt: now,
        );
        freshProducts[product.id] = ProductModel.fromEntity(updatedProduct);

        tx.update(_productRef(uid, product.id), {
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
          tx.set(moveRef, move.toJson());
        }

        updatedProducts.add(updatedProduct);
      }

      return CompleteBillResult(
        bill: savedBill,
        updatedProducts: updatedProducts,
        updatedCustomer: updatedCustomer,
      );
    });
  }

  @override
  Future<CancelBillResult> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final cleanReason = reason.trim();
    final billRef = _billsRef(uid).doc(bill.id);

    return _fireStore.runTransaction<CancelBillResult>((tx) async {
      // 1. ALL reads first (never trust cached Bill status, Product stock, or Customer due).
      final billSnap = await tx.get(billRef);
      final billData = billSnap.data();
      if (!billSnap.exists || billData == null) {
        throw StateError('Bill was not found.');
      }
      final freshBill = BillModel.fromJson({
        ...billData,
        'id': billSnap.id,
        'storeId': billData['storeId'] ?? uid,
      });
      if (freshBill.isCancelled) {
        throw StateError('This bill is already cancelled.');
      }

      CustomerModel? existingCustomer;
      if (freshBill.udhaarAmount > 0.001 &&
          freshBill.customerId.trim().isNotEmpty) {
        final custSnap = await tx.get(
          _customersRef(uid).doc(freshBill.customerId.trim()),
        );
        final custData = custSnap.data();
        if (custSnap.exists && custData != null) {
          existingCustomer = CustomerModel.fromJson({
            ...custData,
            'id': custSnap.id,
            'storeId': custData['storeId'] ?? uid,
          });
        }
      }

      final freshProducts = <String, ProductModel>{};
      final uniqueProductIds = <String>{
        for (final item in freshBill.items)
          if (item.productId.trim().isNotEmpty) item.productId.trim(),
      };
      for (final productId in uniqueProductIds) {
        final prodSnap = await tx.get(_productRef(uid, productId));
        final prodData = prodSnap.data();
        if (prodSnap.exists && prodData != null) {
          freshProducts[productId] = ProductModel.fromJson({
            ...prodData,
            'id': prodSnap.id,
            'storeId': prodData['storeId'] ?? uid,
          });
        }
      }

      // 2. Perform all atomic writes.
      tx.update(billRef, {
        'status': BillStatus.cancelled.name,
        'cancelReason': cleanReason,
        'cancelledAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });

      Customer? updatedCustomer;
      if (existingCustomer != null) {
        final prevDue = existingCustomer.totalDue;
        final nextDue = (prevDue - freshBill.udhaarAmount)
            .clamp(0, 100000000)
            .toDouble();
        final actualDelta = nextDue - prevDue;
        updatedCustomer = existingCustomer.copyWith(
          totalDue: nextDue,
          lastActivityAt: now,
          updatedAt: now,
        );
        tx.update(_customersRef(uid).doc(existingCustomer.id), {
          'totalDue': nextDue,
          'lastActivityAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        });
        if (actualDelta != 0) {
          final entryRef = _udhaarEntriesRef(uid).doc();
          final entry = UdhaarEntryModel(
            id: entryRef.id,
            storeId: uid,
            customerId: existingCustomer.id,
            customerName: existingCustomer.name,
            type: UdhaarEntryType.billCancel,
            amountDelta: actualDelta,
            previousDue: prevDue,
            newDue: nextDue,
            paymentMode: UdhaarPaymentMode.none,
            billId: freshBill.id,
            billNumber: freshBill.billNumber,
            note: cleanReason.isEmpty
                ? 'Cancelled ${freshBill.billNumber}'
                : cleanReason,
            createdAt: now,
          );
          tx.set(entryRef, entry.toJson());
        }
      }

      final updatedProducts = <Product>[];
      for (final item in freshBill.items) {
        final product = freshProducts[item.productId];
        if (product == null || product.id.isEmpty) continue;

        final prevStock = product.stockQuantity;
        final nextStock = (prevStock + item.quantity)
            .clamp(0, 10000000)
            .toDouble();
        final actualDelta = nextStock - prevStock;
        final updatedProduct = product.copyWith(
          stockQuantity: nextStock,
          updatedAt: now,
        );
        freshProducts[product.id] = ProductModel.fromEntity(updatedProduct);

        tx.update(_productRef(uid, product.id), {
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
            note: 'Cancelled ${freshBill.billNumber}',
            createdAt: now,
          );
          tx.set(moveRef, move.toJson());
        }

        updatedProducts.add(updatedProduct);
      }

      return CancelBillResult(
        bill: freshBill.copyWith(
          status: BillStatus.cancelled,
          cancelReason: cleanReason,
          cancelledAt: now,
          updatedAt: now,
        ),
        updatedProducts: updatedProducts,
        updatedCustomer: updatedCustomer,
      );
    });
  }
}
