import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/udhaar/data/models/customer_model.dart';
import 'package:vayparpro/features/udhaar/data/models/udhaar_entry_model.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

abstract interface class UdhaarRemoteDataSource {
  Future<List<CustomerModel>> getCustomers();

  Future<CustomerModel> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  });

  Future<List<UdhaarEntryModel>> getEntries({String? customerId});

  Future<RecordUdhaarResult> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  });
}

class UdhaarRemoteDataSourceImpl implements UdhaarRemoteDataSource {
  UdhaarRemoteDataSourceImpl({required this._auth, required this._fireStore});

  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;

  String _requireUid() {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'You must be signed in to manage udhaar.',
      );
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> _customersRef(String uid) =>
      _fireStore
          .collection(FirestoreCollections.stores)
          .doc(uid)
          .collection(FirestoreCollections.customers);

  CollectionReference<Map<String, dynamic>> _entriesRef(String uid) => _fireStore
      .collection(FirestoreCollections.stores)
      .doc(uid)
      .collection(FirestoreCollections.udhaarEntries);

  @override
  Future<List<CustomerModel>> getCustomers() async {
    final uid = _requireUid();
    final snapshot = await _customersRef(uid).get();
    final list = snapshot.docs
        .map(
          (doc) => CustomerModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
    list.sort((a, b) {
      final dueCmp = b.totalDue.compareTo(a.totalDue);
      if (dueCmp != 0) return dueCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  @override
  Future<CustomerModel> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  }) async {
    final uid = _requireUid();
    final now = DateTime.now();
    final isNew = customer.id.trim().isEmpty;
    final ref = isNew
        ? _customersRef(uid).doc()
        : _customersRef(uid).doc(customer.id.trim());

    final cleanPhone = Customer.normalizePhone(customer.phone);
    if (!Customer.isValidPhone(cleanPhone)) {
      throw StateError('Enter a valid 10-digit phone number.');
    }
    final dupSnap = await _customersRef(uid)
        .where('phone', isEqualTo: cleanPhone)
        .limit(2)
        .get();
    for (final doc in dupSnap.docs) {
      if (doc.id != ref.id) {
        final existingName = (doc.data()['name'] as String?) ?? 'Another customer';
        throw StateError('$existingName already uses this phone number.');
      }
    }

    final initialDue = isNew && openingDue > 0 ? openingDue : customer.totalDue;

    final saved = CustomerModel(
      id: ref.id,
      storeId: uid,
      name: customer.name.trim(),
      phone: cleanPhone,
      totalDue: initialDue,
      note: customer.note.trim(),
      lastActivityAt: isNew ? now : (customer.lastActivityAt ?? now),
      createdAt: customer.createdAt ?? now,
      updatedAt: now,
    );

    final batch = _fireStore.batch();
    batch.set(ref, saved.toJson());

    if (isNew && openingDue > 0) {
      final entryRef = _entriesRef(uid).doc();
      final entry = UdhaarEntryModel(
        id: entryRef.id,
        storeId: uid,
        customerId: ref.id,
        customerName: saved.name,
        type: UdhaarEntryType.manualCredit,
        amountDelta: openingDue,
        previousDue: 0,
        newDue: openingDue,
        paymentMode: UdhaarPaymentMode.none,
        note: openingNote.trim().isEmpty ? 'Opening udhaar' : openingNote.trim(),
        createdAt: now,
      );
      batch.set(entryRef, entry.toJson());
    }

    await batch.commit();
    return saved;
  }

  @override
  Future<List<UdhaarEntryModel>> getEntries({String? customerId}) async {
    final uid = _requireUid();
    Query<Map<String, dynamic>> query = _entriesRef(uid);
    if (customerId != null && customerId.trim().isNotEmpty) {
      query = query.where('customerId', isEqualTo: customerId.trim());
    }
    final snapshot = await query
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    return snapshot.docs
        .map(
          (doc) => UdhaarEntryModel.fromJson({
            ...doc.data(),
            'id': doc.id,
            'storeId': doc.data()['storeId'] ?? uid,
          }),
        )
        .toList();
  }

  @override
  Future<RecordUdhaarResult> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  }) async {
    if (amount <= 0) {
      throw StateError('Enter an amount greater than ₹0.');
    }
    final uid = _requireUid();
    final now = DateTime.now();
    final customerRef = _customersRef(uid).doc(customer.id);
    final entryRef = _entriesRef(uid).doc();

    return _fireStore.runTransaction<RecordUdhaarResult>((tx) async {
      final snap = await tx.get(customerRef);
      final data = snap.data();
      if (!snap.exists || data == null) {
        throw StateError('Customer record was not found.');
      }

      final freshCustomer = CustomerModel.fromJson({
        ...data,
        'id': snap.id,
        'storeId': data['storeId'] ?? uid,
      });

      final prevDue = freshCustomer.totalDue;
      final signedDelta = type.increasesDue ? amount : -amount;

      if (!type.increasesDue && amount > prevDue + 0.001) {
        throw StateError('Payment cannot exceed pending udhaar balance.');
      }

      final nextDue = (prevDue + signedDelta).clamp(0, 100000000).toDouble();
      final updatedCustomer = CustomerModel.fromEntity(
        freshCustomer.copyWith(
          totalDue: nextDue,
          lastActivityAt: now,
          updatedAt: now,
        ),
      );

      final entry = UdhaarEntryModel(
        id: entryRef.id,
        storeId: uid,
        customerId: freshCustomer.id,
        customerName: freshCustomer.name.trim(),
        type: type,
        amountDelta: signedDelta,
        previousDue: prevDue,
        newDue: nextDue,
        paymentMode: type == UdhaarEntryType.payment
            ? paymentMode
            : UdhaarPaymentMode.none,
        note: note.trim(),
        createdAt: now,
      );

      tx.update(customerRef, {
        'totalDue': nextDue,
        'lastActivityAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
      tx.set(entryRef, entry.toJson());

      return RecordUdhaarResult(customer: updatedCustomer, entry: entry);
    });
  }
}
