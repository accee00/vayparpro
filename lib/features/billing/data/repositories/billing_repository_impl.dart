import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/billing/data/datasources/billing_remote_data_source.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/domain/ledger_math.dart';
import 'package:vayparpro/features/billing/domain/repositories/billing_repository.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

class BillingRepositoryImpl implements BillingRepository {
  BillingRepositoryImpl({required this._remoteDataSource});

  final BillingRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, List<Bill>>> getBills() async {
    logInfo('[getBills] → request');
    try {
      final list = await _remoteDataSource.getBills();
      logInfo('[getBills] ← count=${list.length}');
      return right(list);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[getBills] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to load bills.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[getBills] FirebaseException(${e.code}): ${e.message}', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getBills] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, List<Bill>>> getBillsForMonth(DateTime month) async {
    try {
      final list = await _remoteDataSource.getBillsForMonth(month);
      return right(list);
    } on FirebaseAuthException catch (e, st) {
      logError('[getBillsForMonth] FirebaseAuthException(${e.code})', e, st);
      return left(
        const Failure(
          'Please sign in again to load monthly reports.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[getBillsForMonth] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getBillsForMonth] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Bill?>> getBillById(String billId) async {
    try {
      final bill = await _remoteDataSource.getBillById(billId);
      return right(bill);
    } on FirebaseAuthException catch (e, st) {
      logError('[getBillById] FirebaseAuthException(${e.code})', e, st);
      return left(
        const Failure(
          'Please sign in again to view this bill.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError('[getBillById] FirebaseException(${e.code})', e, st);
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getBillById] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, CompleteBillResult>> completeBill({
    required Bill bill,
    required Map<String, Product> productsById,
  }) async {
    final validationError = LedgerMath.validateUdhaarCustomer(bill);
    if (validationError != null) {
      return left(Failure(validationError, errorType: ErrorType.validation));
    }

    logInfo(
      '[completeBill] → billNumber=${bill.billNumber}, items=${bill.items.length}, total=${bill.total}',
    );
    try {
      final res = await _remoteDataSource.completeBill(
        bill: bill,
        productsById: productsById,
      );
      logInfo('[completeBill] ← id=${res.bill.id}');
      return right(res);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[completeBill] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to complete this bill.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[completeBill] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[completeBill] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, CancelBillResult>> cancelBill({
    required Bill bill,
    required String reason,
    required Map<String, Product> productsById,
  }) async {
    if (bill.isCancelled) {
      return left(
        const Failure(
          'This bill is already cancelled.',
          errorType: ErrorType.validation,
        ),
      );
    }

    logInfo('[cancelBill] → id=${bill.id}');
    try {
      final res = await _remoteDataSource.cancelBill(
        bill: bill,
        reason: reason,
        productsById: productsById,
      );
      logInfo('[cancelBill] ← cancelled id=${res.bill.id}');
      return right(res);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[cancelBill] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to cancel this bill.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[cancelBill] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[cancelBill] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to access bills.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Bill was not found.',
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
