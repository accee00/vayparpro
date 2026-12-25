import 'package:flutter_test/flutter_test.dart';
import 'package:vayparpro/features/products/domain/entities/product.dart';
import 'package:vayparpro/features/scanner/domain/entities/scan_result.dart';
import 'package:vayparpro/features/scanner/presentation/bloc/scanner_bloc.dart';

void main() {
  const catalogue = <Product>[
    Product(
      id: 'p1',
      name: 'Parle-G Gold',
      barcodes: ['8901719116537', '112233'],
      sellingPrice: 10,
      stockQuantity: 15,
    ),
  ];

  group('ScannerBloc', () {
    test('pickBarcode immediately emits picked and locks duplicates', () async {
      final bloc = ScannerBloc(mode: ScanMode.pickBarcode);
      addTearDown(bloc.close);

      bloc.add(
        const BarcodeDetected(code: '8901719116537', catalogue: catalogue),
      );
      bloc.add(const BarcodeDetected(code: '999999', catalogue: catalogue));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ScannerStatus.picked);
      expect(bloc.state.lastCode, '8901719116537');
      expect(bloc.state.isLocked, isTrue);
    });

    test('lookup matches existing barcode case-insensitively', () async {
      final bloc = ScannerBloc(mode: ScanMode.lookup);
      addTearDown(bloc.close);

      bloc.add(const BarcodeDetected(code: ' 112233 ', catalogue: catalogue));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ScannerStatus.found);
      expect(bloc.state.matchedProduct?.id, 'p1');
      expect(bloc.state.lastCode, '112233');
    });

    test('lookup emits notFound and reset unlocks scanner cleanly', () async {
      final bloc = ScannerBloc(mode: ScanMode.lookup);
      addTearDown(bloc.close);

      bloc.add(
        const ManualBarcodeSubmitted(code: '00001111', catalogue: catalogue),
      );
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ScannerStatus.notFound);
      expect(bloc.state.matchedProduct, isNull);
      expect(bloc.state.lastCode, '00001111');

      bloc.add(const ScanResetRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.status, ScannerStatus.scanning);
      expect(bloc.state.lastCode, isNull);
      expect(bloc.state.isLocked, isFalse);
    });
  });
}
