import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vayparpro/core/services/printer/esc_pos_receipt_builder.dart';
import 'package:vayparpro/core/services/printer/printer_device.dart';
import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

Bill _sampleBill({BillStatus status = BillStatus.completed}) {
  final now = DateTime(2026, 12, 25, 19, 30);
  return Bill(
    id: 'b1',
    storeId: 's1',
    billNumber: 'VP-261225-1001',
    status: status,
    storeName: 'Harsh Kirana',
    storePhone: '9876543210',
    storeAddress: 'Main Market, Pantnagar',
    storeGstin: '05abcde1234f1z5',
    storeUpiId: 'harsh@upi',
    customerName: 'Amit',
    customerPhone: '9999988888',
    items: const [
      BillLineItem(
        productId: 'p1',
        name: 'Notebook',
        unit: ProductUnit.pcs,
        productType: ProductType.packaged,
        unitPrice: 120,
        quantity: 2,
        itemDiscountAmount: 20,
        lineTotal: 220,
      ),
    ],
    subtotal: 240,
    itemDiscountTotal: 20,
    total: 220,
    paymentMode: PaymentMode.split,
    cashAmount: 100,
    upiAmount: 120,
    upiConfirmed: true,
    cancelReason: status == BillStatus.cancelled ? 'Wrong item' : '',
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  group('PrinterDevice', () {
    test('displayName falls back when name is blank', () {
      const unnamed = PrinterDevice(macAddress: 'AA:BB', name: '  ');
      expect(unnamed.displayName, 'Unknown printer');

      const named = PrinterDevice(macAddress: 'AA:BB', name: 'POS-58');
      expect(named.displayName, 'POS-58');
    });
  });

  group('EscPosReceiptBuilder', () {
    const builder = EscPosReceiptBuilder();

    test('sanitize replaces rupee glyph and smart punctuation', () {
      expect(EscPosReceiptBuilder.sanitize('₹120 – “OK”'), 'Rs.120 - "OK"');
    });

    test('buildBillReceipt includes ESC/POS init, items, discount, and split', () {
      final bytes = builder.buildBillReceipt(_sampleBill());
      expect(bytes.take(2).toList(), EscPosCommands.init);

      final text = latin1.decode(bytes);
      expect(text, contains('Harsh Kirana'));
      expect(text, contains('GSTIN: 05ABCDE1234F1Z5'));
      expect(text, contains('VP-261225-1001'));
      expect(text, contains('Customer: Amit (9999988888)'));
      expect(text, contains('Notebook'));
      expect(text, contains('Rs.220'));
      expect(text, contains('-Rs.20'));
      expect(text, contains('Cash'));
      expect(text, contains('UPI (OK)'));
      expect(text, contains('harsh@upi'));
      expect(text, isNot(contains('₹')));
    });

    test('buildBillReceipt includes CANCELLED banner when cancelled', () {
      final text = latin1.decode(
        builder.buildBillReceipt(_sampleBill(status: BillStatus.cancelled)),
      );
      expect(text, contains('*** CANCELLED ***'));
      expect(text, contains('Reason: Wrong item'));
    });

    test('buildTestReceipt outputs valid test content', () {
      final text = latin1.decode(builder.buildTestReceipt('Harsh Kirana'));
      expect(text, contains('Harsh Kirana'));
      expect(text, contains('Thermal Printer Test'));
      expect(text, contains('Rs.100'));
    });
  });
}
