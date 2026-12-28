import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_colors.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:vayparpro/features/inventory/presentation/widgets/adjust_stock_sheet.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/products/presentation/bloc/product_bloc.dart';
import 'package:vayparpro/features/scanner/domain/entities/scan_result.dart';
import 'package:vayparpro/features/scanner/presentation/bloc/scanner_bloc.dart';
import 'package:vayparpro/features/scanner/presentation/widgets/scan_result_sheet.dart';
import 'package:vayparpro/features/scanner/presentation/widgets/scanner_overlay.dart';

/// Full-screen camera barcode scanner built on `mobile_scanner`.
///
/// Supports:
/// - [ScanMode.lookup]: matches scanned codes against `ProductBloc` catalogue,
///   opening a bottom sheet to edit found products or create missing ones.
/// - [ScanMode.pickBarcode]: immediately pops back with the scanned code string.
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key, this.mode = ScanMode.lookup});

  final ScanMode mode;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    returnImage: false,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.itf14,
      BarcodeFormat.qrCode,
    ],
  );

  late final ScannerBloc _scannerBloc = ScannerBloc(mode: widget.mode);
  final TextEditingController _manualController = TextEditingController();
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.mode != ScanMode.pickBarcode) {
      context.read<ProductBloc>().add(const LoadProducts());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller.stop();
    } else if (state == AppLifecycleState.resumed &&
        !_scannerBloc.state.isLocked) {
      _controller.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _manualController.dispose();
    _controller.dispose();
    _scannerBloc.close();
    super.dispose();
  }

  List<Product> _catalogue() => context.read<ProductBloc>().state.products;

  void _onDetect(BarcodeCapture capture) {
    if (_scannerBloc.state.isLocked) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _scannerBloc.add(BarcodeDetected(code: raw, catalogue: _catalogue()));
        break;
      }
    }
  }

  void _submitManual() {
    final code = _manualController.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    _scannerBloc.add(
      ManualBarcodeSubmitted(code: code, catalogue: _catalogue()),
    );
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) {
        setState(() => _torchOn = !_torchOn);
      }
    } catch (_) {
      // Device has no torch (e.g. emulator / tablet).
    }
  }

  Future<void> _handleState(BuildContext context, ScannerState state) async {
    if (state.status == ScannerStatus.scanning) return;

    await HapticFeedback.mediumImpact();
    await SystemSound.play(SystemSoundType.click);
    if (!context.mounted) return;

    if (state.status == ScannerStatus.picked && state.lastCode != null) {
      context.pop(state.lastCode);
      return;
    }

    if (widget.mode == ScanMode.addToCart && state.lastCode != null) {
      await _handleAddToCartScan(context, state);
      return;
    }

    if (state.lastCode == null) return;
    await _controller.stop();
    if (!context.mounted) return;

    final action = await showScanResultSheet(
      context,
      barcode: state.lastCode!,
      matchedProduct: state.matchedProduct,
    );
    if (!context.mounted) return;

    switch (action) {
      case ScanSheetAction.addToBill:
        if (state.matchedProduct != null) {
          context.read<BillingBloc>().add(
            AddProductToCart(state.matchedProduct!),
          );
          showAppSnackBar(
            context,
            'Added ${state.matchedProduct!.name} to bill',
          );
        }
        _manualController.clear();
        _scannerBloc.add(const ScanResetRequested());
        await _controller.start();
        return;
      case ScanSheetAction.adjustStock:
        if (state.matchedProduct != null) {
          await showAdjustStockSheet(context, product: state.matchedProduct!);
        }
        if (!context.mounted) return;
        _manualController.clear();
        _scannerBloc.add(const ScanResetRequested());
        await _controller.start();
        return;
      case ScanSheetAction.editProduct:
        if (state.matchedProduct != null) {
          context.pushReplacement(
            AppRoutes.productForm,
            extra: state.matchedProduct,
          );
        }
        return;
      case ScanSheetAction.createProduct:
        context.pushReplacement(
          AppRoutes.productForm,
          extra: Product(name: '', barcodes: [state.lastCode!]),
        );
        return;
      case ScanSheetAction.scanAgain:
      case null:
        _manualController.clear();
        _scannerBloc.add(const ScanResetRequested());
        await _controller.start();
    }
  }

  Future<void> _handleAddToCartScan(
    BuildContext context,
    ScannerState state,
  ) async {
    final code = state.lastCode!;
    final product = state.matchedProduct;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();

    if (product != null) {
      if (!product.isActive) {
        showAppSnackBar(
          context,
          '"${product.name}" is marked inactive',
          type: SnackBarType.failure,
        );
      } else {
        final billingBloc = context.read<BillingBloc>();
        billingBloc.add(AddProductToCart(product));
        final lineCount = billingBloc.state.cartLineCount;
        showAppSnackBar(
          context,
          'Added ${product.name} · ${Product.formatRupees(product.effectivePrice)} (${lineCount + (billingBloc.state.cartItems.any((i) => i.product.id == product.id) ? 0 : 1)} in bill)',
        );
      }
    } else {
      final router = GoRouter.of(context);
      messenger?.showSnackBar(
        SnackBar(
          content: Text('No product for "$code"'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Add',
            onPressed: () {
              router.push(
                AppRoutes.productForm,
                extra: Product(name: '', barcodes: [code]),
              );
            },
          ),
        ),
      );
    }

    _manualController.clear();
    // Brief cooldown prevents rapid duplicate scans of the same packet.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    _scannerBloc.add(const ScanResetRequested());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocProvider<ScannerBloc>.value(
      value: _scannerBloc,
      child: BlocConsumer<ScannerBloc, ScannerState>(
        listenWhen: (prev, curr) => prev.status != curr.status,
        listener: _handleState,
        builder: (context, state) {
          final isPicker = widget.mode == ScanMode.pickBarcode;
          final isAddToCart = widget.mode == ScanMode.addToCart;

          return Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controller,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => _CameraErrorFallback(
                    message: _errorMessage(error.errorCode),
                    onRetry: () => _controller.start(),
                  ),
                ),
                ScannerOverlay(
                  windowSize: const Size(276, 168),
                  isLocked: state.isLocked,
                ),
                // Top controls
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Row(
                        children: [
                          _OverlayIconButton(
                            icon: Icons.close_rounded,
                            tooltip: 'Close',
                            onTap: () => context.pop(),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isPicker
                                  ? 'Scan product barcode'
                                  : isAddToCart
                                  ? 'Scan items to bill'
                                  : 'Scan barcode',
                              style: context.textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          _OverlayIconButton(
                            icon: _torchOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            tooltip: _torchOn
                                ? 'Turn off flash'
                                : 'Turn on flash',
                            isActive: _torchOn,
                            onTap: _toggleTorch,
                          ),
                          const SizedBox(width: 8),
                          _OverlayIconButton(
                            icon: Icons.cameraswitch_outlined,
                            tooltip: 'Switch camera',
                            onTap: () => _controller.switchCamera(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Bottom manual entry bar
                SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isPicker)
                            BlocBuilder<BillingBloc, BillingState>(
                              buildWhen: (p, c) =>
                                  p.cartLineCount != c.cartLineCount ||
                                  p.grandTotal != c.grandTotal,
                              builder: (context, billState) {
                                if (billState.cartLineCount == 0) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      if (isAddToCart) {
                                        context.pop();
                                      } else {
                                        context.pushReplacement(
                                          AppRoutes.billing,
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.shopping_cart_outlined,
                                      size: 16,
                                    ),
                                    label: Text(
                                      isAddToCart
                                          ? 'View bill (${billState.cartLineCount}) · ${Product.formatRupees(billState.grandTotal)}'
                                          : 'Open bill (${billState.cartLineCount}) · ${Product.formatRupees(billState.grandTotal)}',
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: c.cash,
                                      foregroundColor: AppColors.onAccent(
                                        c.cash,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.md,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          Text(
                            isAddToCart
                                ? 'Keep scanning — items are added automatically'
                                : 'Align EAN, UPC, Code 128, or QR inside the frame',
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: c.surface.withValues(alpha: 0.94),
                              border: Border.all(color: c.borderStrong),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _manualController,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submitManual(),
                                    style: context.textTheme.bodyMedium
                                        ?.copyWith(
                                          color: c.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                    decoration: InputDecoration(
                                      hintText: 'Or type barcode manually…',
                                      filled: false,
                                      isDense: true,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 10,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                FilledButton(
                                  onPressed: _submitManual,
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
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    isPicker ? 'Use' : 'Find',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _errorMessage(MobileScannerErrorCode code) {
    return switch (code) {
      MobileScannerErrorCode.permissionDenied => 'Camera permission denied. Allow camera access in settings or enter the barcode manually below.',
      MobileScannerErrorCode.unsupported => 'Camera scanning is not available on this device. Enter the barcode manually below.',
      _ => 'Could not start the camera. Retry or enter the barcode manually below.',
    };
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: isActive
            ? c.cash.withValues(alpha: 0.9)
            : Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              border: Border.all(
                color: isActive ? c.cash : Colors.white.withValues(alpha: 0.25),
              ),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: 19, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _CameraErrorFallback extends StatelessWidget {
  const _CameraErrorFallback({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.videocam_off_outlined,
              color: Colors.white.withValues(alpha: 0.72),
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodySmall?.copyWith(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry camera'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
