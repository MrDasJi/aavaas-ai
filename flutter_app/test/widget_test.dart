import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:aavaas_ai/data/catalog_100.dart';
import 'package:aavaas_ai/engines/cost_engine.dart';
import 'package:aavaas_ai/engines/engineering_engine.dart';
import 'package:aavaas_ai/engines/export_engine.dart';
import 'package:aavaas_ai/engines/naksha_engine.dart';
import 'package:aavaas_ai/engines/wall_math.dart';
import 'package:aavaas_ai/main.dart';
import 'package:aavaas_ai/models/house_models.dart';

void main() {
  testWidgets('Aavaas AI v4.1 app boots cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const AavaasAiApp());
    expect(find.text('Aavaas AI v4.1'), findsOneWidget);
  });

  test('100-design catalog contains 50 x 15x30 and 50 x 21x30 plans', () {
    final catalog = buildCatalog100();
    expect(catalog.length, 100);
    expect(catalog.where((c) => c.sizeTag == '15x30').length, 50);
    expect(catalog.where((c) => c.sizeTag == '21x30').length, 50);
  });

  test('Exact 21ft 3-wall brick+plaster deduction math matches civil spec', () {
    final wd = computeExactWallDeduction(
      plotWidthFt: 21,
      plotLengthFt: 30,
      outerWallIn: 4.5,
      innerWallIn: 4.5,
      plasterPerSideIn: 0.75,
      verticalPartitions: 1,
    );
    expect(wd.wallCountX, 3);
    expect(wd.outerFinishedIn, 6.0);
    expect(wd.innerFinishedIn, 6.0);
    expect(wd.totalWallWidthIn, 18.0);
    expect(wd.netClearWidthIn, 234.0);
    expect(fmtInchesToFtIn(wd.netClearWidthIn), "19'-6\"");
  });

  test('ZERO car parking, bike porch, or shop on any upper floor across plot sizes', () {
    for (final sz in const [(12.0, 18.0), (15.0, 30.0), (21.0, 30.0), (30.0, 45.0)]) {
      final b = HouseBrief(width: sz.$1, length: sz.$2, floors: 3, washroomMode: 'separate');
      b.extras['parking'] = true;
      b.extras['bikeParking'] = true;
      b.extras['shop'] = true;
      for (final plan in generateAllVariants(b)) {
        for (var fi = 1; fi < plan.floors.length; fi++) {
          final bad = plan.floors[fi].rooms.where((r) => ['parking', 'bike', 'shop'].contains(r.type)).toList();
          expect(bad, isEmpty, reason: 'Found $bad on floor $fi of ${sz.$1}x${sz.$2}');
        }
      }
    }
  });

  test('buildVariantsFromCustom strips upper-floor parking/shop and returns 3 variants', () {
    final b = HouseBrief(width: 21, length: 30, floors: 2);
    final customFloors = <List<RoomRect>>[
      [
        RoomRect(id: 'gf_p', type: 'parking', x: 0.5, y: 15, w: 9.75, h: 14, floor: 0, doorWall: 'none', winWalls: []),
        RoomRect(id: 'gf_s', type: 'shop', x: 10.75, y: 20, w: 9.75, h: 9.5, floor: 0, doorWall: 'bottom', winWalls: []),
      ],
      [
        RoomRect(id: 'ff_p', type: 'parking', x: 0.5, y: 15, w: 9.75, h: 14, floor: 1, doorWall: 'none', winWalls: []),
        RoomRect(id: 'ff_s', type: 'shop', x: 10.75, y: 20, w: 9.75, h: 9.5, floor: 1, doorWall: 'bottom', winWalls: []),
      ],
    ];
    final out = buildVariantsFromCustom(b, customFloors);
    expect(out.length, 3);
    expect(out.first.labelKey, 'My Custom');
    final ffBad = out.first.floors[1].rooms.where((r) => ['parking', 'bike', 'shop'].contains(r.type)).toList();
    expect(ffBad, isEmpty);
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

  test('PDF payload JSON contains all floors and wall+plaster engineering summary', () {
    final plan = generateAllVariants(HouseBrief(width: 21, length: 30, floors: 2)).first;
    final decoded = jsonDecode(buildPdfPayloadJson(plan, 'en')) as Map<String, dynamic>;
    expect((decoded['floors'] as List).length, 2);
    expect((decoded['summaryLines'] as List).length, greaterThan(12));
    expect(decoded['dedSummary'].toString(), contains("19'-6\""));
  });

  test('SVG blueprint vector export generates valid ground and upper floor drawings', () {
    final plan = generateAllVariants(HouseBrief(width: 21, length: 30, floors: 2)).first;
    final svg0 = generateBlueprintSvg(plan, 0, 'en');
    final svg1 = generateBlueprintSvg(plan, 1, 'en');
    expect(svg0, contains('<svg'));
    expect(svg0, contains('FT ROAD'));
    expect(svg1, contains('UPPER FLOOR OVERHANG'));
    expect(svg1, contains('ARD CORP'));
  });

  test('BOQ CSV export includes itemized rows and contract comparisons', () {
    final plan = generateAllVariants(HouseBrief(width: 21, length: 30, floors: 2)).first;
    final csv = generateBoqCsv(plan);
    expect(csv, contains('Item,Quantity,Unit Rate,Amount (INR)'));
    expect(csv, contains('GRAND TOTAL (Turnkey)'));
    expect(csv, contains('Labour-Only Est.'));
    expect(csv, contains('Self-Managed Est.'));
  });
}
