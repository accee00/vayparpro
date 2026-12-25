/// Controls what [BarcodeScannerScreen] does after detecting a barcode.
enum ScanMode {
  /// Default mode from the nav bar: matches the barcode against local stock
  /// and lets the user view/edit the product or create a new one if missing.
  lookup,

  /// Picker mode (e.g. from Add/Edit Product): immediately pops back with the
  /// scanned barcode string.
  pickBarcode,
}
