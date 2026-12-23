import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/store_setup/data/models/store_profile_model.dart';

abstract interface class StoreSetupDatasource {
  Future<StoreProfileModel> setStoreProfile(StoreProfileModel storeProfile);

  Future<StoreProfileModel?> getStoreProfile();
}

class StoreSetupDatasourceImpl implements StoreSetupDatasource {
  StoreSetupDatasourceImpl({required this._auth, required this._fireStore});

  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;

  @override
  Future<StoreProfileModel> setStoreProfile(
    StoreProfileModel storeProfile,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to save store details.',
      );
    }

    final model = storeProfile.copyWith(
      ownerId: user.uid,
      storeName: storeProfile.storeName.trim(),
      phone: storeProfile.phone.trim(),
      address: storeProfile.address.trim(),
      gstin: storeProfile.gstin.trim().toUpperCase(),
      upiId: storeProfile.upiId.trim(),
      upiDisplayName: storeProfile.upiDisplayName.trim(),
      receiptFooter: storeProfile.receiptFooter.trim(),
    );

    final batch = _fireStore.batch();
    batch.set(
      _fireStore.collection(FirestoreCollections.stores).doc(user.uid),
      model.toJson(),
      SetOptions(merge: true),
    );
    batch.update(
      _fireStore.collection(FirestoreCollections.users).doc(user.uid),
      {'storeId': user.uid},
    );
    await batch.commit();

    return model;
  }

  @override
  Future<StoreProfileModel?> getStoreProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to load store details.',
      );
    }

    final doc = await _fireStore
        .collection(FirestoreCollections.stores)
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;

    return StoreProfileModel.fromJson({
      ...data,
      'ownerId': data['ownerId'] ?? user.uid,
    });
  }
}
