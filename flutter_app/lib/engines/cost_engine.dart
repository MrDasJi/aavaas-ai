import 'dart:math';
import '../data/india_data.dart';
import '../models/house_models.dart';

String formatInr(double amount) {
  final n = amount.round();
  if (n >= 10000000) return '₹${(n / 10000000).toStringAsFixed(2)} Cr';
  if (n >= 100000) return '₹${(n / 100000).toStringAsFixed(2)} L';
  return formatInrExact(amount);
}

String formatInrExact(double amount) {
  final s = amount.round().toString();
  if (s.length <= 3) return '₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final buf = <String>[];
  while (rest.length > 2) {
    buf.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) buf.insert(0, rest);
  return '₹${buf.join(',')},$last3';
}

CostEstimate computeCost(int builtUpArea, HouseBrief brief) {
  final city = kCityRates2026[brief.city] ?? kCityRates2026['delhi']!;
  final grade = kQualitySpecs[brief.quality] ?? kQualitySpecs['standard']!;
  final floors = brief.floors.clamp(1, 4);
  final useAac = brief.masonry == 'aac';

  final structMult = floors == 1 ? 1.0 : (floors == 2 ? 1.04 : (floors == 3 ? 1.08 : 1.13));
  final area = max(300, builtUpArea);
  final civilRate = (city.rateFor(brief.quality) * structMult).round();
  var civilBase = (area * civilRate).toDouble();
  final aacSavings = (area * 38).toDouble();
  if (useAac) civilBase = max(area * 1100.0, civilBase - aacSavings);

  final liftCost = brief.extras['lift'] == true ? (floors >= 3 ? 980000.0 : 720000.0) : 0.0;
  final solarCost = brief.extras['solar'] == true ? 245000.0 : 0.0;
  final addOns = liftCost + solarCost;

  final plasterFactor = (brief.plasterSideIn / 0.75).clamp(0.4, 1.6);
  final cementBags = (area * 0.43 * (useAac ? 0.90 : 1.0) * (1 + (floors - 1) * 0.04) * (0.88 + 0.12 * plasterFactor)).round();
  final steelKg = (area * 3.9 * (useAac ? 0.93 : 1.0) * (1 + (floors - 1) * 0.06)).round();
  final sandCft = (area * 1.45 * (useAac ? 0.85 : 1.0) * (0.85 + 0.15 * plasterFactor)).round();
  final aggCft = (area * 1.35 * (1 + (floors - 1) * 0.03)).round();
  final brickCount = (area * 8.5).round();
  final aacCount = (area * 1.15).round();
  final tilesSqFt = (area * 1.28).round();
  final paintL = (area * 0.19).round();

  final boq = <BoqItem>[
    BoqItem(key: 'cement', qty: '$cementBags bags', rate: '₹${city.cementBag}/bag', amount: (cementBags * city.cementBag).toDouble()),
    BoqItem(key: 'steel', qty: '${(steelKg / 1000).toStringAsFixed(2)} MT', rate: '₹${city.steelKg}/kg', amount: (steelKg * city.steelKg).toDouble()),
    BoqItem(key: 'sand', qty: '$sandCft cft', rate: '₹${city.sandCft}/cft', amount: (sandCft * city.sandCft).toDouble()),
    BoqItem(key: 'aggregate', qty: '$aggCft cft', rate: '₹${city.aggCft}/cft', amount: (aggCft * city.aggCft).toDouble()),
    BoqItem(
      key: useAac ? 'aac' : 'bricks',
      qty: '${useAac ? aacCount : brickCount} nos',
      rate: '₹${useAac ? city.aacBlock : city.brick}/unit',
      amount: useAac ? aacCount * city.aacBlock : brickCount * city.brick,
    ),
    BoqItem(key: 'tiles', qty: '$tilesSqFt sq ft', rate: '₹${grade.tileRate}/sf', amount: (tilesSqFt * grade.tileRate).toDouble()),
    BoqItem(key: 'paint', qty: '$paintL L', rate: '2-coat + primer', amount: (area * grade.paintRate).toDouble()),
    BoqItem(key: 'electrical', qty: '${(area / 22).round()} pts', rate: '${(grade.elecPct * 100).round()}%', amount: civilBase * grade.elecPct),
    BoqItem(key: 'plumbing', qty: '${floors * 2 + 1} lines', rate: '${(grade.plumbPct * 100).round()}%', amount: civilBase * grade.plumbPct),
    BoqItem(key: 'doors', qty: '${max(8, (area / 120).round())} frames', rate: '${(grade.doorsPct * 100).round()}%', amount: civilBase * grade.doorsPct),
  ];

  final matSum = boq.fold<double>(0, (s, r) => s + r.amount);
  final labourAmt = max(civilBase * 0.27, civilBase - matSum);
  boq.add(BoqItem(key: 'labour', qty: '$area sq ft', rate: '₹${(labourAmt / area).round()}/sf', amount: labourAmt));

  final rawTotal = matSum + labourAmt;
  final extrasBuffer = brief.includeExtras ? (rawTotal + addOns) * 0.18 : 0.0;
  final grandTotal = rawTotal + addOns + extrasBuffer;

  final totalMonths = max(6, (5.5 + floors * 2.6 + area / 1100.0).round());
  final phases = kPhases
      .map((p) => PhaseEstimate(
            id: p.id,
            pct: p.pct,
            amount: grandTotal * p.pct,
            weeks: max(2, (totalMonths * 4.3 * p.weeksShare).round()),
          ))
      .toList();

  return CostEstimate(
    cityName: city.name,
    gradeSummary: grade.summary,
    area: area,
    ratePerSqFt: (grandTotal / area).round(),
    materialsAmt: matSum,
    labourAmt: labourAmt,
    addOnsCost: addOns,
    extrasBuffer: extrasBuffer,
    grandTotal: grandTotal,
    bandLow: grandTotal * 0.93,
    bandHigh: grandTotal * 1.08,
    boq: boq,
    phases: phases,
    totalMonths: totalMonths,
    turnkey: grandTotal,
    labourOnly: grandTotal * 0.89,
    selfManaged: grandTotal * 0.83,
    aacSavings: aacSavings,
    masonryType: useAac ? 'aac' : 'brick',
  );
}

({double emi, double totalInterest, double totalPayable}) computeEmi(
  double principal,
  double annualRatePct,
  int tenureYears,
) {
  final r = annualRatePct / 12.0 / 100.0;
  final n = max(1, tenureYears * 12);
  if (principal <= 0) return (emi: 0, totalInterest: 0, totalPayable: 0);
  if (r == 0) return (emi: principal / n, totalInterest: 0, totalPayable: principal);
  final f = pow(1 + r, n).toDouble();
  final emi = (principal * r * f) / (f - 1);
  final total = emi * n;
  return (emi: emi, totalInterest: total - principal, totalPayable: total);
}
