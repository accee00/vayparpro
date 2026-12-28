import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vayparpro/core/di/init_di.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/services/printer/printer_settings_sheet.dart';
import 'package:vayparpro/core/services/printer/thermal_printer_service.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/widgets/app_confirm_dialog.dart';
import 'package:vayparpro/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/billing/presentation/widgets/receipt_card.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/udhaar/presentation/bloc/udhaar_bloc.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.bill});

  final Bill bill;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late Bill _bill;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _bill = widget.bill;
  }

  Future<void> _shareReceipt() async {
    await SharePlus.instance.share(
      ShareParams(
        text: _bill.toReceiptText(),
        subject: 'Receipt ${_bill.billNumber} - ${_bill.storeName}',
      ),
    );
  }

  Future<void> _copyReceipt() async {
    await Clipboard.setData(ClipboardData(text: _bill.toReceiptText()));
    if (mounted) {
      showAppSnackBar(context, 'Receipt copied to clipboard');
    }
  }

  Future<void> _printReceipt() async {
    final printer = sl<ThermalPrinterService>();
    if (printer.connectedDevice.value == null) {
      await showPrinterSettingsSheet(
        context,
        storeName: _bill.storeName,
        billToPrint: _bill,
      );
      return;
    }

    try {
      await printer.printBill(_bill);
      if (mounted) {
        showAppSnackBar(context, 'Receipt printed (${_bill.billNumber})');
      }
    } on PrinterException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.message, type: SnackBarType.failure);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Failed to print receipt. Please try again.',
          type: SnackBarType.failure,
        );
      }
    }
  }

  Future<void> _confirmCancel() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _CancelBillDialog(),
    );
    if (reason == null || !mounted) return;

    final productsById = {
      for (final p in context.read<ProductBloc>().state.products) p.id: p,
    };
    _cancelling = true;
    context.read<BillingBloc>().add(
      CancelBillRequested(
        bill: _bill,
        reason: reason,
        productsById: productsById,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<BillingBloc, BillingState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (!_cancelling) return;
        if (state.status == BillingStatus.cancelled &&
            state.lastCancelledBill?.id == _bill.id) {
          _cancelling = false;
          setState(() => _bill = state.lastCancelledBill!);
          final productBloc = context.read<ProductBloc>();
          for (final updated in state.lastUpdatedProducts) {
            productBloc.add(ProductStockUpdated(updated));
          }
          final updatedCustomer = state.lastUpdatedCustomer;
          if (updatedCustomer != null) {
            context.read<UdhaarBloc>().add(CustomerSynced(updatedCustomer));
          }
          showAppSnackBar(context, 'Bill cancelled & stock restored');
        } else if (state.status == BillingStatus.failure &&
            state.errorMessage != null) {
          _cancelling = false;
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: c.stage,
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                            child: Text(
                              'Receipt',
                              style: context.textTheme.titleLarge?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 21,
                                letterSpacing: -0.6,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => showPrinterSettingsSheet(
                              context,
                              storeName: _bill.storeName,
                              billToPrint: _bill,
                            ),
                            tooltip: 'Printer settings',
                            icon: const Icon(Icons.print_outlined, size: 19),
                          ),
                          IconButton(
                            onPressed: _copyReceipt,
                            tooltip: 'Copy receipt text',
                            icon: const Icon(Icons.copy_rounded, size: 19),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                        child: ReceiptCard(bill: _bill),
                      ),
                    ),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  sl<ThermalPrinterService>().isPrinting,
                              builder: (context, isPrinting, _) {
                                return Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            isPrinting ? null : _printReceipt,
                                        icon: Icon(
                                          isPrinting
                                              ? Icons.hourglass_top_rounded
                                              : Icons.print_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          isPrinting ? 'Printing...' : 'Print',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: c.textPrimary,
                                          backgroundColor: c.surface,
                                          side: BorderSide(
                                            color: c.borderStrong,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _shareReceipt,
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Share'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: c.textPrimary,
                                          side: BorderSide(
                                            color: c.borderStrong,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!_bill.isCancelled) ...[
                                      const SizedBox(width: 8),
                                      IconButton(
                                        onPressed: state.isSaving
                                            ? null
                                            : _confirmCancel,
                                        tooltip: 'Cancel bill',
                                        icon: Icon(
                                          Icons.cancel_outlined,
                                          size: 19,
                                          color: c.error,
                                        ),
                                        style: IconButton.styleFrom(
                                          side: BorderSide(
                                            color: c.error.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.md,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            AuthPrimaryButton(
                              label: 'New bill',
                              trailingIcon: Icons.add_rounded,
                              onPressed: () =>
                                  context.pushReplacement(AppRoutes.billing),
                            ),
                          ],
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

class _CancelBillDialog extends StatefulWidget {
  const _CancelBillDialog();

  @override
  State<_CancelBillDialog> createState() => _CancelBillDialogState();
}

class _CancelBillDialogState extends State<_CancelBillDialog> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      icon: Icons.cancel_outlined,
      title: 'Cancel this bill?',
      message:
          'The bill stays in history marked Cancelled and sold stock will be returned to inventory.',
      isDestructive: true,
      cancelLabel: 'Keep bill',
      confirmLabel: 'Cancel bill',
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: () => Navigator.of(context).pop(_reasonController.text.trim()),
      body: TextField(
        controller: _reasonController,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Reason (optional)',
          hintText: 'e.g. Wrong item billed',
        ),
      ),
    );
  }
}
