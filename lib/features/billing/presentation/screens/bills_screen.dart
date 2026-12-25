import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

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
                                  textStyle: const TextStyle(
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
                          child: Container(
                            decoration: BoxDecoration(
                              color: c.surface,
                              border: Border.all(color: c.borderStrong),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  _SummaryCell(
                                    label: 'TODAY',
                                    value: Product.formatRupees(
                                      state.todaySalesTotal,
                                    ),
                                    valueColor: c.cash,
                                  ),
                                  VerticalDivider(width: 1, color: c.border),
                                  _SummaryCell(
                                    label: 'COMPLETED',
                                    value: '${state.completedBillsCount}',
                                    valueColor: c.textPrimary,
                                  ),
                                  VerticalDivider(width: 1, color: c.border),
                                  _SummaryCell(
                                    label: 'SHOWING',
                                    value: '${filtered.length}',
                                    valueColor: c.textPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            children: [
                              TextField(
                                controller: _searchController,
                                onChanged: (q) {
                                  setState(() {});
                                  context.read<BillingBloc>().add(
                                    BillSearchChanged(q),
                                  );
                                },
                                decoration: InputDecoration(
                                  hintText: 'Search bill #, customer, or item…',
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    size: 19,
                                    color: c.textTertiary,
                                  ),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {});
                                            context.read<BillingBloc>().add(
                                              const BillSearchChanged(''),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final f
                                        in BillHistoryFilter.values) ...[
                                      _BillFilterChip(
                                        label: f.label,
                                        selected: state.activeFilter == f,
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
                      else if (state.bills.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 36,
                                    color: c.textTertiary,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No bills yet',
                                    style: context.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Create your first bill with Cash, UPI QR, Split, or Udhaar.',
                                    textAlign: TextAlign.center,
                                    style: context.textTheme.bodySmall
                                        ?.copyWith(color: c.textSecondary),
                                  ),
                                  const SizedBox(height: 14),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        context.push(AppRoutes.billing),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('Create first bill'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else if (filtered.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Text(
                              'No bills match your filter.',
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: c.textSecondary,
                              ),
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

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: context.textTheme.labelSmall?.copyWith(
                color: c.textTertiary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.65,
                fontSize: 9.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.titleMedium?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w800,
                fontSize: 15.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BillFilterChip extends StatelessWidget {
  const _BillFilterChip({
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
      color: selected ? c.primary : c.surface,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? c.primary : c.borderStrong),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: selected ? c.onPrimary : c.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 11.5,
            ),
          ),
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
