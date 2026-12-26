import 'package:app_settings/app_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/di/init_di.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';

import 'printer_device.dart';
import 'thermal_printer_service.dart';

/// Opens the Bluetooth thermal printer picker & settings bottom sheet.
///
/// If [billToPrint] is provided, the sheet prints it automatically right after
/// a printer connects successfully.
Future<void> showPrinterSettingsSheet(
  BuildContext context, {
  String storeName = 'VayparPro',
  Bill? billToPrint,
  ThermalPrinterService? service,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PrinterSettingsSheet(
      service: service ?? sl<ThermalPrinterService>(),
      storeName: storeName,
      billToPrint: billToPrint,
    ),
  );
}

class _PrinterSettingsSheet extends StatefulWidget {
  const _PrinterSettingsSheet({
    required this.service,
    required this.storeName,
    this.billToPrint,
  });

  final ThermalPrinterService service;
  final String storeName;
  final Bill? billToPrint;

  @override
  State<_PrinterSettingsSheet> createState() => _PrinterSettingsSheetState();
}

class _PrinterSettingsSheetState extends State<_PrinterSettingsSheet> {
  List<PrinterDevice> _devices = const [];
  bool _scanning = false;
  bool _connecting = false;

  bool get _isBusy => _scanning || _connecting || widget.service.isPrinting.value;

  @override
  void initState() {
    super.initState();
    _scanDevices();
  }

  Future<void> _scanDevices() async {
    setState(() => _scanning = true);
    try {
      final devices = await widget.service.getPairedDevices();
      if (!mounted) return;
      setState(() => _devices = devices);
    } on PrinterException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.message, type: SnackBarType.failure);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Unable to read paired Bluetooth devices.',
          type: SnackBarType.failure,
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _connect(PrinterDevice device) async {
    setState(() => _connecting = true);
    try {
      await widget.service.connect(device);
      if (!mounted) return;

      if (widget.billToPrint != null) {
        await _printBill();
      } else {
        showAppSnackBar(context, 'Connected to ${device.displayName}');
      }
    } on PrinterException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.message, type: SnackBarType.failure);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Failed to connect to ${device.displayName}.',
          type: SnackBarType.failure,
        );
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _disconnect() async {
    try {
      await widget.service.disconnect();
      if (mounted) {
        showAppSnackBar(context, 'Printer disconnected');
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Could not disconnect printer.',
          type: SnackBarType.failure,
        );
      }
    }
  }

  Future<void> _printBill() async {
    final bill = widget.billToPrint;
    if (bill == null) return;
    try {
      await widget.service.printBill(bill);
      if (!mounted) return;
      showAppSnackBar(context, 'Receipt printed (${bill.billNumber})');
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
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

  Future<void> _testPrint() async {
    try {
      await widget.service.printTestReceipt(widget.storeName);
      if (mounted) {
        showAppSnackBar(context, 'Test receipt printed');
      }
    } on PrinterException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.message, type: SnackBarType.failure);
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Test print failed. Please try again.',
          type: SnackBarType.failure,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return ValueListenableBuilder<PrinterDevice?>(
      valueListenable: widget.service.connectedDevice,
      builder: (context, connected, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: widget.service.isPrinting,
          builder: (context, printing, _) {
            final busy = _isBusy || printing;

            return SafeArea(
              top: false,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                ),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.lg),
                  ),
                  border: Border.all(color: c.borderStrong),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                      padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.billToPrint != null
                                      ? 'Connect printer to print'
                                      : 'Thermal printer',
                                  style: context.textTheme.titleMedium?.copyWith(
                                    color: c.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '58mm Bluetooth ESC/POS printers',
                                  style: context.textTheme.bodySmall?.copyWith(
                                    color: c.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: busy ? null : _scanDevices,
                            tooltip: 'Refresh paired printers',
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: c.border),
                    if (connected != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.cash.withValues(alpha: 0.08),
                            border: Border.all(
                              color: c.cash.withValues(alpha: 0.35),
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.print_rounded,
                                    size: 18,
                                    color: c.cash,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          connected.displayName,
                                          style: context.textTheme.bodyMedium
                                              ?.copyWith(
                                            color: c.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          connected.macAddress,
                                          style: context.textTheme.bodySmall
                                              ?.copyWith(
                                            color: c.textSecondary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.cash.withValues(alpha: 0.16),
                                      borderRadius:
                                          BorderRadius.circular(AppRadius.sm),
                                    ),
                                    child: Text(
                                      'Saved',
                                      style: context.textTheme.labelSmall
                                          ?.copyWith(
                                        color: c.cash,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: busy
                                          ? null
                                          : (widget.billToPrint != null
                                                ? _printBill
                                                : _testPrint),
                                      icon: Icon(
                                        printing
                                            ? Icons.hourglass_top_rounded
                                            : Icons.print_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        widget.billToPrint != null
                                            ? 'Print bill'
                                            : 'Test print',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: c.textPrimary,
                                        side: BorderSide(color: c.borderStrong),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.md,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: busy ? null : _disconnect,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: c.error,
                                      side: BorderSide(
                                        color: c.error.withValues(alpha: 0.4),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                      ),
                                    ),
                                    child: const Text('Forget'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                      child: Text(
                        'PAIRED BLUETOOTH DEVICES',
                        style: context.textTheme.labelSmall?.copyWith(
                          color: c.textTertiary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    Flexible(
                      child: _buildDeviceList(context, connected, busy),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: OutlinedButton.icon(
                        onPressed: () => AppSettings.openAppSettings(
                          type: AppSettingsType.bluetooth,
                        ),
                        icon: const Icon(
                          Icons.bluetooth_searching_rounded,
                          size: 17,
                        ),
                        label: const Text('Open Bluetooth settings'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.textPrimary,
                          backgroundColor: c.surface,
                          side: BorderSide(color: c.borderStrong),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDeviceList(
    BuildContext context,
    PrinterDevice? connected,
    bool busy,
  ) {
    final c = context.colors;

    if (_scanning) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    if (_devices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bluetooth_disabled_rounded,
              size: 32,
              color: c.textTertiary,
            ),
            const SizedBox(height: 10),
            Text(
              'No paired printers found',
              style: context.textTheme.bodyMedium?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pair your 58mm thermal printer in Bluetooth settings, then tap refresh.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      itemCount: _devices.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final device = _devices[index];
        final isSelected = connected?.macAddress == device.macAddress;
        return _DeviceTile(
          device: device,
          isSelected: isSelected,
          isBusy: busy,
          onTap: () => _connect(device),
        );
      },
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.isSelected,
    required this.isBusy,
    required this.onTap,
  });

  final PrinterDevice device;
  final bool isSelected;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return InkWell(
      onTap: isBusy ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(
            color: isSelected ? c.cash : c.borderStrong,
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isSelected
                    ? c.cash.withValues(alpha: 0.14)
                    : c.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                Icons.print_outlined,
                size: 17,
                color: isSelected ? c.cash : c.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    device.macAddress,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: c.textTertiary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              isSelected ? 'Connected' : 'Connect',
              style: context.textTheme.labelMedium?.copyWith(
                color: isSelected ? c.cash : c.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
