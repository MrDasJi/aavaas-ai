import 'dart:convert';
import 'dart:math';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../painters/naksha_painter.dart';
import 'cost_engine.dart';
import 'engineering_engine.dart';
import 'wall_math.dart';

/// Builds a compact JSON payload consumed by Android's native `PdfDocument` +
/// `PrintManager` adapter (`MainActivity.kt`), requiring zero external plugins.
String buildPdfPayloadJson(HousePlan plan, String lang) {
  final b = plan.brief;
  final gfRooms = plan.floors.first.rooms;
  final vParts = (b.width >= 15 || gfRooms.any((r) => r.type == 'shop')) ? 1 : 0;
  final wd = computeExactWallDeduction(
    plotWidthFt: b.width,
    plotLengthFt: b.length,
    outerWallIn: b.outerWallIn,
    innerWallIn: b.innerWallIn,
    plasterPerSideIn: b.plasterSideIn,
    verticalPartitions: vParts,
  );
  final wall = computeWallBrickReport(plan);
  final sub = computeSubstructure(plan);
  final est = computeCost(plan.totalBuiltUp, b);
  final dw = buildDoorWindowSchedule(plan);

  final titleBase = b.customName.trim().isNotEmpty
      ? b.customName.trim()
      : 'AavaasAI_${b.width.toInt()}x${b.length.toInt()}_${b.facing}';

  final floorsJson = plan.floors.map((fl) {
    return {
      'floorIdx': fl.floorIdx,
      'label': fl.floorIdx == 0 ? 'GROUND FLOOR PLAN' : (fl.floorIdx == 1 ? 'FIRST FLOOR PLAN' : 'FLOOR ${fl.floorIdx} PLAN'),
      'bx': fl.bx,
      'by': fl.by,
      'bw': fl.bw,
      'bh': fl.bh,
      'rooms': fl.rooms.map((r) {
        return {
          'type': r.type,
          'label': (r.labelOverride ?? trRoom(lang, r.type)).toUpperCase(),
          'dim': '${formatDimFt(r.w, b.unit)} x ${formatDimFt(r.h, b.unit)}',
          'area': '${r.area} sf',
          'x': r.x,
          'y': r.y,
          'w': r.w,
          'h': r.h,
          'doorWall': r.doorWall,
          'winWalls': r.winWalls,
          'isMain': r.isMainEntrance,
        };
      }).toList(),
    };
  }).toList();

  final summaryLines = <String>[
    'PROJECT: ${b.customName.trim().isNotEmpty ? b.customName.trim() : "Aavaas AI Home Plan"}  |  BRAND: ARD Corp  |  v4.1.0 PRO',
    'PLOT: ${b.width.toInt()} ft x ${b.length.toInt()} ft (${plan.plotArea} sq ft)  |  FACING: ${b.facing}  |  ROAD: ${b.roadWidthFt.toInt()} ft',
    'CONFIG: ${b.bhk} BHK  |  FLOORS: ${plan.floors.length == 1 ? "Ground" : "G+${plan.floors.length - 1}"}  |  WASHROOM: ${b.washroomMode.toUpperCase()}',
    'BUILT-UP: ${plan.totalBuiltUp} sq ft  |  VASTU SCORE: ${plan.vastuScore}/100  |  NBC: ${plan.nbcPass}/${plan.nbcTotal}',
    '--- EXACT WALL + PLASTER DEDUCTION ---',
    wd.summaryLine,
    'Outer Wall: ${b.outerWallIn}" + ${(b.plasterSideIn * 2).toStringAsFixed(1)}" pl = ${wd.outerFinishedIn.toStringAsFixed(1)}" fin.  |  Inner: ${wd.innerFinishedIn.toStringAsFixed(1)}" fin.',
    'Clear Carpet: ${fmtInchesToFtIn(wd.netClearWidthIn)} x ${fmtInchesToFtIn(wd.netClearLengthIn)}  (${wd.netCarpetSqFt.round()} sf, ${wd.efficiencyPct}% efficiency)',
    '--- BRICKS, PLASTER & FOUNDATION ---',
    'Unit: ${b.brickLenMm.toInt()}x${b.brickWidMm.toInt()}x${b.brickHgtMm.toInt()} mm  |  Bricks (+6%): ${wall.totalBricks} nos  |  Courses/flr: ${wall.coursesCount}',
    'Mortar + Plaster: ${wall.cementBagsMortar} cement bags  |  ${wall.sandCftMortar} cft sand  |  Paint: ${wall.paintLitres} L',
    'RCC Footings: ${sub.footingCount} nos (${sub.footingSizeFt}, depth ${sub.footingDepthFt.toStringAsFixed(1)} ft)  |  Cols: ${sub.columnSizeStr} (${sub.columnRebarStr})',
    'Underground Sump: ${sub.sumpCapacityL} L  |  Septic Tank: ${sub.septicSizeStr}  |  Slab: ${sub.slabThicknessIn}" M20',
    '--- DOOR & WINDOW SCHEDULE ---',
    ...dw.map((d) => '${d.code}: ${d.label} (${d.sizeFt})  x${d.qty}  |  Sill: ${d.sillFt}  |  ${d.material}'),
    '--- 2026 INDIA COST & BOQ (${est.cityName.toUpperCase()}) ---',
    'Total Estimate: ${formatInrExact(est.grandTotal)} (Range: ${formatInr(est.bandLow)} - ${formatInr(est.bandHigh)})  |  Rate: Rs.${est.ratePerSqFt}/sf',
    'Turnkey: ${formatInr(est.turnkey)}  |  Labour-Only: ${formatInr(est.labourOnly)}  |  Self-Managed: ${formatInr(est.selfManaged)}',
    ...est.boq.map((item) => '${trMat(item.key)}: ${item.qty} @ ${item.rate}  =  ${formatInrExact(item.amount)}'),
  ];

  return jsonEncode({
    'title': titleBase,
    'plotW': b.width,
    'plotL': b.length,
    'facing': b.facing,
    'roadW': b.roadWidthFt,
    'outerFinIn': wd.outerFinishedIn,
    'innerFinIn': wd.innerFinishedIn,
    'dedSummary': 'WALLS ${wd.outerFinishedIn.toStringAsFixed(1)}" FIN. (-${wd.totalWallWidthIn.toStringAsFixed(0)}" / ${wd.wallCountX}W) | CLEAR ${fmtInchesToFtIn(wd.netClearWidthIn)}',
    'floors': floorsJson,
    'summaryLines': summaryLines,
  });
}

/// Generates a clean standalone SVG vector blueprint for any floor.
String generateBlueprintSvg(HousePlan plan, int floorIdx, String lang) {
  final fl = plan.floors[floorIdx.clamp(0, plan.floors.length - 1)];
  final b = plan.brief;
  final vParts = (b.width >= 15 || fl.rooms.any((r) => r.type == 'shop')) ? 1 : 0;
  final wd = computeExactWallDeduction(
    plotWidthFt: b.width,
    plotLengthFt: b.length,
    outerWallIn: b.outerWallIn,
    innerWallIn: b.innerWallIn,
    plasterPerSideIn: b.plasterSideIn,
    verticalPartitions: vParts,
  );

  const scale = 22.0;
  const padX = 72.0;
  const padTop = 92.0;
  const padBot = 86.0;
  final svgW = max(560.0, b.width * scale + padX * 2);
  final svgH = max(620.0, b.length * scale + padTop + padBot);
  final ox = (svgW - b.width * scale) / 2;
  final oy = padTop;

  String esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;').replaceAll('"', '&quot;');

  final fillMap = <String, String>{
    'master': '#F3E4CC', 'bedroom': '#F3E4CC', 'guest': '#F3E4CC',
    'bath': '#D6ECF6', 'wc': '#D6ECF6', 'parking': '#D8D4CC', 'bike': '#E2DFD7',
    'balcony': '#E0F2FE', 'garden': '#D4ECCC', 'ots': '#F4F7F8', 'stair': '#E8E4DC',
  };

  final sb = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${svgW.toInt()} ${svgH.toInt()}" width="${svgW.toInt()}" height="${svgH.toInt()}" font-family="Arial, sans-serif">')
    ..writeln('<rect x="0" y="0" width="${svgW.toInt()}" height="${svgH.toInt()}" fill="#FAF8F3"/>')
    ..writeln('<rect x="10" y="10" width="${svgW.toInt() - 20}" height="${svgH.toInt() - 20}" fill="none" stroke="#334155" stroke-width="1.5"/>')
    ..writeln('<text x="${svgW / 2}" y="38" text-anchor="middle" font-size="16" font-weight="bold" fill="#1E293B">AAVAAS AI v4.1 · ${floorIdx == 0 ? "GROUND FLOOR PLAN" : "FLOOR $floorIdx PLAN"}</text>')
    ..writeln('<text x="${svgW / 2}" y="58" text-anchor="middle" font-size="11" fill="#475569">${esc(wd.summaryLine)} | FACING: ${esc(b.facing)}</text>');

  for (final r in fl.rooms) {
    final rx = ox + r.x * scale;
    final ry = oy + r.y * scale;
    final rw = r.w * scale;
    final rh = r.h * scale;
    final fill = fillMap[r.type] ?? '#F7F2E8';
    final name = esc((r.labelOverride ?? trRoom(lang, r.type)).toUpperCase());
    final dims = esc('${formatDimFt(r.w, b.unit)} x ${formatDimFt(r.h, b.unit)}');
    sb.writeln('<rect x="${rx.toStringAsFixed(1)}" y="${ry.toStringAsFixed(1)}" width="${rw.toStringAsFixed(1)}" height="${rh.toStringAsFixed(1)}" fill="$fill" stroke="#334155" stroke-width="2.4"/>');
    if (r.type == 'ots') {
      sb.writeln('<line x1="${rx.toStringAsFixed(1)}" y1="${ry.toStringAsFixed(1)}" x2="${(rx + rw).toStringAsFixed(1)}" y2="${(ry + rh).toStringAsFixed(1)}" stroke="#64748B" stroke-width="1"/>');
      sb.writeln('<line x1="${(rx + rw).toStringAsFixed(1)}" y1="${ry.toStringAsFixed(1)}" x2="${rx.toStringAsFixed(1)}" y2="${(ry + rh).toStringAsFixed(1)}" stroke="#64748B" stroke-width="1"/>');
    }
    if (floorIdx > 0 && r.type == 'stair') {
      sb.writeln('<rect x="${(rx + 3).toStringAsFixed(1)}" y="${(ry + 3).toStringAsFixed(1)}" width="${max(2, rw - 6).toStringAsFixed(1)}" height="${max(2, rh - 6).toStringAsFixed(1)}" fill="none" stroke="#DC2626" stroke-dasharray="5,4" stroke-width="1.4"/>');
    }
    sb.writeln('<text x="${(rx + rw / 2).toStringAsFixed(1)}" y="${(ry + rh / 2 - 4).toStringAsFixed(1)}" text-anchor="middle" font-size="10" font-weight="bold" fill="#1E293B">$name</text>');
    sb.writeln('<text x="${(rx + rw / 2).toStringAsFixed(1)}" y="${(ry + rh / 2 + 10).toStringAsFixed(1)}" text-anchor="middle" font-size="9" fill="#475569">$dims (${r.area} sf)</text>');
  }

  final outPx = max(6.0, b.finishedOuterWallFt * scale);
  sb.writeln('<rect x="${ox.toStringAsFixed(1)}" y="${oy.toStringAsFixed(1)}" width="${(b.width * scale).toStringAsFixed(1)}" height="${(b.length * scale).toStringAsFixed(1)}" fill="none" stroke="#1E293B" stroke-width="${outPx.toStringAsFixed(1)}"/>');

  final footLabel = floorIdx == 0
      ? '${esc(b.facing)} - ${b.roadWidthFt.toInt()} FT ROAD'
      : 'UPPER FLOOR OVERHANG / BALCONY (NO GROUND PARKING OR SHOP)';
  sb.writeln('<rect x="${ox.toStringAsFixed(1)}" y="${(oy + b.length * scale + 12).toStringAsFixed(1)}" width="${(b.width * scale).toStringAsFixed(1)}" height="28" fill="${floorIdx == 0 ? "#475569" : "#E0F2FE"}" stroke="#334155" stroke-width="1"/>');
  sb.writeln('<text x="${svgW / 2}" y="${(oy + b.length * scale + 30).toStringAsFixed(1)}" text-anchor="middle" font-size="11" font-weight="bold" fill="${floorIdx == 0 ? "#FFFFFF" : "#0369A1"}">$footLabel</text>');
  sb.writeln('<text x="${svgW - 24}" y="${svgH - 22}" text-anchor="end" font-size="10" font-weight="bold" fill="#0F766E">AAVAAS AI v4.1 · DEVELOPED BY ARD CORP</text>');
  sb.writeln('</svg>');
  return sb.toString();
}

/// Generates a spreadsheet-ready CSV Bill of Quantities for contractors.
String generateBoqCsv(HousePlan plan) {
  final est = computeCost(plan.totalBuiltUp, plan.brief);
  final b = plan.brief;
  String q(String s) => '"${s.replaceAll('"', '""')}"';

  final sb = StringBuffer()
    ..writeln('Aavaas AI v4.1 PRO - 2026 Bill of Quantities (ARD Corp)')
    ..writeln('Project,${q(b.customName.isNotEmpty ? b.customName : "${b.width.toInt()}x${b.length.toInt()} ${b.bhk}BHK")}')
    ..writeln('City,${q(est.cityName)},Plot,${q("${b.width.toInt()}x${b.length.toInt()} ft")},Built-up,${est.area} sq ft')
    ..writeln('Wall Spec,${q("${b.outerWallIn}\"+${(b.plasterSideIn * 2).toStringAsFixed(1)}\" plaster = ${b.finishedOuterWallIn.toStringAsFixed(1)}\" fin.")}')
    ..writeln('')
    ..writeln('Item,Quantity,Unit Rate,Amount (INR)');

  for (final item in est.boq) {
    sb.writeln('${q(trMat(item.key))},${q(item.qty)},${q(item.rate)},${item.amount.round()}');
  }
  sb
    ..writeln('')
    ..writeln('Materials Total,,,${est.materialsAmt.round()}')
    ..writeln('Labour Total,,,${est.labourAmt.round()}')
    ..writeln('Add-ons,,,${est.addOnsCost.round()}')
    ..writeln('Approvals & Buffer (+18%),,,${est.extrasBuffer.round()}')
    ..writeln('GRAND TOTAL (Turnkey),,,${est.grandTotal.round()}')
    ..writeln('Labour-Only Est.,,,${est.labourOnly.round()}')
    ..writeln('Self-Managed Est.,,,${est.selfManaged.round()}');
  return sb.toString();
}
