import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';

class GetProductsUseCase implements UseCase<List<Product>, NoParams> {
  GetProductsUseCase(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, List<Product>>> call(NoParams params) {
    return _repository.getProducts();
  }
}
