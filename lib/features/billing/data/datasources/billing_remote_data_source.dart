import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/billing/data/models/bill_model.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

abstract interface class BillingRemoteDataSource {
  Future<List<BillModel>> getBills();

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
  Future<CompleteBillResult> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final billRef = _billsRef(uid).doc();

    final savedBill = BillModel.fromEntity(
      bill.copyWith(
        id: billRef.id,
        storeId: uid,
        status: BillStatus.completed,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final batch = _fireStore.batch();
    batch.set(billRef, savedBill.toJson());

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
    );
  }
}
