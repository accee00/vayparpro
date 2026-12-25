import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vayparpro/core/error/failure.dart';
import 'package:vayparpro/features/products/data/models/product_model.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/domain/repositories/product_repository.dart';
import 'package:vayparpro/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/get_products_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/save_product_usecase.dart';
import 'package:vayparpro/features/products/domain/usecases/toggle_product_active_usecase.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

class _FakeProductRepository implements ProductRepository {
  _FakeProductRepository([List<Product>? initial])
    : _items = List<Product>.from(initial ?? const []);

  final List<Product> _items;
  int _seq = 1;

  @override
  Future<Either<Failure, List<Product>>> getProducts() async =>
      right(List<Product>.from(_items));

  @override
  Future<Either<Failure, Product>> saveProduct(Product product) async {
    final saved = product.id.isEmpty
        ? product.copyWith(id: 'p${_seq++}', storeId: 'owner1')
        : product;
    _items.removeWhere((p) => p.id == saved.id);
    _items.add(saved);
    return right(saved);
  }

  @override
  Future<Either<Failure, void>> setProductActive({
    required String productId,
    required bool isActive,
  }) async {
    final idx = _items.indexWhere((p) => p.id == productId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(isActive: isActive);
    }
    return right(null);
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String productId) async {
    _items.removeWhere((p) => p.id == productId);
    return right(null);
  }
}

void main() {
  group('Product entity', () {
    test('calculates percent and flat discounts accurately', () {
      const pct = Product(
        name: 'Biscuit',
        sellingPrice: 50,
        purchasePrice: 35,
        discountType: DiscountType.percent,
        discountValue: 10,
      );
      expect(pct.discountAmount, 5);
      expect(pct.effectivePrice, 45);
      expect(pct.marginPerUnit, 10);
      expect(pct.hasDiscount, isTrue);

      const flat = Product(
        name: 'Soap',
        sellingPrice: 40,
        discountType: DiscountType.flat,
        discountValue: 6,
      );
      expect(flat.effectivePrice, 34);
      expect(flat.calculatePriceForQuantity(3), 102);
    });

    test('supports loose fractional quantity pricing and formatting', () {
      const rice = Product(
        name: 'Basmati Rice',
        productType: ProductType.loose,
        unit: ProductUnit.kg,
        sellingPrice: 120,
        purchasePrice: 95,
        stockQuantity: 2.5,
        lowStockThreshold: 5,
      );
      expect(rice.formattedStock, '2.5 kg');
      expect(rice.calculatePriceForQuantity(0.25), 30);
      expect(rice.isLowStock, isTrue);
      expect(rice.isOutOfStock, isFalse);
      expect(rice.inventoryValue, 237.5);
    });

    test('matches name, category, and any saved barcode', () {
      const item = Product(
        name: 'Tata Salt',
        category: 'Groceries',
        barcodes: ['8904043901015', '12345678'],
      );
      expect(item.matchesQuery('salt'), isTrue);
      expect(item.matchesQuery('grocer'), isTrue);
      expect(item.matchesQuery('12345678'), isTrue);
      expect(item.matchesQuery('sugar'), isFalse);
    });
  });

  group('ProductModel serialization', () {
    test('round-trips packaged and loose products cleanly', () {
      final model = ProductModel(
        id: 'prod-1',
        storeId: 'owner-1',
        name: 'Mustard Oil',
        category: 'Oils',
        barcodes: const ['8901234567890'],
        productType: ProductType.loose,
        unit: ProductUnit.l,
        purchasePrice: 140,
        sellingPrice: 165,
        mrp: 180,
        discountType: DiscountType.flat,
        discountValue: 5,
        stockQuantity: 4.5,
        lowStockThreshold: 2,
        isActive: true,
        createdAt: DateTime(2026, 12, 25),
        updatedAt: DateTime(2026, 12, 25),
      );
      final parsed = ProductModel.fromJson(model.toJson());
      expect(parsed.id, 'prod-1');
      expect(parsed.productType, ProductType.loose);
      expect(parsed.unit, ProductUnit.l);
      expect(parsed.stockQuantity, 4.5);
      expect(parsed.barcodes, ['8901234567890']);
    });
  });

  group('ProductBloc', () {
    late _FakeProductRepository repo;
    late ProductBloc bloc;

    setUp(() {
      repo = _FakeProductRepository([
        const Product(
          id: 'a',
          name: 'Maggi Pack',
          category: 'Snacks',
          barcodes: ['8901058851298'],
          productType: ProductType.packaged,
          unit: ProductUnit.pack,
          sellingPrice: 14,
          stockQuantity: 2,
          lowStockThreshold: 5,
        ),
        const Product(
          id: 'b',
          name: 'Sugar',
          category: 'Groceries',
          productType: ProductType.loose,
          unit: ProductUnit.kg,
          sellingPrice: 44,
          stockQuantity: 10,
          lowStockThreshold: 3,
        ),
      ]);
      bloc = ProductBloc(
        getProductsUseCase: GetProductsUseCase(repo),
        saveProductUseCase: SaveProductUseCase(repo),
        toggleProductActiveUseCase: ToggleProductActiveUseCase(repo),
        deleteProductUseCase: DeleteProductUseCase(repo),
      );
    });

    tearDown(() => bloc.close());

    test('loads, searches, filters, creates, toggles, and deletes', () async {
      bloc.add(const LoadProducts());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.products.length, 2);
      expect(bloc.state.lowStockAlertCount, 1);

      bloc.add(const ProductFilterChanged(ProductFilter.loose));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.filteredProducts.map((p) => p.name), ['Sugar']);

      bloc.add(const ProductFilterChanged(ProductFilter.all));
      bloc.add(const ProductSearchChanged('8901058851298'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.filteredProducts.map((p) => p.name), ['Maggi Pack']);

      bloc.add(const ClearProductFilters());
      bloc.add(
        const SaveProductRequested(
          Product(
            name: 'Amul Milk',
            category: 'Dairy',
            productType: ProductType.packaged,
            unit: ProductUnit.pcs,
            sellingPrice: 28,
            stockQuantity: 20,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.products.length, 3);
      expect(bloc.state.status, ProductStatus.saved);

      bloc.add(
        const ToggleProductActiveRequested(productId: 'b', isActive: false),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        bloc.state.products.firstWhere((p) => p.id == 'b').isActive,
        isFalse,
      );

      bloc.add(const DeleteProductRequested('a'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.products.any((p) => p.id == 'a'), isFalse);
      expect(bloc.state.status, ProductStatus.deleted);
    });

    test('blocks saving a duplicate barcode used by another product', () async {
      bloc.add(const LoadProducts());
      await Future<void>.delayed(Duration.zero);

      bloc.add(
        const SaveProductRequested(
          Product(
            name: 'Duplicate Maggi',
            barcodes: ['8901058851298'],
            sellingPrice: 15,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ProductStatus.failure);
      expect(bloc.state.errorMessage, contains('8901058851298'));
      expect(bloc.state.products.length, 2);

      // Updating the owning product with its own barcode is still allowed.
      final maggi = bloc.state.products.firstWhere((p) => p.id == 'a');
      bloc.add(SaveProductRequested(maggi.copyWith(sellingPrice: 16)));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ProductStatus.saved);
      expect(
        bloc.state.products.firstWhere((p) => p.id == 'a').sellingPrice,
        16,
      );
    });
  });
}
