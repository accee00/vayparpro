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
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Main Bills tab displaying completed & cancelled bills, daily summary KPIs,
/// search, payment-mode filters, and quick entry to create a new bill.
class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<BillingBloc>().add(const LoadBills());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {});
    context.read<BillingBloc>()
      ..add(const BillSearchChanged(''))
      ..add(const BillFilterChanged(BillHistoryFilter.all));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<BillingBloc, BillingState>(
          builder: (context, state) {
            final filtered = state.filteredBills;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: RefreshIndicator(
                  color: c.primary,
                  onRefresh: () {
                    final bloc = context.read<BillingBloc>();
                    bloc.add(const LoadBills(force: true));
                    return bloc.stream.firstWhere(
                      (s) =>
                          s.status == BillingStatus.loaded ||
                          s.status == BillingStatus.failure,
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
                                      'Bills',
                                      style: context.textTheme.headlineSmall
                                          ?.copyWith(
                                            color: c.textPrimary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 23,
                                            letterSpacing: -0.6,
                                          ),
                                    ),
                                    Text(
                                      'Today: ${Product.formatRupees(state.todaySalesTotal)}',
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
                              SizedBox.square(
                                dimension: 40,
                                child: Tooltip(
                                  message: 'Monthly report',
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        context.push(AppRoutes.monthlyReport),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: c.textPrimary,
                                      backgroundColor: c.surface,
                                      side: BorderSide(color: c.borderStrong),
                                      padding: EdgeInsets.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.bar_chart_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: () =>
                                    context.push(AppRoutes.billing),
                                icon: const Icon(Icons.add_rounded, size: 17),
                                label: Text(
                                  state.cartLineCount > 0
                                      ? 'Cart (${state.cartLineCount})'
                                      : 'New bill',
                                ),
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
                                label: 'TODAY',
                                value: Product.formatRupees(
                                  state.todaySalesTotal,
                                ),
                                valueColor: c.cash,
                              ),
                              AppSummaryStat(
                                label: 'COMPLETED',
                                value: '${state.completedBillsCount}',
                              ),
                              AppSummaryStat(
                                label: 'SHOWING',
                                value: '${filtered.length}',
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
                                hintText: 'Search bill #, customer, or item…',
                                onChanged: (q) {
                                  setState(() {});
                                  context.read<BillingBloc>().add(
                                    BillSearchChanged(q),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Row(
                                  children: [
                                    for (final f
                                        in BillHistoryFilter.values) ...[
                                      AppFilterChip(
                                        label: f.label,
                                        selected: state.activeFilter == f,
                                        accentColor: switch (f) {
                                          BillHistoryFilter.all => c.primary,
                                          BillHistoryFilter.cash => c.cash,
                                          BillHistoryFilter.upi => c.upi,
                                          BillHistoryFilter.split =>
                                            c.textPrimary,
                                          BillHistoryFilter.udhaar => c.udhaar,
                                          BillHistoryFilter.cancelled =>
                                            c.error,
                                        },
                                        onTap: () => context
                                            .read<BillingBloc>()
                                            .add(BillFilterChanged(f)),
                                      ),
                                      if (f != BillHistoryFilter.values.last)
                                        const SizedBox(width: 6),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (state.isLoading && state.bills.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (state.status == BillingStatus.failure &&
                          state.bills.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            icon: Icons.cloud_off_outlined,
                            title: 'Could not load bills',
                            subtitle:
                                state.errorMessage ??
                                'Check your connection and try again.',
                            actionLabel: 'Retry',
                            onAction: () => context.read<BillingBloc>().add(
                              const LoadBills(force: true),
                            ),
                          ),
                        )
                      else if (state.bills.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            svgAsset: AppIcons.bills,
                            iconColor: c.upi,
                            title: 'No bills yet',
                            subtitle:
                                'Create your first bill with Cash, UPI QR, Split, or Udhaar.',
                            actionLabel: 'Create first bill',
                            actionIcon: Icons.add_rounded,
                            onAction: () => context.push(AppRoutes.billing),
                          ),
                        )
                      else if (filtered.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: AppEmptyState(
                            svgAsset: AppIcons.searchOff,
                            title: 'No matching bills',
                            subtitle:
                                'Try a different bill number, customer, or clear your filters.',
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
                            itemBuilder: (context, idx) {
                              final bill = filtered[idx];
                              return _BillTile(
                                bill: bill,
                                onTap: () => context.push(
                                  AppRoutes.receipt,
                                  extra: bill,
                                ),
                              );
                            },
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

class _BillTile extends StatelessWidget {
  const _BillTile({required this.bill, required this.onTap});

  final Bill bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeColor = bill.isCancelled
        ? c.error
        : switch (bill.paymentMode) {
            PaymentMode.cash => c.cash,
            PaymentMode.upi => c.upi,
            PaymentMode.split => c.textPrimary,
            PaymentMode.udhaar => c.udhaar,
          };

    return Opacity(
      opacity: bill.isCancelled ? 0.65 : 1,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(
                color: bill.isCancelled
                    ? c.error.withValues(alpha: 0.38)
                    : c.borderStrong,
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bill.billNumber,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${bill.items.length} ${bill.items.length == 1 ? 'item' : 'items'}'
                        '${bill.customerName.trim().isNotEmpty ? ' · ${bill.customerName.trim()}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textSecondary,
                          fontSize: 11.5,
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
                      Product.formatRupees(bill.total),
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        decoration: bill.isCancelled
                            ? TextDecoration.lineThrough
                            : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        bill.isCancelled ? 'Cancelled' : bill.paymentMode.label,
                        style: TextStyle(
                          color: badgeColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
