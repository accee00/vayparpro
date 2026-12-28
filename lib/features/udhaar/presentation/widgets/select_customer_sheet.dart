import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/core/widgets/app_search_field.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/add_customer_sheet.dart';

/// Opens a searchable bottom sheet listing all Udhaar customers so shops with
/// dozens of customers (or duplicate names) can pick the exact person quickly.
Future<Customer?> showSelectCustomerSheet(
  BuildContext context, {
  String selectedCustomerId = '',
}) {
  return showModalBottomSheet<Customer>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: context.read<UdhaarBloc>(),
      child: _SelectCustomerSheetBody(selectedCustomerId: selectedCustomerId),
    ),
  );
}

class _SelectCustomerSheetBody extends StatefulWidget {
  const _SelectCustomerSheetBody({required this.selectedCustomerId});

  final String selectedCustomerId;

  @override
  State<_SelectCustomerSheetBody> createState() =>
      _SelectCustomerSheetBodyState();
}

class _SelectCustomerSheetBodyState extends State<_SelectCustomerSheetBody> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addNew() async {
    final created = await showAddCustomerSheet(context);
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocBuilder<UdhaarBloc, UdhaarState>(
      builder: (context, state) {
        final filtered = state.customers
            .where((cust) => cust.matchesQuery(_query))
            .toList(growable: false);

        return SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select customer',
                              style: context.textTheme.titleMedium?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              '${state.customers.length} saved',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: c.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _addNew,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('New'),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.primary,
                          foregroundColor: c.onPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: AppSearchField(
                    controller: _searchController,
                    hintText: 'Search name or phone number…',
                    onChanged: (q) => setState(() => _query = q),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
                ),
                Divider(height: 1, color: c.border),
                Expanded(
                  child: filtered.isEmpty
                      ? AppEmptyState(
                          svgAsset: state.customers.isEmpty
                              ? AppIcons.udhaar
                              : AppIcons.searchOff,
                          title: state.customers.isEmpty
                              ? 'No customers yet'
                              : 'No matching customer',
                          subtitle: state.customers.isEmpty
                              ? 'Add your first udhaar customer to track credit.'
                              : 'Try another name or phone number.',
                          actionLabel: 'Add customer',
                          actionIcon: Icons.add_rounded,
                          onAction: _addNew,
                        )
                      : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final cust = filtered[index];
                            final isSelected =
                                cust.id == widget.selectedCustomerId;
                            return _SelectableCustomerRow(
                              customer: cust,
                              isSelected: isSelected,
                              onTap: () => Navigator.of(context).pop(cust),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SelectableCustomerRow extends StatelessWidget {
  const _SelectableCustomerRow({
    required this.customer,
    required this.isSelected,
    required this.onTap,
  });

  final Customer customer;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasDue = customer.hasDue;
    final initial = customer.name.trim().isEmpty
        ? '?'
        : customer.name.trim().characters.first.toUpperCase();

    return Material(
      color: isSelected ? c.udhaar.withValues(alpha: 0.08) : c.bg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: isSelected ? c.udhaar : c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: hasDue
                      ? c.udhaar.withValues(alpha: 0.14)
                      : c.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: hasDue ? c.udhaar : c.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      customer.phone.isNotEmpty
                          ? '+91 ${customer.phone}'
                          : 'No phone number',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textTertiary,
                        fontSize: 11.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Product.formatRupees(customer.totalDue),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: hasDue ? c.udhaar : c.cash,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    hasDue ? 'Due' : 'Settled',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: hasDue ? c.udhaar : c.cash,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              if (isSelected) ...[
                const SizedBox(width: 6),
                Icon(Icons.check_circle_rounded, size: 17, color: c.udhaar),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
