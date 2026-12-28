import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vayparpro/core/constants/app_icons.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_empty_state.dart';
import 'package:vayparpro/core/widgets/app_summary_strip.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'package:vayparpro/features/udhaar/domain/entities/customer.dart';
import 'package:vayparpro/features/udhaar/domain/entities/udhaar_entry.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/add_udhaar_sheet.dart';
import 'package:vayparpro/features/udhaar/presentation/widgets/record_payment_sheet.dart';

/// Customer ledger screen built with the exact same Mono-Vivid layout
/// primitives as [StockScreen], [BillsScreen], and [UdhaarScreen].
class CustomerLedgerScreen extends StatefulWidget {
  const CustomerLedgerScreen({super.key, required this.customer});

  final Customer customer;

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  String? _loadingBillId;

  @override
  void initState() {
    super.initState();
    context.read<UdhaarBloc>().add(LoadCustomerLedger(widget.customer.id));
  }

  Future<void> _shareReminder(Customer customer) async {
    final store = context.read<StoreBloc>().state.profile;
    final rawName = store?.storeName.trim() ?? '';
    final storeName = rawName.isEmpty ? 'our store' : rawName;
    final rawUpi = store?.upiId.trim() ?? '';
    final upiLine = rawUpi.isNotEmpty ? '\nPay via UPI: $rawUpi' : '';
    final message =
        'Hi ${customer.name}, your pending udhaar balance at $storeName is ${Product.formatRupees(customer.totalDue)}.$upiLine\nThank you!';
    await SharePlus.instance.share(
      ShareParams(text: message, subject: 'Payment reminder - $storeName'),
    );
  }

  void _openBill(String billId) {
    if (billId.isEmpty || _loadingBillId != null) return;
    setState(() => _loadingBillId = billId);
    context.read<UdhaarBloc>().add(LoadUdhaarBillRequested(billId));
  }

  Future<void> _refresh() {
    final bloc = context.read<UdhaarBloc>();
    bloc.add(const LoadCustomers());
    bloc.add(LoadCustomerLedger(widget.customer.id));
    return bloc.stream
        .firstWhere((s) => !s.loadingEntries)
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<UdhaarBloc, UdhaarState>(
      listenWhen: (prev, curr) =>
          prev.status != curr.status || prev.openingBill != curr.openingBill,
      listener: (context, state) {
        if (_loadingBillId == null) return;
        if (state.status == UdhaarStatus.billLoaded &&
            state.selectedBill != null) {
          setState(() => _loadingBillId = null);
          context.push(AppRoutes.receipt, extra: state.selectedBill);
        } else if (state.status == UdhaarStatus.failure &&
            !state.openingBill &&
            state.errorMessage != null) {
          setState(() => _loadingBillId = null);
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, state) {
        final customer =
            state.customerById(widget.customer.id) ?? widget.customer;
        final entries = state.entries
            .where((e) => e.customerId == customer.id)
            .toList();

        double totalGiven = 0;
        double totalGot = 0;
        for (final e in entries) {
          if (e.isCredit) {
            totalGiven += e.absAmount;
          } else {
            totalGot += e.absAmount;
          }
        }

        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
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
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 17,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.titleLarge?.copyWith(
                                    color: c.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 21,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                Text(
                                  customer.phone.isNotEmpty
                                      ? '+91 ${customer.phone}'
                                      : (customer.hasDue
                                            ? 'Pending balance'
                                            : 'Settled'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (customer.hasDue) ...[
                            SizedBox.square(
                              dimension: 40,
                              child: Tooltip(
                                message: 'Send reminder',
                                child: OutlinedButton(
                                  onPressed: () => _shareReminder(customer),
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
                                    Icons.share_outlined,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          FilledButton.icon(
                            onPressed: () =>
                                showAddUdhaarSheet(context, customer: customer),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('Add'),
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
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AppSummaryStrip(
                        stats: [
                          AppSummaryStat(
                            label: 'PENDING',
                            value: Product.formatRupees(customer.totalDue),
                            valueColor: customer.hasDue ? c.udhaar : c.cash,
                          ),
                          AppSummaryStat(
                            label: 'GIVEN',
                            value: Product.formatRupees(totalGiven),
                          ),
                          AppSummaryStat(
                            label: 'RECEIVED',
                            value: Product.formatRupees(totalGot),
                            valueColor: totalGot > 0 ? c.cash : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            'ENTRIES',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.85,
                              fontSize: 10.5,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${entries.length}',
                            style: context.textTheme.labelSmall?.copyWith(
                              color: c.textTertiary,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        color: c.primary,
                        onRefresh: _refresh,
                        child: state.loadingEntries && entries.isEmpty
                            ? const Center(
                                child: CircularProgressIndicator.adaptive(),
                              )
                            : entries.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                children: const [
                                  SizedBox(height: 48),
                                  AppEmptyState(
                                    svgAsset: AppIcons.history,
                                    title: 'No entries yet',
                                    subtitle: 'Udhaar bills, manual additions, and payments will show up here.',
                                  ),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  20 +
                                      (customer.hasDue
                                          ? 0.0
                                          : MediaQuery.paddingOf(
                                              context,
                                            ).bottom),
                                ),
                                itemCount: entries.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final entry = entries[index];
                                  return _LedgerTile(
                                    entry: entry,
                                    isLoading:
                                        _loadingBillId != null &&
                                        _loadingBillId == entry.billId,
                                    onTap: entry.billId.isNotEmpty
                                        ? () => _openBill(entry.billId)
                                        : null,
                                  );
                                },
                              ),
                      ),
                    ),
                    if (customer.hasDue)
                      Container(
                        decoration: BoxDecoration(
                          color: c.bg,
                          border: Border(top: BorderSide(color: c.border)),
                        ),
                        child: SafeArea(
                          top: false,
                          left: false,
                          right: false,
                          minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          child: FilledButton.icon(
                            onPressed: () => showRecordPaymentSheet(
                              context,
                              customer: customer,
                            ),
                            icon: const Icon(Icons.payments_outlined, size: 17),
                            label: Text(
                              'Record payment · ${Product.formatRupees(customer.totalDue)}',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: c.primary,
                              foregroundColor: c.onPrimary,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LedgerTile extends StatelessWidget {
  const _LedgerTile({
    required this.entry,
    this.isLoading = false,
    this.onTap,
  });

  final UdhaarEntry entry;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isCredit = entry.isCredit;
    final accent = isCredit ? c.udhaar : c.cash;
    final sign = isCredit ? '+' : '-';

    final cleanNote = entry.note.trim();
    final isRedundantBillNote =
        entry.billNumber.isNotEmpty &&
        cleanNote.toLowerCase() == 'bill ${entry.billNumber}'.toLowerCase();

    final title = entry.billNumber.isNotEmpty
        ? entry.billNumber
        : entry.type.label;

    final metaParts = <String>[
      _fmtShortDate(entry.createdAt),
      if (entry.billNumber.isNotEmpty) entry.type.label,
      if (entry.paymentMode != UdhaarPaymentMode.none) entry.paymentMode.label,
      if (cleanNote.isNotEmpty && !isRedundantBillNote) cleanNote,
    ];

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
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isCredit ? c.stage : c.cash.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  isCredit
                      ? (entry.billNumber.isNotEmpty
                            ? Icons.receipt_long_outlined
                            : Icons.add_rounded)
                      : Icons.arrow_downward_rounded,
                  size: 16,
                  color: isCredit ? c.textSecondary : c.cash,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: c.textTertiary,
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
                    '$sign${Product.formatRupees(entry.absAmount)}',
                    style: context.textTheme.titleSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'Bal ${Product.formatRupees(entry.newDue)}',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 10.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (isLoading) ...[
                const SizedBox(width: 8),
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator.adaptive(strokeWidth: 2),
                ),
              ] else if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: c.textTertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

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

  static String _fmtShortDate(DateTime dt) {
    final mon = _months[dt.month - 1];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '${dt.day} $mon, $h:$min $ap';
  }
}
