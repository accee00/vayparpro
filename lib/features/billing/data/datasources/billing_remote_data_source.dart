import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/billing/data/models/bill_model.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/ledger_math.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/data/models/customer_model.dart';
import 'package:vayparpro/features/udhaar/data/models/udhaar_entry_model.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';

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

  BillModel _billFromDoc(DocumentSnapshot<Map<String, dynamic>> doc, String uid) {
    final data = doc.data()!;
    return BillModel.fromJson({
      ...data,
      'id': doc.id,
      'storeId': data['storeId'] ?? uid,
    });
  }

  Future<Map<String, ProductModel>> _readProductsInTx(
    Transaction tx,
    String uid,
    Iterable<BillLineItem> items,
  ) async {
    final result = <String, ProductModel>{};
    final ids = <String>{
      for (final item in items)
        if (item.productId.trim().isNotEmpty) item.productId.trim(),
    };
    for (final id in ids) {
      final snap = await tx.get(_productRef(uid, id));
      final data = snap.data();
      if (snap.exists && data != null) {
        result[id] = ProductModel.fromJson({
          ...data,
          'id': snap.id,
          'storeId': data['storeId'] ?? uid,
        });
      }
    }
    return result;
  }

  Future<CustomerModel?> _readCustomerInTx(
    Transaction tx,
    String uid,
    String customerId,
  ) async {
    if (customerId.trim().isEmpty) return null;
    final snap = await tx.get(_customersRef(uid).doc(customerId.trim()));
    final data = snap.data();
    if (!snap.exists || data == null) return null;
    return CustomerModel.fromJson({
      ...data,
      'id': snap.id,
      'storeId': data['storeId'] ?? uid,
    });
  }

  void _writeStockUpdates({
    required Transaction tx,
    required String uid,
    required Map<String, ProductModel> freshProducts,
    required Iterable<BillLineItem> items,
    required StockMovementType type,
    required double Function(BillLineItem item) deltaOf,
    required String note,
    required DateTime now,
    required List<Product> updatedProducts,
  }) {
    for (final item in items) {
      final product = freshProducts[item.productId];
      if (product == null || product.id.isEmpty) continue;

      final moveRef = _movementsRef(uid).doc();
      final res = LedgerMath.applyStockForLineItem(
        storeId: uid,
        product: product,
        item: item,
        type: type,
        delta: deltaOf(item),
        note: note,
        newMovementId: moveRef.id,
        now: now,
      );

      freshProducts[product.id] = ProductModel.fromEntity(res.product);
      tx.update(_productRef(uid, product.id), {
        'stockQuantity': res.product.stockQuantity,
        'updatedAt': Timestamp.fromDate(now),
      });

      final movement = res.movement;
      if (movement != null) {
        final model = StockMovementModel(
          id: movement.id,
          storeId: movement.storeId,
          productId: movement.productId,
          productName: movement.productName,
          unit: movement.unit,
          type: movement.type,
          quantityDelta: movement.quantityDelta,
          previousStock: movement.previousStock,
          newStock: movement.newStock,
          note: movement.note,
          createdAt: movement.createdAt,
        );
        tx.set(moveRef, model.toJson());
      }
      updatedProducts.add(res.product);
    }
  }

  void _writeUdhaarEntry(Transaction tx, String uid, UdhaarEntryModel model) {
    tx.set(_udhaarEntriesRef(uid).doc(model.id), model.toJson());
  }

  @override
  Future<List<BillModel>> getBills() async {
    final uid = _requireUid();
    final snapshot = await _billsRef(uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    return snapshot.docs.map((doc) => _billFromDoc(doc, uid)).toList();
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
    return snapshot.docs.map((doc) => _billFromDoc(doc, uid)).toList();
  }

  @override
  Future<BillModel?> getBillById(String billId) async {
    final cleanId = billId.trim();
    if (cleanId.isEmpty) return null;
    final uid = _requireUid();
    final doc = await _billsRef(uid).doc(cleanId).get();
    if (!doc.exists || doc.data() == null) return null;
    return _billFromDoc(doc, uid);
  }

  @override
  Future<CompleteBillResult> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final billRef = _billsRef(uid).doc();
    final hasUdhaar = bill.udhaarAmount > 0.001;
    final cleanPhone = Customer.normalizePhone(bill.customerPhone);

    // Resolve existing customer by unique 10-digit phone before transaction.
    var resolvedCustomerId = bill.customerId.trim();
    if (hasUdhaar && resolvedCustomerId.isEmpty) {
      final matchSnap = await _customersRef(uid)
          .where('phone', isEqualTo: cleanPhone)
          .limit(1)
          .get();
      if (matchSnap.docs.isNotEmpty) {
        resolvedCustomerId = matchSnap.docs.first.id;
      }
    }

    return _fireStore.runTransaction<CompleteBillResult>((tx) async {
      // Reads first
      final existingCustomer = hasUdhaar
          ? await _readCustomerInTx(tx, uid, resolvedCustomerId)
          : null;
      final freshProducts = await _readProductsInTx(tx, uid, bill.items);

      // Compute transitions using pure LedgerMath helpers
      Customer? updatedCustomer;
      String finalCustomerId = '';
      UdhaarEntryModel? entryModel;

      if (hasUdhaar) {
        final newCustomerRef = _customersRef(uid).doc();
        final newEntryRef = _udhaarEntriesRef(uid).doc();
        final udhaarRes = LedgerMath.applyUdhaarForBill(
          storeId: uid,
          billId: billRef.id,
          billNumber: bill.billNumber,
          udhaarAmount: bill.udhaarAmount,
          customerName: bill.customerName,
          cleanPhone: cleanPhone,
          newCustomerId: newCustomerRef.id,
          newEntryId: newEntryRef.id,
          existingCustomer: existingCustomer,
          now: now,
        );
        updatedCustomer = udhaarRes.customer;
        finalCustomerId = updatedCustomer.id;
        entryModel = UdhaarEntryModel(
          id: udhaarRes.entry.id,
          storeId: udhaarRes.entry.storeId,
          customerId: udhaarRes.entry.customerId,
          customerName: udhaarRes.entry.customerName,
          type: udhaarRes.entry.type,
          amountDelta: udhaarRes.entry.amountDelta,
          previousDue: udhaarRes.entry.previousDue,
          newDue: udhaarRes.entry.newDue,
          paymentMode: udhaarRes.entry.paymentMode,
          billId: udhaarRes.entry.billId,
          billNumber: udhaarRes.entry.billNumber,
          note: udhaarRes.entry.note,
          createdAt: udhaarRes.entry.createdAt,
        );

        final custRef = _customersRef(uid).doc(finalCustomerId);
        if (udhaarRes.isNew) {
          tx.set(custRef, CustomerModel.fromEntity(updatedCustomer).toJson());
        } else {
          tx.update(custRef, {
            'totalDue': updatedCustomer.totalDue,
            'lastActivityAt': Timestamp.fromDate(now),
            'updatedAt': Timestamp.fromDate(now),
          });
        }
      }

      final savedBill = BillModel.fromEntity(
        bill.copyWith(
          id: billRef.id,
          storeId: uid,
          customerId: finalCustomerId,
          customerPhone: hasUdhaar ? cleanPhone : bill.customerPhone.trim(),
          status: BillStatus.completed,
          createdAt: now,
          updatedAt: now,
        ),
      );

      tx.set(billRef, savedBill.toJson());
      if (entryModel != null) {
        _writeUdhaarEntry(tx, uid, entryModel);
      }

      final updatedProducts = <Product>[];
      _writeStockUpdates(
        tx: tx,
        uid: uid,
        freshProducts: freshProducts,
        items: savedBill.items,
        type: StockMovementType.sale,
        deltaOf: (item) => -item.quantity,
        note: savedBill.billNumber,
        now: now,
        updatedProducts: updatedProducts,
      );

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
      // Reads first
      final billSnap = await tx.get(billRef);
      if (!billSnap.exists || billSnap.data() == null) {
        throw StateError('Bill was not found.');
      }
      final freshBill = _billFromDoc(billSnap, uid);
      if (freshBill.isCancelled) {
        throw StateError('This bill is already cancelled.');
      }

      final existingCustomer = freshBill.udhaarAmount > 0.001
          ? await _readCustomerInTx(tx, uid, freshBill.customerId)
          : null;
      final freshProducts = await _readProductsInTx(tx, uid, freshBill.items);

      // Atomic writes
      tx.update(billRef, {
        'status': BillStatus.cancelled.name,
        'cancelReason': cleanReason,
        'cancelledAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });

      Customer? updatedCustomer;
      if (existingCustomer != null) {
        final newEntryRef = _udhaarEntriesRef(uid).doc();
        final res = LedgerMath.reverseUdhaarForCancel(
          storeId: uid,
          bill: freshBill,
          cleanReason: cleanReason,
          newEntryId: newEntryRef.id,
          existingCustomer: existingCustomer,
          now: now,
        );
        updatedCustomer = res.customer;
        tx.update(_customersRef(uid).doc(existingCustomer.id), {
          'totalDue': updatedCustomer.totalDue,
          'lastActivityAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        });
        final entry = res.entry;
        if (entry != null) {
          _writeUdhaarEntry(
            tx,
            uid,
            UdhaarEntryModel(
              id: entry.id,
              storeId: entry.storeId,
              customerId: entry.customerId,
              customerName: entry.customerName,
              type: entry.type,
              amountDelta: entry.amountDelta,
              previousDue: entry.previousDue,
              newDue: entry.newDue,
              paymentMode: entry.paymentMode,
              billId: entry.billId,
              billNumber: entry.billNumber,
              note: entry.note,
              createdAt: entry.createdAt,
            ),
          );
        }
      }

      final updatedProducts = <Product>[];
      _writeStockUpdates(
        tx: tx,
        uid: uid,
        freshProducts: freshProducts,
        items: freshBill.items,
        type: StockMovementType.returnSale,
        deltaOf: (item) => item.quantity,
        note: 'Cancelled ${freshBill.billNumber}',
        now: now,
        updatedProducts: updatedProducts,
      );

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
