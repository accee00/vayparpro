part of 'product_bloc.dart';

sealed class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

final class LoadProducts extends ProductEvent {
  const LoadProducts({this.force = false});

  final bool force;

  @override
  List<Object?> get props => [force];
}

final class SaveProductRequested extends ProductEvent {
  const SaveProductRequested(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

final class ToggleProductActiveRequested extends ProductEvent {
  const ToggleProductActiveRequested({
    required this.productId,
    required this.isActive,
  });

  final String productId;
  final bool isActive;

  @override
  List<Object?> get props => [productId, isActive];
}

final class DeleteProductRequested extends ProductEvent {
  const DeleteProductRequested(this.productId);

  final String productId;

  @override
  List<Object?> get props => [productId];
}

final class ProductSearchChanged extends ProductEvent {
  const ProductSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class ProductFilterChanged extends ProductEvent {
  const ProductFilterChanged(this.filter);

  final ProductFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class ProductCategoryChanged extends ProductEvent {
  const ProductCategoryChanged(this.category);

  final String? category;

  @override
  List<Object?> get props => [category];
}

final class ClearProductFilters extends ProductEvent {
  const ClearProductFilters();
}

final class ProductStockUpdated extends ProductEvent {
  const ProductStockUpdated(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

final class ResetProducts extends ProductEvent {
  const ResetProducts();
}
