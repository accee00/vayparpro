import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

abstract interface class ProductRepository {
  Future<Either<Failure, List<Product>>> getProducts();

  Future<Either<Failure, Product>> saveProduct(Product product);

  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  });

  Future<Either<Failure, void>> deleteProduct(String productId);
}
