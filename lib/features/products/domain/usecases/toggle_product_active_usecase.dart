import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';

class ToggleProductActiveParams extends Equatable {
  const ToggleProductActiveParams({
    required this.productId,
    required this.isActive,
  });

  final String productId;
  final bool isActive;

  @override
  List<Object?> get props => [productId, isActive];
}

class ToggleProductActiveUseCase
    implements UseCase<void, ToggleProductActiveParams> {
  ToggleProductActiveUseCase(this._repository);

  final ProductRepository _repository;

  @override
  Future<Either<Failure, void>> call(ToggleProductActiveParams params) {
    return _repository.setProductActive(
      productId: params.productId,
      isActive: params.isActive,
    );
  }
}
