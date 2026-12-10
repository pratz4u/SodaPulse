import 'package:flutter_test/flutter_test.dart';
import 'package:smart_soda_dispenser/main.dart';

void main() {
  testWidgets('SodaPulse opens on the dispenser splash screen', (tester) async {
    await tester.pumpWidget(const SmartSodaApp());

    expect(find.text('Touch to start'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
