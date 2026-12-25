part of 'scanner_bloc.dart';

sealed class ScannerEvent extends Equatable {
  const ScannerEvent();

  @override
  List<Object?> get props => [];
}

final class BarcodeDetected extends ScannerEvent {
  const BarcodeDetected({
    required this.code,
    required this.catalogue,
  });

  final String code;
  final List<Product> catalogue;

  @override
  List<Object?> get props => [code, catalogue];
}

final class ManualBarcodeSubmitted extends ScannerEvent {
  const ManualBarcodeSubmitted({
    required this.code,
    required this.catalogue,
  });

  final String code;
  final List<Product> catalogue;

  @override
  List<Object?> get props => [code, catalogue];
}

final class ScanResetRequested extends ScannerEvent {
  const ScanResetRequested();
}
