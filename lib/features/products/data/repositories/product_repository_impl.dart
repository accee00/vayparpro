import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/products/data/datasources/product_remote_data_source.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl({required this._remoteDataSource});

  final ProductRemoteDataSource _remoteDataSource;

  @override
  Future<Either<Failure, List<Product>>> getProducts() async {
    logInfo('[getProducts] → request');
    try {
      final products = await _remoteDataSource.getProducts();
      logInfo('[getProducts] ← response: count=${products.length}');
      return right(products);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[getProducts] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to load your products.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[getProducts] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[getProducts] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, Product>> saveProduct(Product product) async {
    logInfo(
      '[saveProduct] → request: id=${product.id}, name=${product.name.trim()}, type=${product.productType.name}',
    );
    try {
      final saved = await _remoteDataSource.saveProduct(
        ProductModel.fromEntity(product),
      );
      logInfo('[saveProduct] ← response: id=${saved.id}');
      return right(saved);
    } on StateError catch (e) {
      return left(Failure(e.message, errorType: ErrorType.validation));
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[saveProduct] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to save this product.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[saveProduct] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[saveProduct] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    logInfo('[setProductActive] → id=$productId, isActive=$isActive');
    try {
      await _remoteDataSource.setProductActive(
        productId: productId,
        isActive: isActive,
      );
      return right(null);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[setProductActive] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to update this product.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[setProductActive] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[setProductActive] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String productId) async {
    logInfo('[deleteProduct] → id=$productId');
    try {
      await _remoteDataSource.deleteProduct(productId);
      return right(null);
    } on FirebaseAuthException catch (e, st) {
      logError(
        '[deleteProduct] FirebaseAuthException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(
        const Failure(
          'Please sign in again to delete this product.',
          errorType: ErrorType.auth,
        ),
      );
    } on FirebaseException catch (e, st) {
      logError(
        '[deleteProduct] FirebaseException(${e.code}): ${e.message}',
        e,
        st,
      );
      return left(_mapFirebaseException(e));
    } catch (e, st) {
      logError('[deleteProduct] Unexpected error', e, st);
      return left(const Failure('Something went wrong. Please try again.'));
    }
  }

  Failure _mapFirebaseException(FirebaseException e) {
    return switch (e.code) {
      'permission-denied' => const Failure(
        'You do not have permission to modify products.',
        errorType: ErrorType.permissionDenied,
      ),
      'not-found' => const Failure(
        'Product was not found.',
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
