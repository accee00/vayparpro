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

/// Main Udhaar tab matching the layout, tablet width, pull-to-refresh, and
/// scroll behavior of [StockScreen] and [BillsScreen].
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

  void _clearFilters() {
    _searchController.clear();
    final bloc = context.read<UdhaarBloc>();
    bloc.add(const UdhaarSearchChanged(''));
    bloc.add(const UdhaarFilterChanged(UdhaarFilter.all));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<UdhaarBloc, UdhaarState>(
          builder: (context, state) {
            final filtered = state.filteredCustomers;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: RefreshIndicator(
                  color: c.primary,
                  onRefresh: () {
                    final bloc = context.read<UdhaarBloc>();
                    bloc.add(const LoadCustomers());
                    return bloc.stream
                        .firstWhere(
                          (s) =>
                              s.status == UdhaarStatus.loaded ||
                              s.status == UdhaarStatus.failure,
                        )
                        .timeout(
                          const Duration(seconds: 10),
                          onTimeout: () => bloc.state,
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
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Udhaar',
                                      style: context.textTheme.headlineSmall
                                          ?.copyWith(
                                            color: c.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 23,
                                            letterSpacing: -0.6,
                                          ),
                                    ),
                                    Text(
                                      'Pending: ${Product.formatRupees(state.totalDue)}',
                                      style: context.textTheme.bodySmall
                                          ?.copyWith(
                                            color: c.textSecondary,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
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
                                    vertical: 10,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  textStyle: context.textTheme.labelMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: AppSummaryStrip(
                            stats: [
                              AppSummaryStat(
                                label: 'TOTAL DUE',
                                value: Product.formatRupees(state.totalDue),
                                valueColor: state.totalDue > 0
                                    ? c.udhaar
                                    : null,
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
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppSearchField(
                                controller: _searchController,
                                hintText: 'Search customer name or phone…',
                                onChanged: (q) => context
                                    .read<UdhaarBloc>()
                                    .add(UdhaarSearchChanged(q)),
                                onClear: () {
                                  _searchController.clear();
                                  context.read<UdhaarBloc>().add(
                                    const UdhaarSearchChanged(''),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  children: [
                                    for (final f in UdhaarFilter.values) ...[
                                      AppFilterChip(
                                        label: f.label,
                                        selected: state.filter == f,
                                        accentColor: switch (f) {
                                          UdhaarFilter.all => c.primary,
                                          UdhaarFilter.hasDue => c.udhaar,
                                          UdhaarFilter.settled => c.cash,
                                        },
                                        onTap: () => context
                                            .read<UdhaarBloc>()
                                            .add(UdhaarFilterChanged(f)),
                                      ),
                                      if (f != UdhaarFilter.values.last)
                                        const SizedBox(width: 6),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.status == UdhaarStatus.loading &&
                          state.customers.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: CircularProgressIndicator.adaptive(),
                          ),
                        )
                      else if (state.status == UdhaarStatus.failure &&
                          state.customers.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            svgAsset: AppIcons.udhaar,
                            title: 'Could not load udhaar',
                            subtitle: state.errorMessage ?? 'Please try again.',
                            actionLabel: 'Retry',
                            actionIcon: Icons.refresh_rounded,
                            onAction: () => context.read<UdhaarBloc>().add(
                              const LoadCustomers(),
                            ),
                          ),
                        )
                      else if (state.customers.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            svgAsset: AppIcons.udhaar,
                            title: 'No udhaar customers yet',
                            subtitle: 'Add a customer here or choose Udhaar at checkout to track balances by name.',
                            actionLabel: 'Add first customer',
                            actionIcon: Icons.add_rounded,
                            onAction: _addCustomer,
                          ),
                        )
                      else if (filtered.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            svgAsset: AppIcons.searchOff,
                            title: 'No matching customers',
                            subtitle: 'Try another name, phone number, or clear your filters.',
                            actionLabel: 'Clear filters',
                            onAction: _clearFilters,
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          sliver: SliverList.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) => _CustomerTile(
                              customer: filtered[index],
                              onTap: () => context.push(
                                AppRoutes.customerLedger,
                                extra: filtered[index],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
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
