import 'dart:math';
import '../data/india_data.dart';
import '../models/house_models.dart';

// Exact engineering calculators for:
// 1. Brick & Wall Width/Length/Volume/Mortar/Courses/Plaster/Paint
// 2. Under-the-House Foundation / Footing / Plinth / Sump / Septic Tank
// 3. Door & Window Schedule
// 4. Staircase Riser/Tread Check
// 5. Solar & Electrical Load Sizing
// 6. Rainwater Harvesting Pit Sizing

WallBrickReport computeWallBrickReport(HousePlan plan) {
  final b = plan.brief;
  final city = kCityRates2026[b.city] ?? kCityRates2026['delhi']!;

  double outerLen = 0;
  double innerLen = 0;
  for (final fl in plan.floors) {
    outerLen += 2 * (fl.bw + fl.bh);
    // Estimate unique interior partition lengths from room perimeters
    final perimSum = fl.rooms.fold<double>(0, (s, r) => s + 2 * (r.w + r.h));
    innerLen += max(0, (perimSum - 2 * (fl.bw + fl.bh)) * 0.5);
  }
  // Add terrace parapet wall (3 ft high)
  final topFl = plan.floors.last;
  final parapetLen = 2 * (topFl.bw + topFl.bh);
  final h = b.ceilingHeightFt;

  final outerArea = outerLen * h + parapetLen * 3.0;
  final innerArea = innerLen * h;
  final grossArea = outerArea + innerArea;

  // Deduct ~18% openings (doors, windows, shop shutter, OTS)
  final netArea = grossArea * 0.82;
  final outerNetFt = (outerLen * h * 0.80) + parapetLen * 3.0;
  final innerNetFt = innerArea * 0.84;

  // Wall thicknesses in feet
  final tOutFt = b.outerWallIn / 12.0;
  final tInFt = b.innerWallIn / 12.0;
  final volCft = outerNetFt * tOutFt + innerNetFt * tInFt;

  // Brick/Block unit with 10mm mortar joint in feet
  final uL = (b.brickLenMm + 10) / 304.8;
  final uW = (b.brickWidMm + 10) / 304.8;
  final uH = (b.brickHgtMm + 10) / 304.8;
  final unitVolCft = max(0.02, uL * uW * uH);

  final rawBricks = (volCft / unitVolCft).round();
  final wastage = (rawBricks * 0.06).round();
  final totalBricks = rawBricks + wastage;

  // Dry mortar volume (~28% of brick masonry, ~12% of AAC thin-bed)
  final isAac = b.masonry == 'aac' || b.brickPreset.startsWith('aac');
  final wetMortarCft = volCft * (isAac ? 0.12 : 0.28);
  final dryMortarCft = wetMortarCft * 1.33;
  final mixParts = b.mortarRatio == '1:4' ? 5.0 : (b.mortarRatio == '1:5' ? 6.0 : 7.0);
  final cementCft = dryMortarCft / mixParts;
  final cementBags = max(1, (cementCft / 1.226).ceil());
  final sandCft = max(1, (dryMortarCft * (mixParts - 1) / mixParts).round());

  // Courses per floor
  final courses = ((h * 304.8) / (b.brickHgtMm + 10)).round();

  // Reference per sq ft thumb values
  final bPerSf9 = (0.75 / unitVolCft);
  final bPerSf4 = (0.375 / unitVolCft);

  final plasterArea = (netArea * 2).round();
  // Plaster volume scales directly with user's plasterSideIn (default 0.75"/side = ~18mm)!
  final plasterThickFt = (b.plasterSideIn / 12.0).clamp(0.0, 0.15);
  final plasterDryCft = plasterArea * plasterThickFt * 1.33;
  final plasterCementBags = (plasterDryCft / 5.0 / 1.226).ceil();
  final plasterSandCft = (plasterDryCft * 4.0 / 5.0).round();
  final totalCementBags = cementBags + plasterCementBags;
  final totalSandCft = sandCft + plasterSandCft;

  final unitPrice = isAac ? city.aacBlock : (b.brickPreset == 'fly_ash' ? city.brick * 0.88 : city.brick);
  final wallCost = totalBricks * unitPrice + totalCementBags * city.cementBag + totalSandCft * city.sandCft;

  final puttyKg = (plasterArea / 12).round();
  final paintL = (plasterArea / 95).round();

  return WallBrickReport(
    outerWallLenFt: outerLen,
    innerWallLenFt: innerLen,
    grossWallAreaSqFt: grossArea,
    netWallAreaSqFt: netArea,
    masonryVolCft: volCft,
    brickCount: rawBricks,
    wastageCount: wastage,
    totalBricks: totalBricks,
    cementBagsMortar: totalCementBags,
    sandCftMortar: totalSandCft,
    coursesCount: courses,
    bricksPerSqFt9In: bPerSf9,
    bricksPerSqFt4In: bPerSf4,
    estimatedWallCost: wallCost,
    plasterAreaSqFt: plasterArea,
    puttyKg: puttyKg,
    paintLitres: paintL,
  );
}

SubstructureReport computeSubstructure(HousePlan plan) {
  final b = plan.brief;
  final city = kCityRates2026[b.city] ?? kCityRates2026['delhi']!;
  final groundFl = plan.floors.first;
  final floors = plan.floors.length;

  final footingCount = groundFl.columns.length;
  final soilFactor = b.soilType == 'hard' ? 0.9 : (b.soilType == 'soft' ? 1.25 : (b.soilType == 'black_cotton' ? 1.4 : 1.0));
  final zoneFactor = b.seismicZone == 'V' ? 1.22 : (b.seismicZone == 'IV' ? 1.12 : (b.seismicZone == 'III' ? 1.0 : 0.94));

  final fSide = (3.5 + floors * 0.65) * soilFactor;
  final fDepth = max(4.0, b.footingDepthFt * (b.soilType == 'black_cotton' ? 1.25 : 1.0));
  final excVol = (footingCount * (fSide + 1.0) * (fSide + 1.0) * fDepth).round();
  final pccVol = (footingCount * (fSide + 0.5) * (fSide + 0.5) * 0.35).round();
  final rccFootVol = (footingCount * fSide * fSide * 1.4).round();
  final plinthLen = (2 * (groundFl.bw + groundFl.bh) + groundFl.rooms.length * 6.5).round();

  final colW = floors >= 3 ? 9 : 9;
  final colD = floors >= 3 ? 15 : (floors == 2 ? 12 : 9);
  final rebar = floors >= 3 ? '6–T16 Fe-550D + T8@6" ties' : (floors == 2 ? '4–T16 + 2–T12 Fe-550D' : '4–T12 Fe-550D + T8@7" ties');
  final slabIn = max(4.5, 4.5 + (groundFl.bw > 18 ? 0.5 : 0) + (floors >= 3 ? 0.5 : 0));

  // Underground water sump & septic tank sized for family occupants
  final occupants = max(4, b.bhk * 2 + 1);
  final sumpL = max(3500, occupants * 135 * 5); // 5 days backup storage
  final septicL = (5.0 + occupants * 0.3).toStringAsFixed(1);
  final septicSize = '$septicL × 3.5 × 5 ft';

  final subSteelKg = ((rccFootVol * 2.8 + plinthLen * 4.2 + footingCount * 42) * zoneFactor).round();
  final subCement = ((pccVol * 0.14 + rccFootVol * 0.24 + plinthLen * 0.42 + b.plinthHeightFt * footingCount * 0.8)).round();
  final gArea = (groundFl.bw * groundFl.bh).round();
  final subCost = excVol * 18.0 + subSteelKg * city.steelKg + subCement * city.cementBag + gArea * 115.0 + (sumpL * 6.5) + 45000.0;

  return SubstructureReport(
    footingCount: footingCount,
    footingSizeFt: '${fSide.toStringAsFixed(1)} × ${fSide.toStringAsFixed(1)} ft',
    footingDepthFt: fDepth,
    excavationCft: excVol,
    pccCft: pccVol,
    rccFootingCft: rccFootVol,
    plinthBeamLenFt: plinthLen,
    plinthHeightFt: b.plinthHeightFt,
    columnSizeStr: '$colW" × $colD"',
    columnRebarStr: rebar,
    slabThicknessIn: slabIn,
    sumpCapacityL: sumpL,
    septicSizeStr: septicSize,
    steelTotalKg: subSteelKg,
    cementTotalBags: subCement,
    antiTermiteSqFt: gArea,
    dpcSqFt: (plinthLen * (b.outerWallIn / 12.0)).round(),
    estimatedSubCost: subCost,
  );
}

List<DoorWindowEntry> buildDoorWindowSchedule(HousePlan plan) {
  final all = plan.floors.expand((f) => f.rooms).toList();
  final beds = all.where((r) => ['master', 'bedroom', 'guest', 'study', 'drawing'].contains(r.type)).length;
  final baths = all.where((r) => ['bath', 'wc'].contains(r.type)).length;
  final hasShop = all.any((r) => r.type == 'shop');
  final wins = all.fold<int>(0, (s, r) => s + r.winWalls.length);

  return [
    const DoorWindowEntry(code: 'MD', label: 'Main Entrance Door', sizeFt: "3'6\" × 7'0\"", qty: 1, sillFt: 'FFL', material: 'Teak Wood / Security'),
    if (hasShop) DoorWindowEntry(code: 'RS', label: 'Shop Rolling Shutter', sizeFt: "${plan.brief.shopWidthFt.toStringAsFixed(0)}'0\" × 8'0\"", qty: 1, sillFt: 'Road', material: 'GI Heavy Shutter'),
    DoorWindowEntry(code: 'D1', label: 'Bedroom / Room Door', sizeFt: "3'0\" × 7'0\"", qty: max(1, beds), sillFt: 'FFL', material: 'Flush / Laminate'),
    DoorWindowEntry(code: 'D2', label: 'Washroom / WC Door', sizeFt: "2'6\" × 6'6\"", qty: max(1, baths), sillFt: 'FFL', material: 'WPC / UPVC Waterproof'),
    DoorWindowEntry(code: 'W1', label: 'Room Window', sizeFt: "4'0\" × 4'6\"", qty: max(2, wins), sillFt: "2'6\"", material: 'UPVC / Aluminium Glass'),
    DoorWindowEntry(code: 'V1', label: 'Bath / Kitchen Ventilator', sizeFt: "2'0\" × 2'0\"", qty: max(2, baths + plan.floors.length), sillFt: "5'6\"", material: 'Exhaust + Frosted Glass'),
  ];
}

// Staircase engineering check
({int risers, double riserIn, double treadIn, double runFt}) computeStaircase(double floorHeightFt) {
  final totalIn = floorHeightFt * 12;
  final risers = (totalIn / 7.0).round().clamp(14, 22);
  final riserIn = totalIn / risers;
  const treadIn = 10.0;
  final runFt = (risers / 2 * treadIn) / 12.0; // dog-legged U-turn run
  return (risers: risers, riserIn: riserIn, treadIn: treadIn, runFt: runFt);
}

// Solar & Electrical Load estimator
({double solarKw, int dailyUnits, int annualSavingInr, double connLoadKw}) computePowerPlan(HousePlan plan) {
  final area = plan.totalBuiltUp;
  final connKw = (2.0 + plan.brief.bhk * 1.2 + (plan.floors.length - 1) * 1.5).clamp(2.0, 12.0);
  final solarKw = (area / 320).clamp(1.0, 8.0);
  final roundedSolar = (solarKw * 2).round() / 2.0;
  final dailyUnits = (roundedSolar * 4.2).round();
  final annualSaving = dailyUnits * 365 * 7;
  return (solarKw: roundedSolar, dailyUnits: dailyUnits, annualSavingInr: annualSaving, connLoadKw: connKw);
}

// Rainwater Harvesting sizing
({int pitLitres, String pitSizeFt, int roofRunoffL}) computeRainwater(HousePlan plan) {
  final roofSqFt = (plan.floors.first.bw * plan.floors.first.bh);
  final roofM2 = roofSqFt * 0.0929;
  final runoff = (roofM2 * 40 * 0.85).round(); // 40mm peak storm
  final pitL = max(1500, runoff);
  final size = pitL > 4000 ? '5 × 4 × 6 ft' : '4 × 3.5 × 5 ft';
  return (pitLitres: pitL, pitSizeFt: size, roofRunoffL: runoff);
}
