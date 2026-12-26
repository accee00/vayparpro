import 'package:equatable/equatable.dart';

/// Represents a paired Bluetooth thermal printer discovered on the device.
class PrinterDevice extends Equatable {
  const PrinterDevice({
    required this.macAddress,
    required this.name,
  });

  final String macAddress;
  final String name;

  String get displayName =>
      name.trim().isEmpty ? 'Unknown printer' : name.trim();

  @override
  List<Object?> get props => [macAddress, name];
}
