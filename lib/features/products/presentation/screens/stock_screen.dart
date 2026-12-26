import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/core/widgets/app_summary_strip.dart';
import 'package:vayparpro/core/widgets/app_svg_icon.dart';
import 'package:vayparpro/features/inventory/presentation/widgets/adjust_stock_sheet.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/products/presentation/widgets/product_filter_bar.dart';
import 'package:vayparpro/features/products/presentation/widgets/product_list_tile.dart';

/// Main Stock tab listing all packaged & loose products with search, filters,
/// low-stock visibility, and quick active/inactive toggles.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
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

  void _openAddProduct() {
    context.push(AppRoutes.productForm);
  }

  void _openEditProduct(Product product) {
    context.push(AppRoutes.productForm, extra: product);
  }

  void _clearAllFilters() {
    _searchController.clear();
    setState(() {});
    context.read<ProductBloc>().add(const ClearProductFilters());
  }

  static String _compactRupees(double value) {
    if (value >= 100000) return '₹${(value / 100000).toStringAsFixed(1)}L';
    if (value >= 10000) return '₹${(value / 1000).toStringAsFixed(1)}k';
    return Product.formatRupees(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<ProductBloc, ProductState>(
          listenWhen: (prev, curr) =>
              curr.errorMessage != prev.errorMessage ||
              curr.successMessage != prev.successMessage,
          listener: (context, state) {
            if (state.errorMessage != null) {
              showAppSnackBar(
                context,
                state.errorMessage!,
                type: SnackBarType.failure,
              );
            } else if (state.successMessage != null &&
                state.status != ProductStatus.saved &&
                state.status != ProductStatus.deleted) {
              showAppSnackBar(context, state.successMessage!);
            }
          },
          builder: (context, state) {
            final filtered = state.filteredProducts;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= _tabletBreakpoint;
                final maxWidth = isWide ? 1040.0 : 600.0;

                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: RefreshIndicator(
                      color: c.primary,
                      onRefresh: () {
                        final bloc = context.read<ProductBloc>();
                        bloc.add(const LoadProducts(force: true));
                        return bloc.stream.firstWhere(
                          (s) =>
                              s.status == ProductStatus.loaded ||
                              s.status == ProductStatus.failure,
                        );
                      },
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                            sliver: SliverToBoxAdapter(
                              child: _StockHeader(
                                totalCount: state.products.length,
                                onAddTap: _openAddProduct,
                                onHistoryTap: () =>
                                    context.push(AppRoutes.stockHistory),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            sliver: SliverToBoxAdapter(
                              child: AppSummaryStrip(
                                stats: [
                                  AppSummaryStat(
                                    label: 'ACTIVE SKUS',
                                    value: '${state.activeCount}',
                                  ),
                                  AppSummaryStat(
                                    label: 'LOW / OUT',
                                    value: '${state.lowStockAlertCount}',
                                    valueColor: state.lowStockAlertCount > 0
                                        ? c.ochre
                                        : c.textPrimary,
                                  ),
                                  AppSummaryStat(
                                    label: 'EST. VALUE',
                                    value: _compactRupees(
                                      state.estimatedInventoryValue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            sliver: SliverToBoxAdapter(
                              child: ProductFilterBar(
                                searchController: _searchController,
                                activeFilter: state.activeFilter,
                                categories: state.categories,
                                selectedCategory: state.selectedCategory,
                                lowStockCount: state.lowStockAlertCount,
                                onSearchChanged: (q) {
                                  setState(() {});
                                  context.read<ProductBloc>().add(
                                    ProductSearchChanged(q),
                                  );
                                },
                                onFilterChanged: (f) => context
                                    .read<ProductBloc>()
                                    .add(ProductFilterChanged(f)),
                                onCategoryChanged: (cat) => context
                                    .read<ProductBloc>()
                                    .add(ProductCategoryChanged(cat)),
                              ),
                            ),
                          ),
                          if (state.isLoading && state.products.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (state.status == ProductStatus.failure &&
                              state.products.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: AppEmptyState(
                                icon: Icons.cloud_off_outlined,
                                title: 'Could not load stock',
                                subtitle:
                                    state.errorMessage ??
                                    'Check your connection and try again.',
                                actionLabel: 'Retry',
                                onAction: () => context.read<ProductBloc>().add(
                                  const LoadProducts(force: true),
                                ),
                              ),
                            )
                          else if (state.products.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: AppEmptyState(
                                svgAsset: AppIcons.stock,
                                iconColor: c.ochre,
                                title: 'No products yet',
                                subtitle:
                                    'Add packaged goods (pcs/pack) or loose items (g/kg/ml/l) to start billing and tracking stock.',
                                actionLabel: 'Add first product',
                                actionIcon: Icons.add_rounded,
                                onAction: _openAddProduct,
                              ),
                            )
                          else if (filtered.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: AppEmptyState(
                                svgAsset: AppIcons.searchOff,
                                title: 'No matching products',
                                subtitle:
                                    'Try a different name, barcode, or clear your filters.',
                                actionLabel: 'Clear filters',
                                onAction: _clearAllFilters,
                              ),
                            )
                          else if (isWide)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisSpacing: 10,
                                      crossAxisSpacing: 10,
                                      mainAxisExtent: 98,
                                    ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) =>
                                      _buildTile(filtered[index]),
                                  childCount: filtered.length,
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              sliver: SliverList.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) =>
                                    _buildTile(filtered[index]),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildTile(Product product) {
    return ProductListTile(
      product: product,
      onTap: () => _openEditProduct(product),
      onAdjustStock: () => showAdjustStockSheet(context, product: product),
      onToggleActive: (active) => context.read<ProductBloc>().add(
        ToggleProductActiveRequested(productId: product.id, isActive: active),
      ),
    );
  }
}

class _StockHeader extends StatelessWidget {
  const _StockHeader({
    required this.totalCount,
    required this.onAddTap,
    required this.onHistoryTap,
  });

  final int totalCount;
  final VoidCallback onAddTap;
  final VoidCallback onHistoryTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stock',
                style: context.textTheme.headlineSmall?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 23,
                  letterSpacing: -0.6,
                ),
              ),
              Text(
                totalCount == 0
                    ? 'Build your product catalogue'
                    : '$totalCount ${totalCount == 1 ? 'item' : 'items'} in catalogue',
                style: context.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        SizedBox.square(
          dimension: 36,
          child: Tooltip(
            message: 'Stock history',
            child: OutlinedButton(
              onPressed: onHistoryTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: c.textPrimary,
                backgroundColor: c.surface,
                side: BorderSide(color: c.borderStrong, width: 1),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              child: AppSvgIcon(
                AppIcons.history,
                size: 18,
                color: c.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: onAddTap,
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Add'),
          style: FilledButton.styleFrom(
            backgroundColor: c.primary,
            foregroundColor: c.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: context.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
      ],
    );
  }
}
