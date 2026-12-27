import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/core/widgets/app_filter_chip.dart';
import 'package:vayparpro/core/widgets/app_search_field.dart';
import 'package:vayparpro/core/widgets/app_summary_strip.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/add_customer_sheet.dart';

/// Main Udhaar tab displaying customers grouped by name with their cumulative
/// pending balance. Tapping a customer opens their full ledger of bills,
/// manual udhaar entries, and repayments.
class UdhaarScreen extends StatefulWidget {
  const UdhaarScreen({super.key});

  @override
  State<UdhaarScreen> createState() => _UdhaarScreenState();
}

class _UdhaarScreenState extends State<UdhaarScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final bloc = context.read<UdhaarBloc>();
    if (bloc.state.status == UdhaarStatus.initial) {
      bloc.add(const LoadCustomers());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addCustomer() async {
    final saved = await showAddCustomerSheet(context);
    if (saved != null && mounted) {
      context.push(AppRoutes.customerLedger, extra: saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: BlocBuilder<UdhaarBloc, UdhaarState>(
          builder: (context, state) {
            final filtered = state.filteredCustomers;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Udhaar',
                              style: context.textTheme.titleLarge?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                letterSpacing: -0.6,
                              ),
                            ),
                            Text(
                              'Pending: ${Product.formatRupees(state.totalDue)}',
                              style: context.textTheme.bodySmall?.copyWith(
                                color: c.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _addCustomer,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Add'),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.primary,
                          foregroundColor: c.onPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppSummaryStrip(
                    stats: [
                      AppSummaryStat(
                        label: 'TOTAL DUE',
                        value: Product.formatRupees(state.totalDue),
                        valueColor: state.totalDue > 0 ? c.udhaar : null,
                      ),
                      AppSummaryStat(
                        label: 'PENDING',
                        value: '${state.pendingCustomerCount}',
                      ),
                      AppSummaryStat(
                        label: 'CUSTOMERS',
                        value: '${state.customers.length}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AppSearchField(
                    controller: _searchController,
                    hintText: 'Search customer name or phone...',
                    onChanged: (q) =>
                        context.read<UdhaarBloc>().add(UdhaarSearchChanged(q)),
                    onClear: () {
                      _searchController.clear();
                      context.read<UdhaarBloc>().add(
                        const UdhaarSearchChanged(''),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (
                          int i = 0;
                          i < UdhaarFilter.values.length;
                          i++
                        ) ...[
                          AppFilterChip(
                            label: UdhaarFilter.values[i].label,
                            selected: state.filter == UdhaarFilter.values[i],
                            onTap: () => context.read<UdhaarBloc>().add(
                              UdhaarFilterChanged(UdhaarFilter.values[i]),
                            ),
                          ),
                          if (i < UdhaarFilter.values.length - 1)
                            const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(child: _buildBody(context, state, filtered)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    UdhaarState state,
    List<Customer> filtered,
  ) {
    if (state.status == UdhaarStatus.loading && state.customers.isEmpty) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }

    if (state.status == UdhaarStatus.failure && state.customers.isEmpty) {
      return AppEmptyState(
        svgAsset: AppIcons.udhaar,
        title: 'Could not load udhaar',
        subtitle: state.errorMessage ?? 'Please try again.',
        actionLabel: 'Retry',
        actionIcon: Icons.refresh_rounded,
        onAction: () => context.read<UdhaarBloc>().add(const LoadCustomers()),
      );
    }

    if (state.customers.isEmpty) {
      return AppEmptyState(
        svgAsset: AppIcons.udhaar,
        title: 'No udhaar customers yet',
        subtitle: 'Add a customer here or choose Udhaar at checkout to track balances by name.',
        actionLabel: 'Add first customer',
        actionIcon: Icons.add_rounded,
        onAction: _addCustomer,
      );
    }

    if (filtered.isEmpty) {
      return const AppEmptyState(
        svgAsset: AppIcons.searchOff,
        title: 'No matching customers',
        subtitle: 'Try another name, phone number, or filter.',
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        context.read<UdhaarBloc>().add(const LoadCustomers());
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) => _CustomerTile(
          customer: filtered[index],
          onTap: () =>
              context.push(AppRoutes.customerLedger, extra: filtered[index]),
        ),
      ),
    );
  }
}

class _CustomerTile extends StatelessWidget {
  const _CustomerTile({required this.customer, required this.onTap});

  final Customer customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasDue = customer.hasDue;
    final initials = customer.name.trim().isEmpty
        ? '?'
        : customer.name.trim().characters.first.toUpperCase();

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: hasDue
                      ? c.udhaar.withValues(alpha: 0.14)
                      : c.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: hasDue ? c.udhaar : c.textSecondary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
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
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customer.phone.isNotEmpty
                          ? '+91 ${customer.phone}'
                          : (customer.note.isNotEmpty
                                ? customer.note
                                : 'No phone added'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textTertiary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Product.formatRupees(customer.totalDue),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: hasDue ? c.udhaar : c.cash,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    hasDue ? 'Due' : 'Settled',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: hasDue ? c.udhaar : c.cash,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
