import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/scanner/domain/entities/scan_result.dart';

part 'scanner_event.dart';
part 'scanner_state.dart';

/// Coordinates barcode detection/manual entry, duplicate suppression, and
/// local catalogue lookup for both [ScanMode.lookup] and [ScanMode.pickBarcode].
class ScannerBloc extends Bloc<ScannerEvent, ScannerState> {
  ScannerBloc({required ScanMode mode}) : super(ScannerState(mode: mode)) {
    on<BarcodeDetected>(_onCode);
    on<ManualBarcodeSubmitted>(_onManualCode);
    on<ScanResetRequested>(_onReset);
  }

  void _onCode(BarcodeDetected event, Emitter<ScannerState> emit) {
    if (state.isLocked) return;
    _resolveCode(event.code, event.catalogue, emit);
  }

  void _onManualCode(ManualBarcodeSubmitted event, Emitter<ScannerState> emit) {
    _resolveCode(event.code, event.catalogue, emit);
  }

  void _resolveCode(
    String rawCode,
    List<Product> catalogue,
    Emitter<ScannerState> emit,
  ) {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    if (state.mode == ScanMode.pickBarcode) {
      emit(state.copyWith(status: ScannerStatus.picked, lastCode: code));
      return;
    }

    Product? match;
    final normalized = code.toLowerCase();
    for (final product in catalogue) {
      if (product.barcodes.any((b) => b.trim().toLowerCase() == normalized)) {
        match = product;
        break;
      }
    }

    if (match != null) {
      emit(
        ScannerState(
          mode: state.mode,
          status: ScannerStatus.found,
          lastCode: code,
          matchedProduct: match,
        ),
      );
    } else {
      emit(
        ScannerState(
          mode: state.mode,
          status: ScannerStatus.notFound,
          lastCode: code,
        ),
      );
    }
  }

  void _onReset(ScanResetRequested event, Emitter<ScannerState> emit) {
    emit(state.copyWith(status: ScannerStatus.scanning, clearResult: true));
  }
}
