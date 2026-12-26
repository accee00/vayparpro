import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/inventory/data/models/stock_movement_model.dart';
import 'package:vayparpro/features/inventory/domain/entities/stock_movement.dart';
import 'package:vayparpro/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

abstract interface class InventoryRemoteDataSource {
  Future<StockAdjustmentResult> adjustStock({
    required Product product,
    required StockMovementType type,
    required double quantityDelta,
    String note = '',
  });

  Future<List<StockMovementModel>> getStockMovements({String? productId});
}

class InventoryRemoteDataSourceImpl implements InventoryRemoteDataSource {
  InventoryRemoteDataSourceImpl({
    required this._auth,
    required this._fireStore,
  });

  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to manage inventory.',
      );
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _movementsRef(String uid) =>
      _fireStore
          .collection(FirestoreCollections.stores)
          .doc(uid)
          .collection(FirestoreCollections.stockMovements);

  DocumentReference<Map<String, dynamic>> _productRef(
    String uid,
    String productId,
  ) => _fireStore
      .collection(FirestoreCollections.stores)
      .doc(uid)
      .collection(FirestoreCollections.products)
      .doc(productId);

  @override
  Future<StockAdjustmentResult> adjustStock({
    required Product product,
    required StockMovementType type,
    required double quantityDelta,
    String note = '',
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final prodRef = _productRef(uid, product.id);
    final moveRef = _movementsRef(uid).doc();

    return _fireStore.runTransaction<StockAdjustmentResult>((tx) async {
      final prodSnap = await tx.get(prodRef);
      final prodData = prodSnap.data();
      if (!prodSnap.exists || prodData == null) {
        throw StateError('Product was not found.');
      }

      final freshProduct = ProductModel.fromJson({
        ...prodData,
        'id': prodSnap.id,
        'storeId': prodData['storeId'] ?? uid,
      });

      final previous = freshProduct.stockQuantity;
      final nextStock = (previous + quantityDelta)
          .clamp(0, 10000000)
          .toDouble();
      final actualDelta = nextStock - previous;
      if (actualDelta == 0) {
        throw StateError('Stock quantity did not change.');
      }

      final movement = StockMovementModel(
        id: moveRef.id,
        storeId: uid,
        productId: freshProduct.id,
        productName: freshProduct.name.trim(),
        unit: freshProduct.unit,
        type: type,
        quantityDelta: actualDelta,
        previousStock: previous,
        newStock: nextStock,
        note: note.trim(),
        createdAt: now,
      );

      tx.update(prodRef, {
        'stockQuantity': nextStock,
        'updatedAt': Timestamp.fromDate(now),
      });
      tx.set(moveRef, movement.toJson());

      return StockAdjustmentResult(
        updatedProduct: freshProduct.copyWith(
          stockQuantity: nextStock,
          updatedAt: now,
        ),
        movement: movement,
      );
    });
  }

  @override
  Future<List<StockMovementModel>> getStockMovements({
    String? productId,
  }) async {
    final uid = _requireUid();
    Query<Map<String, dynamic>> query = _movementsRef(uid);
    if (productId != null && productId.trim().isNotEmpty) {
      query = query.where('productId', isEqualTo: productId.trim());
    }
    final snapshot = await query
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();

    return snapshot.docs
        .map(
          (doc) => StockMovementModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
  }
}
