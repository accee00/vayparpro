import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/core/usecase/usecase.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/get_products_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/save_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/toggle_product_active_usecase.dart';

part 'product_event.dart';
part 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  ProductBloc({
    required this._getProductsUseCase,
    required this._saveProductUseCase,
    required this._toggleProductActiveUseCase,
    required this._deleteProductUseCase,
  }) : super(const ProductState()) {
    on<LoadProducts>(_onLoadProducts);
    on<SaveProductRequested>(_onSaveProduct);
    on<ToggleProductActiveRequested>(_onToggleActive);
    on<DeleteProductRequested>(_onDeleteProduct);
    on<ProductSearchChanged>(_onSearchChanged);
    on<ProductFilterChanged>(_onFilterChanged);
    on<ProductCategoryChanged>(_onCategoryChanged);
    on<ClearProductFilters>(_onClearFilters);
    on<ProductStockUpdated>(_onProductStockUpdated);
    on<ResetProducts>((_, emit) => emit(const ProductState()));
  }

  final GetProductsUseCase _getProductsUseCase;
  final SaveProductUseCase _saveProductUseCase;
  final ToggleProductActiveUseCase _toggleProductActiveUseCase;
  final DeleteProductUseCase _deleteProductUseCase;

  Future<void> _onLoadProducts(
    LoadProducts event,
    Emitter<ProductState> emit,
  ) async {
    if (!event.force &&
        state.status != ProductStatus.initial &&
        state.status != ProductStatus.failure) {
      return;
    }

    emit(state.copyWith(status: ProductStatus.loading));
    final result = await _getProductsUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ProductStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (products) => emit(
        state.copyWith(
          status: ProductStatus.loaded,
          products: _sorted(products),
        ),
      ),
    );
  }

  Future<void> _onSaveProduct(
    SaveProductRequested event,
    Emitter<ProductState> emit,
  ) async {
    final incomingCodes = event.product.barcodes
        .map((b) => b.trim().toLowerCase())
        .where((b) => b.isNotEmpty)
        .toSet();
    if (incomingCodes.isNotEmpty) {
      for (final existing in state.products) {
        if (existing.id == event.product.id) continue;
        for (final code in existing.barcodes) {
          if (incomingCodes.contains(code.trim().toLowerCase())) {
            emit(
              state.copyWith(
                status: ProductStatus.failure,
                errorMessage:
                    'Barcode "${code.trim()}" is already used by "${existing.name}".',
              ),
            );
            return;
          }
        }
      }
    }

    final isCreate = event.product.id.trim().isEmpty;
    emit(state.copyWith(status: ProductStatus.saving));

    final result = await _saveProductUseCase(event.product);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ProductStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (saved) {
        final updated = [
          for (final p in state.products)
            if (p.id != saved.id) p,
          saved,
        ];
        emit(
          state.copyWith(
            status: ProductStatus.saved,
            products: _sorted(updated),
            successMessage: isCreate
                ? '${saved.name} added to stock'
                : '${saved.name} updated',
          ),
        );
      },
    );
  }

  Future<void> _onToggleActive(
    ToggleProductActiveRequested event,
    Emitter<ProductState> emit,
  ) async {
    final previous = state.products;
    final optimistic = [
      for (final p in previous)
        if (p.id == event.productId)
          p.copyWith(isActive: event.isActive, updatedAt: DateTime.now())
        else
          p,
    ];
    emit(state.copyWith(status: ProductStatus.loaded, products: optimistic));

    final result = await _toggleProductActiveUseCase(
      ToggleProductActiveParams(
        productId: event.productId,
        isActive: event.isActive,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ProductStatus.failure,
          products: previous,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: ProductStatus.loaded,
          successMessage: event.isActive
              ? 'Product marked active'
              : 'Product marked inactive',
        ),
      ),
    );
  }

  Future<void> _onDeleteProduct(
    DeleteProductRequested event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.saving));
    final result = await _deleteProductUseCase(event.productId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: ProductStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (_) {
        final remaining = state.products
            .where((p) => p.id != event.productId)
            .toList(growable: false);
        emit(
          state.copyWith(
            status: ProductStatus.deleted,
            products: remaining,
            successMessage: 'Product deleted',
          ),
        );
      },
    );
  }

  void _onSearchChanged(
    ProductSearchChanged event,
    Emitter<ProductState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onFilterChanged(
    ProductFilterChanged event,
    Emitter<ProductState> emit,
  ) {
    emit(state.copyWith(activeFilter: event.filter));
  }

  void _onCategoryChanged(
    ProductCategoryChanged event,
    Emitter<ProductState> emit,
  ) {
    final next = event.category == state.selectedCategory
        ? null
        : event.category;
    emit(state.copyWith(selectedCategory: next, clearCategory: next == null));
  }

  void _onClearFilters(ClearProductFilters event, Emitter<ProductState> emit) {
    emit(
      state.copyWith(
        searchQuery: '',
        activeFilter: ProductFilter.all,
        clearCategory: true,
      ),
    );
  }

  void _onProductStockUpdated(
    ProductStockUpdated event,
    Emitter<ProductState> emit,
  ) {
    final updated = [
      for (final p in state.products)
        if (p.id == event.product.id) event.product else p,
    ];
    emit(state.copyWith(status: ProductStatus.loaded, products: updated));
  }

  List<Product> _sorted(List<Product> items) {
    final list = List<Product>.from(items);
    list.sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }
}
