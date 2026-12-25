/// Builds a standards-compliant NPCI `upi://pay` URI for dynamic bill QR
/// codes (with exact payable amount) or static store QR fallback.
Uri buildUpiPaymentUri({
  required String upiId,
  required String payeeName,
  double? amount,
  String? note,
}) {
  final params = <String, String>{
    'pa': upiId.trim(),
    'pn': payeeName.trim().isEmpty ? 'Store' : payeeName.trim(),
    'cu': 'INR',
  };

  if (amount != null && amount > 0) {
    params['am'] = amount.toStringAsFixed(2);
  }
  final cleanNote = note?.trim() ?? '';
  if (cleanNote.isNotEmpty) {
    params['tn'] = cleanNote;
  }

  return Uri(scheme: 'upi', host: 'pay', queryParameters: params);
}
