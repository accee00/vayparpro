part of 'scanner_bloc.dart';

enum ScannerStatus { scanning, picked, found, notFound }

class ScannerState extends Equatable {
  const ScannerState({
    required this.mode,
    this.status = ScannerStatus.scanning,
    this.lastCode,
    this.matchedProduct,
  });

  final ScanMode mode;
  final ScannerStatus status;
  final String? lastCode;
  final Product? matchedProduct;

  bool get isLocked => status != ScannerStatus.scanning;

  ScannerState copyWith({
    ScanMode? mode,
    ScannerStatus? status,
    String? lastCode,
    Product? matchedProduct,
    bool clearResult = false,
  }) {
    return ScannerState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      lastCode: clearResult ? null : (lastCode ?? this.lastCode),
      matchedProduct: clearResult
          ? null
          : (matchedProduct ?? this.matchedProduct),
    );
  }

  @override
  List<Object?> get props => [mode, status, lastCode, matchedProduct];
}
