import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/widgets/app_filter_chip.dart';
import 'package:vayparpro/core/widgets/app_search_field.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

/// Search bar + single horizontal filter and category chip row for the Stock tab.
class ProductFilterBar extends StatelessWidget {
  const ProductFilterBar({
    super.key,
    required this.searchController,
    required this.activeFilter,
    required this.categories,
    required this.selectedCategory,
    required this.lowStockCount,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onCategoryChanged,
  });

  final TextEditingController searchController;
  final ProductFilter activeFilter;
  final List<String> categories;
  final String? selectedCategory;
  final int lowStockCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<ProductFilter> onFilterChanged;
  final ValueChanged<String?> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSearchField(
          controller: searchController,
          hintText: 'Search name, category, or barcode…',
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (final filter in ProductFilter.values) ...[
                AppFilterChip(
                  label: filter == ProductFilter.lowStock && lowStockCount > 0
                      ? '${filter.label} ($lowStockCount)'
                      : filter.label,
                  selected: activeFilter == filter,
                  accentColor: switch (filter) {
                    ProductFilter.lowStock => c.ochre,
                    ProductFilter.loose => c.upi,
                    ProductFilter.packaged => c.cash,
                    ProductFilter.inactive => c.textSecondary,
                    ProductFilter.all => c.primary,
                  },
                  onTap: () => onFilterChanged(filter),
                ),
                if (filter != ProductFilter.values.last)
                  const SizedBox(width: 6),
              ],
              if (categories.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    width: 1,
                    height: 18,
                    color: c.borderStrong,
                  ),
                ),
                for (int i = 0; i < categories.length; i++) ...[
                  AppFilterChip(
                    label: categories[i],
                    selected: selectedCategory == categories[i],
                    onTap: () => onCategoryChanged(categories[i]),
                  ),
                  if (i < categories.length - 1) const SizedBox(width: 6),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
