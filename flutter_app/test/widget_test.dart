import 'package:flutter_test/flutter_test.dart';
import 'package:aavaas_ai/main.dart';

void main() {
  testWidgets('Aavaas AI app boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const AavaasAiApp());
    expect(find.text('Aavaas AI'), findsWidgets);
  });
}
