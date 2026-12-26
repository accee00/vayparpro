import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

abstract interface class ProductRemoteDataSource {
  Future<List<ProductModel>> getProducts();

  Future<ProductModel> saveProduct(ProductModel product);

  Future<void> setProductActive({
    required String productId,
    required bool isActive,
  });

  Future<void> deleteProduct(String productId);
}

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  ProductRemoteDataSourceImpl({required this._auth, required this._fireStore});

  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;

  CollectionReference<Map<String, dynamic>> _productsRef(String uid) {
    return _fireStore
        .collection(FirestoreCollections.stores)
        .doc(uid)
        .collection(FirestoreCollections.products);
  }

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to manage products.',
      );
    }
    return user.uid;
  }

  @override
  Future<List<ProductModel>> getProducts() async {
    final uid = _requireUid();
    final snapshot = await _productsRef(uid).orderBy('name').get();
    return snapshot.docs
        .map(
          (doc) => ProductModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
  }

  @override
  Future<ProductModel> saveProduct(ProductModel product) async {
    final uid = _requireUid();
    final ref = product.id.trim().isEmpty
        ? _productsRef(uid).doc()
        : _productsRef(uid).doc(product.id.trim());

    final cleanedBarcodes = <String>[];
    final seen = <String>{};
    for (final raw in product.barcodes) {
      final code = raw.trim();
      if (code.isNotEmpty && seen.add(code)) {
        cleanedBarcodes.add(code);
        if (cleanedBarcodes.length >= 20) break;
      }
    }

    // Server-side duplicate barcode guard in parallel (works even when ProductBloc isn't loaded).
    if (cleanedBarcodes.isNotEmpty) {
      final snapshots = await Future.wait(
        cleanedBarcodes.map(
          (code) => _productsRef(uid)
              .where('barcodes', arrayContains: code)
              .limit(2)
              .get(),
        ),
      );
      for (var i = 0; i < cleanedBarcodes.length; i++) {
        final code = cleanedBarcodes[i];
        for (final doc in snapshots[i].docs) {
          if (doc.id != ref.id) {
            final existingName =
                (doc.data()['name'] as String?) ?? 'another product';
            throw StateError(
              'Barcode "$code" is already used by $existingName.',
            );
          }
        }
      }
    }

    final now = DateTime.now();
    final validUnit = product.unit.type == product.productType
        ? product.unit
        : ProductUnit.defaultFor(product.productType);

    final model = product.copyWith(
      id: ref.id,
      storeId: uid,
      name: product.name.trim(),
      category: product.category.trim(),
      barcodes: cleanedBarcodes,
      unit: validUnit,
      imageUrl: product.imageUrl.trim(),
      createdAt: product.createdAt ?? now,
      updatedAt: now,
    );

    if (product.id.trim().isEmpty) {
      await ref.set(model.toJson());
    } else {
      await ref.set(model.toJson(), SetOptions(merge: true));
    }

    return model;
  }

  @override
  Future<void> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    final uid = _requireUid();
    await _productsRef(uid).doc(productId).update({
      'isActive': isActive,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  @override
  Future<void> deleteProduct(String productId) async {
    final uid = _requireUid();
    await _productsRef(uid).doc(productId).delete();
  }
}
