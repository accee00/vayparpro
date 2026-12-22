import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/theme/app_theme.dart';
import 'package:vayparpro/features/store_setup/domain/models/store_profile.dart';
import 'package:vayparpro/features/store_setup/presentation/screens/store_settings_screen.dart';
import 'package:vayparpro/features/store_setup/presentation/screens/store_setup_screen.dart';

Widget _wrap(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: child,
  );
}

void main() {
  testWidgets('3-step store setup validates and completes on phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    StoreProfile? saved;
    await tester.pumpWidget(
      _wrap(StoreSetupScreen(onComplete: (p) => saved = p)),
    );

    expect(find.text('Your shop'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Enter your store name'), findsOneWidget);

    final shopFields = find.byType(TextFormField);
    await tester.enterText(shopFields.at(0), 'Sharma General Store');
    await tester.enterText(shopFields.at(1), '9876543210');
    await tester.enterText(shopFields.at(2), '12 Main Market, Jaipur');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Accept UPI'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextFormField).at(0), 'sharmastore@upi');
    await tester.pump();
    expect(find.text('UPI QR READY'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Ready to bill'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsWidgets);
    expect(find.text('sharmastore@upi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Start billing'));
    await tester.pump();
    expect(saved?.storeName, 'Sharma General Store');
    expect(saved?.upiId, 'sharmastore@upi');
  });

  testWidgets('3-step store setup renders cleanly on tablet in dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024 * 2, 768 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrap(const StoreSetupScreen(), theme: AppTheme.darkTheme),
    );

    expect(find.text('Your shop'), findsOneWidget);
    expect(find.text('LIVE PREVIEW'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile-style store settings edits via bottom sheets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    StoreProfile? saved;
    await tester.pumpWidget(
      _wrap(
        StoreSettingsScreen(
          initialProfile: const StoreProfile(
            storeName: 'Sharma General Store',
            phone: '9876543210',
            address: '12 Main Market, Jaipur',
          ),
          onSave: (p) => saved = p,
        ),
      ),
    );

    expect(find.text('Store settings'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Ready to bill'), findsOneWidget);

    await tester.ensureVisible(find.text('UPI ID (VPA)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPI ID (VPA)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'sharma@upi');
    await tester.tap(find.text('Save UPI details'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save changes'));
    await tester.pump();
    expect(saved?.upiId, 'sharma@upi');
    expect(tester.takeException(), isNull);
  });
}
