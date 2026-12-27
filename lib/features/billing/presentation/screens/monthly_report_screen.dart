import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/di/init_di.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/monthly_report_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Visual analytics Monthly Report screen with a compact inline month
/// switcher, segmented Cash/UPI/Udhaar bar, interactive daily bar chart,
/// and clickable bills list.
class MonthlyReportScreen extends StatelessWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return BlocProvider<MonthlyReportBloc>(
      create: (_) =>
          sl<MonthlyReportBloc>()
            ..add(LoadMonthlyReport(DateTime(now.year, now.month))),
      child: const _MonthlyReportView(),
    );
  }
}

class _MonthlyReportView extends StatefulWidget {
  const _MonthlyReportView();

  @override
  State<_MonthlyReportView> createState() => _MonthlyReportViewState();
}

class _MonthlyReportViewState extends State<_MonthlyReportView> {
  int? _selectedDay;

  bool _isCurrentMonth(DateTime month) {
    final now = DateTime.now();
    return month.year == now.year && month.month == now.month;
  }

  void _changeMonth(BuildContext context, DateTime next) {
    setState(() => _selectedDay = null);
    context.read<MonthlyReportBloc>().add(LoadMonthlyReport(next));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: BlocBuilder<MonthlyReportBloc, MonthlyReportState>(
              builder: (context, state) {
                final completed = state.completedBills;
                final visibleBills = _selectedDay == null
                    ? state.bills
                    : state.bills
                          .where((b) => b.createdAt.day == _selectedDay)
                          .toList();

                return Column(
                  children: [
                    _buildCompactHeader(context, state),
                    Expanded(
                      child: state.status == MonthlyReportStatus.loading
                          ? const Center(
                              child: CircularProgressIndicator.adaptive(),
                            )
                          : state.status == MonthlyReportStatus.failure
                          ? AppEmptyState(
                              svgAsset: AppIcons.bills,
                              title: 'Could not load report',
                              subtitle:
                                  state.errorMessage ?? 'Please try again.',
                              actionLabel: 'Retry',
                              actionIcon: Icons.refresh_rounded,
                              onAction: () =>
                                  _changeMonth(context, state.month),
                            )
                          : completed.isEmpty && state.cancelledBills.isEmpty
                          ? AppEmptyState(
                              svgAsset: AppIcons.bills,
                              title: 'No bills in ${_shortMonth(state.month)}',
                              subtitle: 'Completed bills for this month will appear here.',
                            )
                          : ListView(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                              children: [
                                _SalesOverviewCard(state: state),
                                if (state.dailyBreakdown.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  _DailyBarChartCard(
                                    month: state.month,
                                    daily: state.dailyBreakdown,
                                    selectedDay: _selectedDay,
                                    onSelectDay: (day) => setState(
                                      () => _selectedDay = _selectedDay == day
                                          ? null
                                          : day,
                                    ),
                                  ),
                                ],
                                if (state.topItems.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  _SectionLabel('TOP ITEMS'),
                                  const SizedBox(height: 8),
                                  _TopItemsCard(items: state.topItems),
                                ],
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    _SectionLabel(
                                      _selectedDay == null
                                          ? 'BILLS (${visibleBills.length})'
                                          : 'DAY $_selectedDay (${visibleBills.length})',
                                    ),
                                    const Spacer(),
                                    if (_selectedDay != null)
                                      TextButton(
                                        onPressed: () =>
                                            setState(() => _selectedDay = null),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          'Show all',
                                          style: context.textTheme.labelSmall
                                              ?.copyWith(
                                                color: c.textSecondary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 11.5,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _MonthBillsCard(
                                  bills: visibleBills,
                                  onTapBill: (bill) => context.push(
                                    AppRoutes.receipt,
                                    extra: bill,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactHeader(BuildContext context, MonthlyReportState state) {
    final c = context.colors;
    final canGoNext = !_isCurrentMonth(state.month);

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
              'Reports',
              style: context.textTheme.titleLarge?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: -0.6,
              ),
            ),
          ),
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderStrong),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniStepButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: () => _changeMonth(
                    context,
                    DateTime(state.month.year, state.month.month - 1),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _shortMonth(state.month),
                    style: context.textTheme.labelMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                _MiniStepButton(
                  icon: Icons.chevron_right_rounded,
                  onTap: canGoNext
                      ? () => _changeMonth(
                          context,
                          DateTime(state.month.year, state.month.month + 1),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _monthsShort = [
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

  static String _shortMonth(DateTime dt) =>
      '${_monthsShort[dt.month - 1]} ${dt.year}';
}

class _MiniStepButton extends StatelessWidget {
  const _MiniStepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SizedBox(
        width: 28,
        height: 32,
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? c.textTertiary : c.textPrimary,
        ),
      ),
    );
  }
}

class _SalesOverviewCard extends StatelessWidget {
  const _SalesOverviewCard({required this.state});

  final MonthlyReportState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = state.totalSales;
    final cash = state.cashTotal;
    final upi = state.upiTotal;
    final udhaar = state.udhaarTotal;
    final sum = (cash + upi + udhaar).clamp(0.001, double.infinity);

    final cashFlex = total <= 0 ? 0 : ((cash / sum) * 1000).round();
    final upiFlex = total <= 0 ? 0 : ((upi / sum) * 1000).round();
    final udhaarFlex = total <= 0 ? 0 : ((udhaar / sum) * 1000).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'NET SALES',
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  fontSize: 10.5,
                ),
              ),
              const Spacer(),
              Text(
                '${state.completedBills.length} bills · avg ${Product.formatRupees(state.avgBill)}',
                style: context.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            Product.formatRupees(total),
            style: context.textTheme.headlineMedium?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 30,
              letterSpacing: -0.8,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 8,
              child: total <= 0
                  ? ColoredBox(color: c.stage)
                  : Row(
                      children: [
                        if (cashFlex > 0)
                          Expanded(
                            flex: cashFlex,
                            child: ColoredBox(color: c.cash),
                          ),
                        if (upiFlex > 0)
                          Expanded(
                            flex: upiFlex,
                            child: ColoredBox(color: c.upi),
                          ),
                        if (udhaarFlex > 0)
                          Expanded(
                            flex: udhaarFlex,
                            child: ColoredBox(color: c.udhaar),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: c.cash,
                label: 'Cash',
                value: Product.formatRupees(cash),
              ),
              _LegendDot(
                color: c.upi,
                label: 'UPI',
                value: Product.formatRupees(upi),
              ),
              _LegendDot(
                color: c.udhaar,
                label: 'Udhaar',
                value: Product.formatRupees(udhaar),
              ),
            ],
          ),
          if (state.cancelledBills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: c.border),
            const SizedBox(height: 8),
            Text(
              '${state.cancelledBills.length} cancelled (${Product.formatRupees(state.cancelledTotal)}) excluded from net sales',
              style: context.textTheme.bodySmall?.copyWith(
                color: c.textTertiary,
                fontSize: 11.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label ',
          style: context.textTheme.bodySmall?.copyWith(
            color: c.textSecondary,
            fontSize: 12,
          ),
        ),
        Text(
          value,
          style: context.textTheme.bodySmall?.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _DailyBarChartCard extends StatelessWidget {
  const _DailyBarChartCard({
    required this.month,
    required this.daily,
    required this.selectedDay,
    required this.onSelectDay,
  });

  final DateTime month;
  final List<DailySalesSummary> daily;
  final int? selectedDay;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final byDay = {for (final d in daily) d.date.day: d.total};
    final peakTotal = daily.map((d) => d.total).reduce((a, b) => a > b ? a : b);

    DailySalesSummary? selectedSummary;
    if (selectedDay != null) {
      for (final d in daily) {
        if (d.date.day == selectedDay) {
          selectedSummary = d;
          break;
        }
      }
    }

    DailySalesSummary? peakSummary;
    for (final d in daily) {
      if (d.total == peakTotal) {
        peakSummary = d;
        break;
      }
    }

    final headerSummary = selectedSummary ?? peakSummary;
    final headerLabel = selectedSummary != null
        ? 'Day ${headerSummary!.date.day} · ${Product.formatRupees(headerSummary.total)} (${headerSummary.billCount} ${headerSummary.billCount == 1 ? 'bill' : 'bills'})'
        : headerSummary != null
        ? 'Peak: Day ${headerSummary.date.day} · ${Product.formatRupees(headerSummary.total)}'
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionLabel('DAILY SALES'),
              const Spacer(),
              if (headerLabel != null)
                Text(
                  headerLabel,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: selectedSummary != null
                        ? c.textPrimary
                        : c.textSecondary,
                    fontWeight: selectedSummary != null
                        ? FontWeight.w700
                        : FontWeight.w600,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 86,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int day = 1; day <= daysInMonth; day++)
                  Expanded(
                    child: _DayBar(
                      value: byDay[day] ?? 0,
                      maxValue: peakTotal,
                      isPeak: peakSummary?.date.day == day,
                      isSelected: selectedDay == day,
                      onTap: (byDay[day] ?? 0) > 0
                          ? () => onSelectDay(day)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1',
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 10,
                ),
              ),
              Text(
                '${daysInMonth ~/ 2}',
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 10,
                ),
              ),
              Text(
                '$daysInMonth',
                style: context.textTheme.labelSmall?.copyWith(
                  color: c.textTertiary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.value,
    required this.maxValue,
    required this.isPeak,
    required this.isSelected,
    this.onTap,
  });

  final double value;
  final double maxValue;
  final bool isPeak;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    final height = value <= 0 ? 3.0 : (10.0 + ratio * 72.0);
    final color = isSelected
        ? c.primary
        : isPeak
        ? c.cash
        : value > 0
        ? c.textPrimary.withValues(alpha: 0.22)
        : c.border.withValues(alpha: 0.5);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopItemsCard extends StatelessWidget {
  const _TopItemsCard({required this.items});

  final List<TopItemSummary> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '${i + 1}',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: c.textTertiary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      items[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Text(
                    '${Product.formatQuantity(items[i].quantity)} ${items[i].unitSymbol}',
                    style: context.textTheme.bodySmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    Product.formatRupees(items[i].revenue),
                    style: context.textTheme.titleSmall?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1) Divider(height: 1, color: c.border),
          ],
        ],
      ),
    );
  }
}

class _MonthBillsCard extends StatelessWidget {
  const _MonthBillsCard({required this.bills, required this.onTapBill});

  final List<Bill> bills;
  final ValueChanged<Bill> onTapBill;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (bills.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.borderStrong),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          'No bills for this day.',
          style: context.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderStrong),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < bills.length; i++) ...[
            InkWell(
              onTap: () => onTapBill(bills[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bills[i].billNumber,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              decoration: bills[i].isCancelled
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            [
                              '${bills[i].createdAt.day} ${_shortMonth(bills[i].createdAt)}',
                              bills[i].customerName.trim().isEmpty
                                  ? 'Walk-in'
                                  : bills[i].customerName.trim(),
                              bills[i].paymentMode.label,
                              if (bills[i].isCancelled) 'Cancelled',
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: bills[i].isCancelled
                                  ? c.error
                                  : c.textTertiary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      Product.formatRupees(bills[i].total),
                      style: context.textTheme.titleSmall?.copyWith(
                        color: bills[i].isCancelled
                            ? c.textTertiary
                            : c.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: c.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
            if (i < bills.length - 1) Divider(height: 1, color: c.border),
          ],
        ],
      ),
    );
  }

  static const _monthsShort = [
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

  static String _shortMonth(DateTime dt) => _monthsShort[dt.month - 1];
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        text,
        style: context.textTheme.labelSmall?.copyWith(
          color: context.colors.textTertiary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.85,
          fontSize: 10.5,
        ),
      ),
    );
  }
}
