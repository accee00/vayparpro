part of 'product_bloc.dart';

enum ProductStatus { initial, loading, loaded, saving, saved, deleted, failure }

enum ProductFilter {
  all('All'),
  packaged('Packaged'),
  loose('Loose'),
  lowStock('Low stock'),
  inactive('Inactive');

  const ProductFilter(this.label);

  final String label;
}

class ProductState extends Equatable {
  const ProductState({
    this.status = ProductStatus.initial,
    this.products = const [],
    this.searchQuery = '',
    this.activeFilter = ProductFilter.all,
    this.selectedCategory,
    this.errorMessage,
    this.successMessage,
  });

  final ProductStatus status;
  final List<Product> products;
  final String searchQuery;
  final ProductFilter activeFilter;
  final String? selectedCategory;
  final String? errorMessage;
  final String? successMessage;

  bool get isLoading => status == ProductStatus.loading;
  bool get isSaving => status == ProductStatus.saving;
  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty ||
      activeFilter != ProductFilter.all ||
      (selectedCategory != null && selectedCategory!.isNotEmpty);

  List<String> get categories {
    final set = <String>{};
    for (final p in products) {
      final cat = p.category.trim();
      if (cat.isNotEmpty) set.add(cat);
    }
    final list = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  List<Product> get filteredProducts {
    return products
        .where((product) {
          if (!product.matchesQuery(searchQuery)) return false;
          if (selectedCategory != null &&
              selectedCategory!.isNotEmpty &&
              product.category.trim().toLowerCase() !=
                  selectedCategory!.toLowerCase()) {
            return false;
          }
          return switch (activeFilter) {
            ProductFilter.all => true,
            ProductFilter.packaged =>
              product.productType == ProductType.packaged,
            ProductFilter.loose => product.productType == ProductType.loose,
            ProductFilter.lowStock =>
              product.isLowStock || product.isOutOfStock,
            ProductFilter.inactive => !product.isActive,
          };
        })
        .toList(growable: false);
  }

  int get activeCount => products.where((p) => p.isActive).length;

  int get lowStockAlertCount =>
      products.where((p) => p.isLowStock || p.isOutOfStock).length;

  double get estimatedInventoryValue =>
      products.fold<double>(0, (sum, p) => sum + p.inventoryValue);

  ProductState copyWith({
    ProductStatus? status,
    List<Product>? products,
    String? searchQuery,
    ProductFilter? activeFilter,
    String? selectedCategory,
    bool clearCategory = false,
    String? errorMessage,
    String? successMessage,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      activeFilter: activeFilter ?? this.activeFilter,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    products,
    searchQuery,
    activeFilter,
    selectedCategory,
    errorMessage,
    successMessage,
  ];
}
