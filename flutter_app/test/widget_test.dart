import 'package:flutter_test/flutter_test.dart';
import 'package:aavaas_ai/data/catalog_100.dart';
import 'package:aavaas_ai/engines/cost_engine.dart';
import 'package:aavaas_ai/engines/engineering_engine.dart';
import 'package:aavaas_ai/engines/naksha_engine.dart';
import 'package:aavaas_ai/main.dart';
import 'package:aavaas_ai/models/house_models.dart';

void main() {
  testWidgets('Aavaas AI v2 app boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const AavaasAiApp());
    expect(find.text('Aavaas AI v2'), findsOneWidget);
  });

  test('100-design catalog contains 50 x 15x30 and 50 x 21x30 plans', () {
    final catalog = buildCatalog100();
    expect(catalog.length, 100);
    expect(catalog.where((c) => c.sizeTag == '15x30').length, 50);
    expect(catalog.where((c) => c.sizeTag == '21x30').length, 50);
  });

  test('Custom 12x18 plot, engineering & Indian comma formatter work', () {
    final brief = HouseBrief(width: 12, length: 18, floors: 2, washroomMode: 'separate');
    brief.extras['shop'] = true;
    brief.extras['ots'] = true;
    final plan = generateAllVariants(brief).first;
    expect(plan.floors.length, 2);
    expect(plan.floors.first.rooms.isNotEmpty, true);
    final wall = computeWallBrickReport(plan);
    expect(wall.totalBricks, greaterThan(500));
    final sub = computeSubstructure(plan);
    expect(sub.footingCount, greaterThanOrEqualTo(4));
    expect(formatInr(74688), '₹74,688');
  });
}
