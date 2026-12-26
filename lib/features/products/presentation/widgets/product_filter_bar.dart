import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_filter_chip.dart';
import 'package:vayparpro/core/widgets/app_search_field.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';

/// Search bar + filter pills + dynamic store category chips for the Stock tab.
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
            ],
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (int i = 0; i < categories.length; i++) ...[
                  _CategoryPill(
                    label: categories[i],
                    selected: selectedCategory == categories[i],
                    onTap: () => onCategoryChanged(categories[i]),
                  ),
                  if (i < categories.length - 1) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Material(
      color: selected ? c.textPrimary.withValues(alpha: 0.1) : c.stage,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? c.textPrimary : c.border,
              width: 1,
            ),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected ? c.textPrimary : c.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}
