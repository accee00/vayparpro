import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';

class SaveProductUseCase implements UseCase<Product, Product> {
  SaveProductUseCase(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, Product>> call(Product params) {
    return _repository.saveProduct(params);
  }
}
