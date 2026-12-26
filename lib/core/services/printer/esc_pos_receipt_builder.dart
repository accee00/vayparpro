import 'dart:convert';

import 'package:vayparpro/features/billing/domain/entities/bill.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';

/// Raw ESC/POS command constants compatible with standard 58mm/80mm thermal printers.
abstract final class EscPosCommands {
  static const List<int> init = [0x1B, 0x40];
  static const List<int> alignLeft = [0x1B, 0x61, 0x00];
  static const List<int> alignCenter = [0x1B, 0x61, 0x01];
  static const List<int> alignRight = [0x1B, 0x61, 0x02];
  static const List<int> boldOn = [0x1B, 0x45, 0x01];
  static const List<int> boldOff = [0x1B, 0x45, 0x00];
  static const List<int> textNormal = [0x1D, 0x21, 0x00];
  static const List<int> textDouble = [0x1D, 0x21, 0x11];
  static const List<int> lineFeed = [0x0A];
}

/// Pure-Dart ESC/POS receipt generator formatted for 58mm (32-column) thermal rolls.
///
/// Replaces `₹` with `Rs.` and normalizes non-ASCII punctuation so budget
/// ESC/POS printers never output garbled bytes.
class EscPosReceiptBuilder {
  const EscPosReceiptBuilder({this.lineWidth = 32});

  final int lineWidth;

  String get _divider => '-' * lineWidth;

  List<int> buildBillReceipt(Bill bill) {
    final bytes = <int>[...EscPosCommands.init];

    // Store header
    bytes
      ..addAll(EscPosCommands.alignCenter)
      ..addAll(EscPosCommands.boldOn)
      ..addAll(EscPosCommands.textDouble)
      ..addAll(
        _wrapAndEncode(
          bill.storeName.trim().isEmpty ? 'VayparPro' : bill.storeName.trim(),
          width: lineWidth ~/ 2,
        ),
      )
      ..addAll(EscPosCommands.textNormal)
      ..addAll(EscPosCommands.boldOff);

    if (bill.storeAddress.trim().isNotEmpty) {
      bytes.addAll(_wrapAndEncode(bill.storeAddress.trim()));
    }
    if (bill.storePhone.trim().isNotEmpty) {
      bytes.addAll(_line('Ph: +91 ${bill.storePhone.trim()}'));
    }
    if (bill.storeGstin.trim().isNotEmpty) {
      bytes.addAll(_line('GSTIN: ${bill.storeGstin.trim().toUpperCase()}'));
    }

    bytes
      ..addAll(_line(_divider))
      ..addAll(EscPosCommands.alignLeft)
      ..addAll(_line('Bill: ${bill.billNumber}'))
      ..addAll(_line('Date: ${_formatDate(bill.createdAt)}'));

    if (bill.customerName.trim().isNotEmpty) {
      final phone = bill.customerPhone.trim().isNotEmpty
          ? ' (${bill.customerPhone.trim()})'
          : '';
      bytes.addAll(
        _wrapAndEncode('Customer: ${bill.customerName.trim()}$phone'),
      );
    }

    if (bill.isCancelled) {
      bytes
        ..addAll(EscPosCommands.alignCenter)
        ..addAll(EscPosCommands.boldOn)
        ..addAll(_line('*** CANCELLED ***'))
        ..addAll(EscPosCommands.boldOff);
      if (bill.cancelReason.trim().isNotEmpty) {
        bytes.addAll(_wrapAndEncode('Reason: ${bill.cancelReason.trim()}'));
      }
      bytes.addAll(EscPosCommands.alignLeft);
    }

    bytes
      ..addAll(_line(_divider))
      ..addAll(EscPosCommands.boldOn)
      ..addAll(_twoCol('Item', 'Amount'))
      ..addAll(EscPosCommands.boldOff)
      ..addAll(_line(_divider));

    for (final item in bill.items) {
      bytes.addAll(_wrapAndEncode(item.name.trim()));
      final qtyRate = '  ${item.formattedQty} x ${_fmtMoney(item.unitPrice)}';
      final lineTotal = _fmtMoney(item.lineTotal);
      bytes.addAll(_twoCol(qtyRate, lineTotal));
      if (item.itemDiscountAmount > 0.001) {
        bytes.addAll(
          _twoCol('  Discount', '-${_fmtMoney(item.itemDiscountAmount)}'),
        );
      }
    }

    bytes
      ..addAll(_line(_divider))
      ..addAll(_twoCol('Subtotal', _fmtMoney(bill.subtotal)));

    if (bill.totalDiscount > 0.001) {
      bytes.addAll(_twoCol('Discount', '-${_fmtMoney(bill.totalDiscount)}'));
    }

    bytes
      ..addAll(EscPosCommands.boldOn)
      ..addAll(_twoCol('TOTAL', _fmtMoney(bill.total)))
      ..addAll(EscPosCommands.boldOff)
      ..addAll(_line(_divider))
      ..addAll(_twoCol('Payment', bill.paymentMode.label));

    if (bill.cashAmount > 0.001) {
      bytes.addAll(_twoCol('  Cash', _fmtMoney(bill.cashAmount)));
    }
    if (bill.upiAmount > 0.001) {
      final tag = bill.upiConfirmed ? ' (OK)' : '';
      bytes.addAll(_twoCol('  UPI$tag', _fmtMoney(bill.upiAmount)));
    }
    if (bill.udhaarAmount > 0.001) {
      bytes.addAll(_twoCol('  Udhaar due', _fmtMoney(bill.udhaarAmount)));
    }
    if (bill.storeUpiId.trim().isNotEmpty) {
      bytes.addAll(_wrapAndEncode('UPI: ${bill.storeUpiId.trim()}'));
    }

    final footer = bill.receiptFooter.trim().isEmpty
        ? 'Thank you for shopping with us!'
        : bill.receiptFooter.trim();

    bytes
      ..addAll(_line(_divider))
      ..addAll(EscPosCommands.alignCenter)
      ..addAll(_wrapAndEncode(footer))
      ..addAll(EscPosCommands.lineFeed)
      ..addAll(EscPosCommands.lineFeed)
      ..addAll(EscPosCommands.lineFeed)
      ..addAll(EscPosCommands.lineFeed);

    return bytes;
  }

  List<int> buildTestReceipt(String storeName) {
    final name = storeName.trim().isEmpty ? 'VayparPro' : storeName.trim();
    return <int>[
      ...EscPosCommands.init,
      ...EscPosCommands.alignCenter,
      ...EscPosCommands.boldOn,
      ...EscPosCommands.textDouble,
      ..._wrapAndEncode(name, width: lineWidth ~/ 2),
      ...EscPosCommands.textNormal,
      ...EscPosCommands.boldOff,
      ..._line(_divider),
      ..._line('Thermal Printer Test'),
      ..._line('Connection OK'),
      ..._line(_formatDate(DateTime.now())),
      ..._line(_divider),
      ..._line('Sample: 1 pcs x Rs.100'),
      ..._line('Rs. formatting verified'),
      ...EscPosCommands.lineFeed,
      ...EscPosCommands.lineFeed,
      ...EscPosCommands.lineFeed,
      ...EscPosCommands.lineFeed,
    ];
  }

  /// Sanitizes Unicode text to safe printable ASCII for thermal printers.
  static String sanitize(String input) {
    final replaced = input
        .replaceAll('₹', 'Rs.')
        .replaceAll('×', 'x')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('•', '*');

    final out = StringBuffer();
    for (final rune in replaced.runes) {
      if (rune >= 0x20 && rune <= 0x7E) {
        out.writeCharCode(rune);
      } else if (rune == 0x09) {
        out.write(' ');
      }
    }
    return out.toString();
  }

  String _fmtMoney(double amount) {
    return sanitize(Product.formatRupees(amount));
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = (dt.year % 100).toString().padLeft(2, '0');
    final h = (dt.hour % 12 == 0 ? 12 : dt.hour % 12).toString();
    final min = dt.minute.toString().padLeft(2, '0');
    final ap = dt.hour < 12 ? 'AM' : 'PM';
    return '$d/$m/$y $h:$min$ap';
  }

  List<int> _line(String text) {
    return [...ascii.encode(sanitize(text)), ...EscPosCommands.lineFeed];
  }

  List<int> _twoCol(String left, String right) {
    final l = sanitize(left);
    final r = sanitize(right);
    const minGap = 1;
    final availableForLeft = lineWidth - r.length - minGap;
    if (availableForLeft <= 0) {
      return _line('$l $r');
    }
    final trimmedLeft = l.length > availableForLeft
        ? l.substring(0, availableForLeft)
        : l;
    final spaces = lineWidth - trimmedLeft.length - r.length;
    return _line('$trimmedLeft${' ' * spaces}$r');
  }

  List<int> _wrapAndEncode(String text, {int? width}) {
    final maxW = width ?? lineWidth;
    final clean = sanitize(text);
    if (clean.isEmpty) return [];

    final bytes = <int>[];
    final words = clean.split(RegExp(r'\s+'));
    var current = '';

    for (final word in words) {
      if (word.isEmpty) continue;
      if (current.isEmpty) {
        if (word.length <= maxW) {
          current = word;
        } else {
          for (var i = 0; i < word.length; i += maxW) {
            final end = (i + maxW < word.length) ? i + maxW : word.length;
            bytes.addAll(_line(word.substring(i, end)));
          }
        }
      } else if (current.length + 1 + word.length <= maxW) {
        current = '$current $word';
      } else {
        bytes.addAll(_line(current));
        if (word.length <= maxW) {
          current = word;
        } else {
          current = '';
          for (var i = 0; i < word.length; i += maxW) {
            final end = (i + maxW < word.length) ? i + maxW : word.length;
            bytes.addAll(_line(word.substring(i, end)));
          }
        }
      }
    }
    if (current.isNotEmpty) {
      bytes.addAll(_line(current));
    }
    return bytes;
  }
}
