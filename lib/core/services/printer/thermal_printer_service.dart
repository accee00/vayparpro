import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vayparpro/core/utils/custom_logger.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';

import 'esc_pos_receipt_builder.dart';
import 'printer_device.dart';

class PrinterException implements Exception {
  const PrinterException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Lightweight singleton service for Bluetooth 58mm ESC/POS thermal printers.
///
/// Exposes [connectedDevice] and [isPrinting] as [ValueNotifier]s so screens
/// can react to printer status without a dedicated BLoC.
class ThermalPrinterService {
  ThermalPrinterService({EscPosReceiptBuilder? receiptBuilder})
    : _receiptBuilder = receiptBuilder ?? const EscPosReceiptBuilder();

  static const String _keyMac = 'printer_mac_address';
  static const String _keyName = 'printer_name';

  final EscPosReceiptBuilder _receiptBuilder;

  final ValueNotifier<PrinterDevice?> connectedDevice =
      ValueNotifier<PrinterDevice?>(null);
  final ValueNotifier<bool> isPrinting = ValueNotifier<bool>(false);

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Loads any previously saved printer from local storage on app startup.
  Future<void> init() async {
    try {
      final prefs = await _prefs;
      final mac = prefs.getString(_keyMac);
      if (mac == null || mac.trim().isEmpty) {
        connectedDevice.value = null;
        return;
      }
      final name = prefs.getString(_keyName) ?? '';
      connectedDevice.value = PrinterDevice(macAddress: mac, name: name);
    } catch (e, st) {
      logError('[printer.init] error', e, st);
    }
  }

  Future<List<PrinterDevice>> getPairedDevices() async {
    await _ensurePermissions();
    await _ensureBluetoothEnabled();

    logInfo('[printer.getPairedDevices] → reading paired devices');
    final bonded = await PrintBluetoothThermal.pairedBluetooths;
    final list = bonded
        .map((d) => PrinterDevice(macAddress: d.macAdress, name: d.name))
        .toList();
    logInfo('[printer.getPairedDevices] ← count=${list.length}');
    return list;
  }

  Future<void> connect(PrinterDevice device) async {
    await _ensurePermissions();
    await _ensureBluetoothEnabled();

    logInfo('[printer.connect] → ${device.name} (${device.macAddress})');
    final ok = await PrintBluetoothThermal.connect(
      macPrinterAddress: device.macAddress,
    );
    if (!ok) {
      throw PrinterException(
        'Could not connect to ${device.displayName}. Make sure it is turned on.',
      );
    }

    final prefs = await _prefs;
    await prefs.setString(_keyMac, device.macAddress);
    await prefs.setString(_keyName, device.name);
    connectedDevice.value = device;
    logInfo('[printer.connect] ← connected');
  }

  Future<void> disconnect() async {
    logInfo('[printer.disconnect] → disconnecting');
    await PrintBluetoothThermal.disconnect;
    final prefs = await _prefs;
    await prefs.remove(_keyMac);
    await prefs.remove(_keyName);
    connectedDevice.value = null;
  }

  Future<void> printBill(Bill bill) async {
    await _sendBytes(
      _receiptBuilder.buildBillReceipt(bill),
      errorMessage:
          'Could not send receipt to printer. Check that it is powered on and nearby.',
    );
    logInfo('[printer.printBill] ← sent ${bill.billNumber}');
  }

  Future<void> printTestReceipt(String storeName) async {
    await _sendBytes(
      _receiptBuilder.buildTestReceipt(storeName),
      errorMessage:
          'Test print failed. Check that the printer is powered on and has paper.',
    );
    logInfo('[printer.printTestReceipt] ← sent');
  }

  Future<void> _sendBytes(
    List<int> bytes, {
    required String errorMessage,
  }) async {
    if (isPrinting.value) return;
    isPrinting.value = true;
    try {
      await _ensureConnectedOrReconnect();
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) {
        throw PrinterException(errorMessage);
      }
    } finally {
      isPrinting.value = false;
    }
  }

  Future<void> _ensureConnectedOrReconnect() async {
    var connected = await PrintBluetoothThermal.connectionStatus;
    if (connected) return;

    final saved = connectedDevice.value;
    if (saved != null) {
      await _ensurePermissions();
      await _ensureBluetoothEnabled();
      connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: saved.macAddress,
      );
    }
    if (!connected) {
      throw const PrinterException(
        'No thermal printer connected. Please connect a paired printer first.',
      );
    }
  }

  Future<void> _ensurePermissions() async {
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.bluetooth,
        Permission.locationWhenInUse,
      ].request();

      final connectGranted =
          statuses[Permission.bluetoothConnect]?.isGranted ?? false;
      final scanGranted = statuses[Permission.bluetoothScan]?.isGranted ?? false;
      final legacyGranted =
          statuses[Permission.bluetooth]?.isGranted ?? false;

      if (!connectGranted && !scanGranted && !legacyGranted) {
        throw const PrinterException(
          'Bluetooth permission is required to find and connect thermal printers.',
        );
      }
    } else if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        throw const PrinterException(
          'Bluetooth permission is required. Please enable it in Settings.',
        );
      }
    }
  }

  Future<void> _ensureBluetoothEnabled() async {
    final enabled = await PrintBluetoothThermal.bluetoothEnabled;
    if (!enabled) {
      throw const PrinterException(
        'Bluetooth is turned off. Please enable Bluetooth and try again.',
      );
    }
  }

  void dispose() {
    connectedDevice.dispose();
    isPrinting.dispose();
  }
}
