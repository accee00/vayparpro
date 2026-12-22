import 'package:flutter_test/flutter_test.dart';
import 'package:vayparpro/main.dart';

void main() {
  testWidgets('Onboarding screen loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('V'), findsWidgets);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });
}
