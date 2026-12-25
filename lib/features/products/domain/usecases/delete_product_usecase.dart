import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';

class DeleteProductUseCase implements UseCase<void, String> {
  DeleteProductUseCase(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, void>> call(String params) {
    return _repository.deleteProduct(params);
  }
}
