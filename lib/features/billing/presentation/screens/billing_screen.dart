import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/billing/domain/entities/cart_item.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/billing/presentation/widgets/cart_item_row.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/scanner/domain/entities/scan_result.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  static const double _tabletBreakpoint = 840;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<ProductBloc>().add(const LoadProducts());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _stepFor(ProductUnit unit) => switch (unit) {
    ProductUnit.pcs || ProductUnit.pack => 1,
    ProductUnit.kg || ProductUnit.l => 0.5,
    ProductUnit.g || ProductUnit.ml => 250,
  };

  Future<void> _scanAndAdd() async {
    await context.push(AppRoutes.scan, extra: ScanMode.addToCart);
  }

  Future<void> _addProductFromSearch(Product product) async {
    if (product.productType == ProductType.loose) {
      final existing = context.read<BillingBloc>().state.cartItems.where(
        (i) => i.product.id == product.id,
      );
      final initialQty = existing.isNotEmpty
          ? existing.first.quantity
          : (product.unit == ProductUnit.g || product.unit == ProductUnit.ml
                ? 250.0
                : 0.5);
      final qty = await showModalBottomSheet<double>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.colors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        builder: (_) => _EditQuantitySheet(
          item: CartItem(product: product, quantity: initialQty),
        ),
      );
      if (!mounted || qty == null) return;
      final billingBloc = context.read<BillingBloc>();
      if (existing.isEmpty) {
        billingBloc.add(AddProductToCart(product, quantity: qty));
      } else {
        billingBloc.add(
          UpdateCartItemQuantity(productId: product.id, quantity: qty),
        );
      }
      setState(() => _searchController.clear());
      return;
    }

    context.read<BillingBloc>().add(AddProductToCart(product));
    setState(() => _searchController.clear());
  }

  Future<void> _editQuantity(CartItem item) async {
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => _EditQuantitySheet(item: item),
    );
    if (!mounted || result == null) return;
    final unit = item.product.unit;
    if (!unit.allowsFraction && result != result.roundToDouble()) {
      showAppSnackBar(
        context,
        'Use a whole number for ${unit.symbol}',
        type: SnackBarType.failure,
      );
      return;
    }
    context.read<BillingBloc>().add(
      UpdateCartItemQuantity(productId: item.product.id, quantity: result),
    );
  }

  Future<void> _editDiscountDialog({
    required String title,
    required DiscountType initialType,
    required double initialValue,
    required void Function(DiscountType type, double value) onSave,
  }) async {
    final result = await showModalBottomSheet<(DiscountType, double)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => _EditDiscountSheet(
        title: title,
        initialType: initialType,
        initialValue: initialValue,
      ),
    );
    if (result != null && mounted) {
      onSave(result.$1, result.$2);
    }
  }

  Future<void> _editCustomer(BillingState state) async {
    final result = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => _EditCustomerSheet(
        initialName: state.customerName,
        initialPhone: state.customerPhone,
      ),
    );
    if (result != null && mounted) {
      context.read<BillingBloc>().add(
        UpdateCartCustomer(name: result.$1, phone: result.$2),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ProductBloc, ProductState>(
          builder: (context, productState) {
            return BlocBuilder<BillingBloc, BillingState>(
              builder: (context, billState) {
                final query = _searchController.text.trim();
                final matchingProducts = query.isEmpty
                    ? const <Product>[]
                    : productState.products
                          .where((p) => p.isActive && p.matchesQuery(query))
                          .take(15)
                          .toList(growable: false);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= _tabletBreakpoint;

                    return Column(
                      children: [
                        _buildTopBar(context, billState),
                        Expanded(
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _buildCataloguePanel(
                                        context,
                                        matchingProducts,
                                        billState,
                                        query: query,
                                      ),
                                    ),
                                    VerticalDivider(width: 1, color: c.border),
                                    SizedBox(
                                      width: 400,
                                      child: _buildCartPanel(
                                        context,
                                        billState,
                                      ),
                                    ),
                                  ],
                                )
                              : _buildPhoneBody(
                                  context,
                                  matchingProducts,
                                  billState,
                                  query: query,
                                ),
                        ),
                        if (!billState.isCartEmpty)
                          _buildBottomFooter(context, billState),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, BillingState billState) {
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 40,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: const Icon(Icons.arrow_back_rounded, size: 17),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'New bill',
              style: context.textTheme.titleLarge?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: -0.6,
              ),
            ),
          ),
          if (!billState.isCartEmpty)
            TextButton(
              onPressed: () =>
                  context.read<BillingBloc>().add(const ClearCart()),
              child: Text(
                'Clear',
                style: TextStyle(color: c.error, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchAndScan(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name or barcode…',
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 19,
                color: c.textTertiary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () =>
                          setState(() => _searchController.clear()),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: c.cash.withValues(alpha: context.isDarkMode ? 0.16 : 0.11),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            onTap: _scanAndAdd,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: c.cash.withValues(
                    alpha: context.isDarkMode ? 0.50 : 0.42,
                  ),
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSvgIcon(AppIcons.scan, size: 19, color: c.cash),
                  const SizedBox(width: 6),
                  Text(
                    'Scan',
                    style: TextStyle(
                      color: c.cash,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsCard(
    BuildContext context,
    List<Product> products,
    BillingState billState, {
    required String query,
  }) {
    final c = context.colors;
    if (products.isEmpty) {
      return Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: c.borderStrong),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Text(
            'No active products match "$query"',
            textAlign: TextAlign.center,
            style: context.textTheme.bodySmall?.copyWith(color: c.textTertiary),
          ),
        ),
      );
    }

    final qtyByProductId = {
      for (final item in billState.cartItems) item.product.id: item.quantity,
    };

    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < products.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.border),
            Builder(
              builder: (context) {
                final p = products[i];
                final inCartQty = qtyByProductId[p.id] ?? 0;
                final stockColor = p.isOutOfStock
                    ? c.error
                    : p.isLowStock
                    ? c.ochre
                    : c.textSecondary;
                final stockText = p.isOutOfStock
                    ? 'Out · ${p.formattedStock}'
                    : p.isLowStock
                    ? 'Low · ${p.formattedStock}'
                    : p.formattedStock;
                final subtitleParts = <String>[
                  if (p.category.trim().isNotEmpty) p.category.trim(),
                  stockText,
                ];

                return InkWell(
                  onTap: () => _addProductFromSearch(p),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitleParts.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: stockColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          Product.formatRupees(p.effectivePrice),
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          height: 28,
                          constraints: const BoxConstraints(minWidth: 28),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: inCartQty > 0
                                ? c.cash.withValues(alpha: 0.14)
                                : c.stage,
                            border: Border.all(
                              color: inCartQty > 0
                                  ? c.cash.withValues(alpha: 0.45)
                                  : c.borderStrong,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          alignment: Alignment.center,
                          child: inCartQty > 0
                              ? Text(
                                  Product.formatQuantity(inCartQty),
                                  style: TextStyle(
                                    color: c.cash,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                )
                              : Icon(
                                  Icons.add_rounded,
                                  size: 16,
                                  color: c.textPrimary,
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCataloguePanel(
    BuildContext context,
    List<Product> products,
    BillingState billState, {
    required String query,
  }) {
    final c = context.colors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        _buildSearchAndScan(context),
        const SizedBox(height: 12),
        if (query.isNotEmpty)
          _buildSearchResultsCard(context, products, billState, query: query)
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(
              children: [
                Icon(Icons.search_rounded, size: 34, color: c.textTertiary),
                const SizedBox(height: 8),
                Text(
                  'Type a product name or scan a barcode',
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPhoneBody(
    BuildContext context,
    List<Product> products,
    BillingState billState, {
    required String query,
  }) {
    final c = context.colors;
    final bottomInset = billState.isCartEmpty
        ? MediaQuery.paddingOf(context).bottom
        : 0.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, 20 + bottomInset),
      children: [
        _buildSearchAndScan(context),
        if (query.isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildSearchResultsCard(context, products, billState, query: query),
        ],
        const SizedBox(height: 16),
        if (billState.isCartEmpty) ...[
          if (query.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 56),
              child: Column(
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 38,
                    color: c.textTertiary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your bill cart is empty',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Search a product above or scan a barcode to start billing.',
                    textAlign: TextAlign.center,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ] else ...[
          _buildCartMetaRow(context, billState),
          const SizedBox(height: 10),
          for (final item in billState.cartItems) ...[
            _buildCartRow(context, item),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }

  Widget _buildCartPanel(BuildContext context, BillingState billState) {
    if (billState.isCartEmpty) {
      return Center(
        child: Text(
          'Cart is empty',
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.colors.textTertiary,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        _buildCartMetaRow(context, billState),
        const SizedBox(height: 10),
        for (final item in billState.cartItems) ...[
          _buildCartRow(context, item),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildCartMetaRow(BuildContext context, BillingState billState) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => _editCustomer(billState),
            icon: const Icon(Icons.person_outline_rounded, size: 15),
            label: Text(
              billState.customerName.isEmpty
                  ? 'Add customer'
                  : billState.customerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: billState.customerName.isEmpty
                  ? c.textSecondary
                  : c.textPrimary,
              side: BorderSide(color: c.borderStrong),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: () => _editDiscountDialog(
            title: 'Bill discount',
            initialType: billState.billDiscountType,
            initialValue: billState.billDiscountValue,
            onSave: (type, val) => context.read<BillingBloc>().add(
              UpdateBillDiscount(discountType: type, discountValue: val),
            ),
          ),
          icon: Icon(
            Icons.percent_rounded,
            size: 14,
            color: billState.billDiscountAmount > 0 ? c.cash : c.textSecondary,
          ),
          label: Text(
            billState.billDiscountAmount > 0
                ? '-${Product.formatRupees(billState.billDiscountAmount)}'
                : 'Bill disc',
            style: TextStyle(
              color: billState.billDiscountAmount > 0
                  ? c.cash
                  : c.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(
              color: billState.billDiscountAmount > 0
                  ? c.cash.withValues(alpha: 0.45)
                  : c.borderStrong,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartRow(BuildContext context, CartItem item) {
    final step = _stepFor(item.product.unit);
    return CartItemRow(
      item: item,
      onDecrement: () => context.read<BillingBloc>().add(
        UpdateCartItemQuantity(
          productId: item.product.id,
          quantity: item.quantity - step,
        ),
      ),
      onIncrement: () => context.read<BillingBloc>().add(
        UpdateCartItemQuantity(
          productId: item.product.id,
          quantity: item.quantity + step,
        ),
      ),
      onEditQuantity: () => _editQuantity(item),
      onEditDiscount: () => _editDiscountDialog(
        title: 'Item discount · ${item.product.name}',
        initialType: item.extraDiscountType,
        initialValue: item.extraDiscountValue,
        onSave: (type, val) => context.read<BillingBloc>().add(
          UpdateCartItemDiscount(
            productId: item.product.id,
            discountType: type,
            discountValue: val,
          ),
        ),
      ),
      onRemove: () =>
          context.read<BillingBloc>().add(RemoveCartItem(item.product.id)),
    );
  }

  Widget _buildBottomFooter(BuildContext context, BillingState billState) {
    final c = context.colors;
    final totalDisc =
        billState.itemDiscountTotal + billState.billDiscountAmount;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.borderStrong)),
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${billState.cartLineCount} ${billState.cartLineCount == 1 ? 'item' : 'items'}'
                  '${totalDisc > 0.001 ? ' · Saved ${Product.formatRupees(totalDisc)}' : ''}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: totalDisc > 0.001 ? c.cash : c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  Product.formatRupees(billState.grandTotal),
                  style: context.textTheme.titleLarge?.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AuthPrimaryButton(
              label: 'Proceed to pay',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => context.push(AppRoutes.checkout),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditQuantitySheet extends StatefulWidget {
  const _EditQuantitySheet({required this.item});

  final CartItem item;

  @override
  State<_EditQuantitySheet> createState() => _EditQuantitySheetState();
}

class _EditQuantitySheetState extends State<_EditQuantitySheet> {
  late final TextEditingController _controller = TextEditingController(
    text: Product.formatQuantity(widget.item.quantity),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unit = widget.item.product.unit;
    final presets = unit.allowsFraction
        ? (unit == ProductUnit.kg || unit == ProductUnit.l
              ? const [0.25, 0.5, 1.0, 2.0, 5.0]
              : const [100.0, 250.0, 500.0, 1000.0])
        : const [1.0, 2.0, 5.0, 10.0];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Quantity · ${widget.item.product.name}',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: unit.allowsFraction,
            ),
            decoration: InputDecoration(
              labelText: 'Quantity (${unit.symbol})',
              hintText: unit.allowsFraction ? 'e.g. 0.25' : 'e.g. 2',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in presets)
                ActionChip(
                  label: Text(
                    '${Product.formatQuantity(preset)} ${unit.symbol}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: c.stage,
                  side: BorderSide(color: c.borderStrong),
                  onPressed: () => Navigator.of(context).pop(preset),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AuthPrimaryButton(
            label: 'Update quantity',
            onPressed: () {
              final val = double.tryParse(_controller.text.trim()) ?? 0;
              Navigator.of(context).pop(val);
            },
          ),
        ],
      ),
    );
  }
}

class _EditDiscountSheet extends StatefulWidget {
  const _EditDiscountSheet({
    required this.title,
    required this.initialType,
    required this.initialValue,
  });

  final String title;
  final DiscountType initialType;
  final double initialValue;

  @override
  State<_EditDiscountSheet> createState() => _EditDiscountSheetState();
}

class _EditDiscountSheetState extends State<_EditDiscountSheet> {
  late DiscountType _type = widget.initialType;
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue > 0
        ? Product.formatQuantity(widget.initialValue)
        : '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final d in DiscountType.values) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _type = d;
                      if (d == DiscountType.none) _controller.clear();
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: _type == d ? c.primary : c.stage,
                        border: Border.all(
                          color: _type == d ? c.primary : c.borderStrong,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        d == DiscountType.none
                            ? 'None'
                            : d == DiscountType.percent
                            ? 'Percent (%)'
                            : 'Flat (₹)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _type == d ? c.onPrimary : c.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (d != DiscountType.values.last) const SizedBox(width: 6),
              ],
            ],
          ),
          if (_type != DiscountType.none) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _type == DiscountType.percent
                    ? 'Discount %'
                    : 'Discount ₹',
                prefixText: _type == DiscountType.flat ? '₹ ' : null,
              ),
            ),
          ],
          const SizedBox(height: 14),
          AuthPrimaryButton(
            label: 'Apply discount',
            onPressed: () {
              final rawVal = double.tryParse(_controller.text.trim()) ?? 0;
              Navigator.of(context)
                  .pop((_type, _type == DiscountType.none ? 0.0 : rawVal));
            },
          ),
        ],
      ),
    );
  }
}

class _EditCustomerSheet extends StatefulWidget {
  const _EditCustomerSheet({
    required this.initialName,
    required this.initialPhone,
  });

  final String initialName;
  final String initialPhone;

  @override
  State<_EditCustomerSheet> createState() => _EditCustomerSheetState();
}

class _EditCustomerSheetState extends State<_EditCustomerSheet> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController _phoneController = TextEditingController(
    text: widget.initialPhone,
  );

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Attach customer (optional)',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Customer name',
              hintText: 'e.g. Rajesh Verma',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              prefixText: '+91 ',
              hintText: '98765 43210',
            ),
          ),
          const SizedBox(height: 14),
          AuthPrimaryButton(
            label: 'Save customer',
            onPressed: () => Navigator.of(
              context,
            ).pop((_nameController.text.trim(), _phoneController.text.trim())),
          ),
        ],
      ),
    );
  }
}
