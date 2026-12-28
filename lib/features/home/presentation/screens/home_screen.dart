import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/core/widgets/app_summary_strip.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

/// Clean, minimal Home dashboard with an uncluttered header, shared KPI
/// strips, prominent New bill & Add stock actions, and recent bills.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    final storeBloc = context.read<StoreBloc>();
    if (storeBloc.state.profile == null) {
      storeBloc.add(const GetCurrentStoreProfile());
    }
    context.read<BillingBloc>().add(const LoadBills(force: false));
    context.read<ProductBloc>().add(const LoadProducts(force: false));
    final udhaarBloc = context.read<UdhaarBloc>();
    if (udhaarBloc.state.status == UdhaarStatus.initial) {
      udhaarBloc.add(const LoadCustomers());
    }
  }

  Future<void> _refresh() async {
    final storeBloc = context.read<StoreBloc>();
    final billingBloc = context.read<BillingBloc>();
    final productBloc = context.read<ProductBloc>();
    final udhaarBloc = context.read<UdhaarBloc>();

    storeBloc.add(const GetCurrentStoreProfile());
    billingBloc.add(const LoadBills(force: true));
    productBloc.add(const LoadProducts(force: true));
    udhaarBloc.add(const LoadCustomers());

    await Future.wait([
      billingBloc.stream.firstWhere(
        (s) =>
            s.status == BillingStatus.loaded ||
            s.status == BillingStatus.failure,
      ),
      productBloc.stream.firstWhere(
        (s) =>
            s.status == ProductStatus.loaded ||
            s.status == ProductStatus.failure,
      ),
      udhaarBloc.stream.firstWhere(
        (s) =>
            s.status == UdhaarStatus.loaded || s.status == UdhaarStatus.failure,
      ),
    ]).timeout(const Duration(seconds: 10), onTimeout: () => const []);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final storeName = context.select<StoreBloc, String>(
      (bloc) => bloc.state.profile?.storeName.trim() ?? '',
    );
    final billingState = context.watch<BillingBloc>().state;
    final bills = billingState.bills;
    final openCartCount = billingState.cartLineCount;
    final openCartTotal = billingState.grandTotal;
    final products = context.watch<ProductBloc>().state.products;
    final totalDue = context.watch<UdhaarBloc>().state.totalDue;

    final now = DateTime.now();
    double todayTotal = 0;
    double todayCash = 0;
    double todayUpi = 0;
    int todayBillCount = 0;

    for (final b in bills) {
      if (b.isCancelled) continue;
      if (b.createdAt.year == now.year &&
          b.createdAt.month == now.month &&
          b.createdAt.day == now.day) {
        todayTotal += b.total;
        todayCash += b.cashAmount;
        todayUpi += b.upiAmount;
        todayBillCount++;
      }
    }

    final lowStockCount = products.where((p) => p.isLowStock).length;
    final recentBills = bills.take(5).toList();

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: c.primary,
          onRefresh: _refresh,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              storeName.isEmpty ? 'VayparPro' : storeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleLarge?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                                letterSpacing: -0.6,
                              ),
                            ),
                            Text(
                              _formatDate(now),
                              style: context.textTheme.bodySmall?.copyWith(
                                color: c.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox.square(
                        dimension: 40,
                        child: Tooltip(
                          message: 'Store settings',
                          child: OutlinedButton(
                            onPressed: () =>
                                context.push(AppRoutes.storeSettings),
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
                              Icons.settings_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppSummaryStrip(
                    stats: [
                      AppSummaryStat(
                        label: 'TODAY',
                        value: Product.formatRupees(todayTotal),
                        valueColor: todayTotal > 0 ? c.cash : null,
                      ),
                      AppSummaryStat(label: 'BILLS', value: '$todayBillCount'),
                      AppSummaryStat(
                        label: 'TOTAL DUE',
                        value: Product.formatRupees(totalDue),
                        valueColor: totalDue > 0 ? c.udhaar : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppSummaryStrip(
                    stats: [
                      AppSummaryStat(
                        label: 'CASH',
                        value: Product.formatRupees(todayCash),
                      ),
                      AppSummaryStat(
                        label: 'UPI',
                        value: Product.formatRupees(todayUpi),
                        valueColor: todayUpi > 0 ? c.upi : null,
                      ),
                      AppSummaryStat(
                        label: 'LOW STOCK',
                        value: '$lowStockCount',
                        valueColor: lowStockCount > 0 ? c.udhaar : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.push(AppRoutes.billing),
                          icon: Icon(
                            openCartCount > 0
                                ? Icons.shopping_cart_outlined
                                : Icons.add_rounded,
                            size: 18,
                          ),
                          label: Text(
                            openCartCount > 0
                                ? 'Resume ($openCartCount) · ${Product.formatRupees(openCartTotal)}'
                                : 'New bill',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: openCartCount > 0
                                ? c.cash
                                : c.primary,
                            foregroundColor: openCartCount > 0
                                ? AppColors.onAccent(c.cash)
                                : c.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push(AppRoutes.productForm),
                          icon: const Icon(
                            Icons.inventory_2_outlined,
                            size: 17,
                          ),
                          label: const Text('Add stock'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: c.textPrimary,
                            backgroundColor: c.surface,
                            side: BorderSide(color: c.borderStrong),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        'RECENT BILLS',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textTertiary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.85,
                          fontSize: 10.5,
                        ),
                      ),
                      const Spacer(),
                      if (recentBills.isNotEmpty)
                        TextButton(
                          onPressed: () => context.go(AppRoutes.bills),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'See all',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (recentBills.isEmpty)
                    AppEmptyState(
                      svgAsset: AppIcons.bills,
                      title: 'No bills yet',
                      subtitle: 'Create your first bill with Cash, UPI QR, Split, or Udhaar.',
                      actionLabel: 'Create first bill',
                      actionIcon: Icons.add_rounded,
                      onAction: () => context.push(AppRoutes.billing),
                    )
                  else
                    for (int i = 0; i < recentBills.length; i++) ...[
                      _RecentBillRow(
                        bill: recentBills[i],
                        onTap: () => context.push(
                          AppRoutes.receipt,
                          extra: recentBills[i],
                        ),
                      ),
                      if (i < recentBills.length - 1) const SizedBox(height: 8),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _formatDate(DateTime dt) =>
      '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]}';
}

class _RecentBillRow extends StatelessWidget {
  const _RecentBillRow({required this.bill, required this.onTap});

  final Bill bill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.billNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        decoration: bill.isCancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        bill.customerName.trim().isEmpty
                            ? 'Walk-in'
                            : bill.customerName.trim(),
                        bill.paymentMode.label,
                        if (bill.isCancelled) 'Cancelled',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: bill.isCancelled ? c.error : c.textTertiary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Product.formatRupees(bill.total),
                style: context.textTheme.titleSmall?.copyWith(
                  color: bill.isCancelled ? c.textTertiary : c.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 17,
                color: c.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
