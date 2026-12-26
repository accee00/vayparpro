import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vayparpro/core/constants/firestore_collections.dart';
import 'package:vayparpro/features/auth/data/models/user_model.dart';

abstract interface class AuthRemoteDataSource {
  Future<UserModel> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  });

  Future<UserModel> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<void> logOut();

  Stream<UserModel?> getCurrentUser();
}

/// Quick note on why there's no `try/catch` here:
///
/// In Dart, if you don't catch an error, it automatically bubbles up to the
/// caller with its original stack trace intact — no need to wrap calls just
/// to `rethrow` them.
///
/// So we let `FirebaseAuthException`, `FirebaseException`, and any other
/// errors flow straight up to `AuthRepositoryImpl`, keeping all error-to-`Failure`
/// mapping in one easy-to-find place.
///
/// Tip: only add `try/catch` in this class when you actually want to do
/// something with the error first (like logging it, rolling back a partial
/// signup, or wrapping it into a custom exception).
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _fireStore;
  AuthRemoteDataSourceImpl({required this._auth, required this._fireStore});

  @override
  Future<UserModel> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-creation-failed',
        message: 'User creation failed. Please try again.',
      );
    }

    await user.updateDisplayName(cleanName);

    final userModel = UserModel(
      uid: user.uid,
      name: cleanName,
      email: user.email ?? cleanEmail,
    );

    await _fireStore
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .set(userModel.toJson());

    return userModel;
  }

  @override
  Future<UserModel> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();

    final credential = await _auth.signInWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );
    final User? user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'sign-in-failed',
        message: 'Sign in failed. Please try again.',
      );
    }

    return _fetchOrFallbackUser(user, fallbackEmail: cleanEmail);
  }

  @override
  Stream<UserModel?> getCurrentUser() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      return _fetchOrFallbackUser(user);
    });
  }

  @override
  Future<void> logOut() {
    return _auth.signOut();
  }

  Future<UserModel> _fetchOrFallbackUser(
    User user, {
    String fallbackEmail = '',
  }) async {
    final doc = await _fireStore
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .get();
    final data = doc.data();
    if (doc.exists && data != null) {
      return UserModel.fromJson({...data, 'uid': data['uid'] ?? user.uid});
    }

    final fallbackUser = UserModel(
      uid: user.uid,
      name: (user.displayName ?? '').trim().isEmpty
          ? 'Store Owner'
          : user.displayName!.trim(),
      email: user.email ?? fallbackEmail,
    );
    await _fireStore
        .collection(FirestoreCollections.users)
        .doc(user.uid)
        .set(fallbackUser.toJson());
    return fallbackUser;
  }
}
