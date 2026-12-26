import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/udhaar/data/datasources/udhaar_remote_data_source.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/domain/repositories/udhaar_repository.dart';

class UdhaarRepositoryImpl implements UdhaarRepository {
  UdhaarRepositoryImpl({required this._remoteDataSource});

  final UdhaarRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, List<Customer>>> getCustomers() async {
    try {
      final list = await _remoteDataSource.getCustomers();
      return right(list);
    } on FirebaseAuthException catch (e, st) {
      logError('[getCustomers] auth error', e, st);
      return left(
        const Failure(
          'Please sign in again to load customers.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[getCustomers] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getCustomers] error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Customer>> saveCustomer({
    required Customer customer,
    double openingDue = 0,
    String openingNote = '',
  }) async {
    try {
      final saved = await _remoteDataSource.saveCustomer(
        customer: customer,
        openingDue: openingDue,
        openingNote: openingNote,
      );
      return right(saved);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError('[saveCustomer] auth error', e, st);
      return left(
        const Failure(
          'Please sign in again to save customer.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[saveCustomer] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[saveCustomer] error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, List<UdhaarEntry>>> getEntries({
    String? customerId,
  }) async {
    try {
      final list = await _remoteDataSource.getEntries(customerId: customerId);
      return right(list);
    } on FirebaseAuthException catch (e, st) {
      logError('[getEntries] auth error', e, st);
      return left(
        const Failure(
          'Please sign in again to load ledger.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[getEntries] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getEntries] error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, RecordUdhaarResult>> recordEntry({
    required Customer customer,
    required UdhaarEntryType type,
    required double amount,
    UdhaarPaymentMode paymentMode = UdhaarPaymentMode.none,
    String note = '',
  }) async {
    try {
      final result = await _remoteDataSource.recordEntry(
        customer: customer,
        type: type,
        amount: amount,
        paymentMode: paymentMode,
        note: note,
      );
      return right(result);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError('[recordUdhaarEntry] auth error', e, st);
      return left(
        const Failure(
          'Please sign in again to update udhaar.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[recordUdhaarEntry] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[recordUdhaarEntry] error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to access udhaar records.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Customer record was not found.',
        errorType: ErrorType.notFound,
      ),
      'unavailable' => const Failure(
        'No internet connection. Please check your network.',
        errorType: ErrorType.network,
      ),
      _ => const Failure('Something went wrong. Please try again.'),
    };
  }
}
