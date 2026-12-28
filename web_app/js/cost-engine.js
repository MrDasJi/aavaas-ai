// ==========================================================================
// Aavaas AI by ARD Corp — 2026 Construction Cost, BOQ & Loan EMI Engine
// Grounded in 2026 Indian city rates & IS 456 thumb rules.
// ==========================================================================

import { CITY_RATES_2026, QUALITY_GRADES, MATERIAL_THUMBRULES, CONSTRUCTION_PHASES } from './data.js';

export function formatINR(amount) {
  const n = Math.round(Number(amount) || 0);
  if (n >= 10000000) return `₹${(n / 10000000).toFixed(2)} Cr`;
  if (n >= 100000) return `₹${(n / 100000).toFixed(2)} L`;
  return `₹${n.toLocaleString('en-IN')}`;
}

export function formatINRExact(amount) {
  return `₹${Math.round(Number(amount) || 0).toLocaleString('en-IN')}`;
}

export function computeCostEstimate(builtUpArea, brief) {
  const city = CITY_RATES_2026[brief.city] || CITY_RATES_2026.delhi;
  const grade = QUALITY_GRADES[brief.quality] || QUALITY_GRADES.standard;
  const floors = Math.max(1, brief.floors || 1);
  const useAAC = (brief.masonry || 'aac') === 'aac';
  const extras = brief.extras || {};

  // Floor structural multiplier (multi-storey RCC needs stronger columns/footing)
  const floorStructMult = floors === 1 ? 1.0 : floors === 2 ? 1.04 : floors === 3 ? 1.08 : 1.13;
  const ratePerSqFt = Math.round(city[brief.quality || 'standard'] * floorStructMult);
  const area = Math.max(300, Math.round(builtUpArea || brief.width * brief.length * 0.72 * floors));

  // Core civil construction cost
  let civilBase = area * ratePerSqFt;

  // Masonry delta (AAC reduces dead load & mortar/plaster cost modestly)
  const aacSavings = useAAC ? Math.round(area * 38) : 0;
  civilBase = Math.max(area * 1100, civilBase - aacSavings);

  // Add-on amenity costs (realistic 2026 India allowances)
  const liftCost = extras.lift ? (floors >= 3 ? 980000 : 720000) : 0;
  const solarCost = extras.solar ? 245000 : 0;
  const addOnsCost = liftCost + solarCost;

  // Detailed Material BOQ Quantities
  const cementBags = Math.round(area * MATERIAL_THUMBRULES.cementBagsPerSqFt * (useAAC ? 0.90 : 1.0) * (1 + (floors - 1) * 0.04));
  const steelKg = Math.round(area * MATERIAL_THUMBRULES.steelKgPerSqFt * (useAAC ? 0.93 : 1.0) * (1 + (floors - 1) * 0.06));
  const sandCft = Math.round(area * MATERIAL_THUMBRULES.sandCftPerSqFt * (useAAC ? 0.85 : 1.0));
  const aggCft = Math.round(area * MATERIAL_THUMBRULES.aggCftPerSqFt * (1 + (floors - 1) * 0.03));
  const brickCount = Math.round(area * MATERIAL_THUMBRULES.redBricksPerSqFt);
  const aacCount = Math.round(area * MATERIAL_THUMBRULES.aacBlocksPerSqFt);
  const tilesSqFt = Math.round(area * MATERIAL_THUMBRULES.tilesSqFtFactor);
  const paintLitres = Math.round(area * MATERIAL_THUMBRULES.paintLitresPerSqFt);

  const masonryAmt = useAAC ? aacCount * city.aacBlock : brickCount * city.brick;

  const boq = [
    { key: 'cement',     qty: `${cementBags.toLocaleString('en-IN')} bags`, rate: `₹${city.cementBag}/bag`, amount: cementBags * city.cementBag },
    { key: 'steel',      qty: `${(steelKg / 1000).toFixed(2)} MT (${steelKg.toLocaleString('en-IN')} kg)`, rate: `₹${city.steelKg}/kg`, amount: steelKg * city.steelKg },
    { key: 'sand',       qty: `${sandCft.toLocaleString('en-IN')} cft (${(sandCft / 100).toFixed(1)} brass)`, rate: `₹${city.sandCft}/cft`, amount: sandCft * city.sandCft },
    { key: 'aggregate',  qty: `${aggCft.toLocaleString('en-IN')} cft`, rate: `₹${city.aggCft}/cft`, amount: aggCft * city.aggCft },
    { key: useAAC ? 'aac' : 'bricks', qty: `${(useAAC ? aacCount : brickCount).toLocaleString('en-IN')} nos`, rate: `₹${useAAC ? city.aacBlock : city.brick}/unit`, amount: masonryAmt },
    { key: 'tiles',      qty: `${tilesSqFt.toLocaleString('en-IN')} sq ft`, rate: `₹${grade.tileRate}/sq ft`, amount: tilesSqFt * grade.tileRate },
    { key: 'paint',      qty: `${paintLitres.toLocaleString('en-IN')} L`, rate: `₹${Math.round(grade.paintRate / 0.19)}/L eq.`, amount: area * grade.paintRate },
    { key: 'electrical', qty: `${Math.round(area / 22)} pts`, rate: `${Math.round(grade.electricalPct * 100)}% civil`, amount: civilBase * grade.electricalPct },
    { key: 'plumbing',   qty: `${floors * 2 + 1} lines`, rate: `${Math.round(grade.plumbingPct * 100)}% civil`, amount: civilBase * grade.plumbingPct },
    { key: 'doors',      qty: `${Math.max(8, Math.round(area / 120))} frames`, rate: `${Math.round(grade.doorsPct * 100)}% civil`, amount: civilBase * grade.doorsPct }
  ];

  const coreMatSum = boq.reduce((s, r) => s + r.amount, 0);
  const labourAmt = Math.max(Math.round(civilBase * 0.27), civilBase - coreMatSum);
  boq.push({ key: 'labour', qty: `${area.toLocaleString('en-IN')} sq ft`, rate: `₹${Math.round(labourAmt / area)}/sq ft`, amount: labourAmt });

  // Scale exact subtotal so BOQ matches civilBase cleanly
  const rawTotal = boq.reduce((s, r) => s + r.amount, 0);
  const materialsAmt = rawTotal - labourAmt;

  // Outside-the-rate real-world extras (~18%: approvals, architect, compound wall, sump, 8% contingency)
  const includeExtras = brief.includeExtras !== false;
  const extrasBuffer = includeExtras ? Math.round((rawTotal + addOnsCost) * 0.18) : 0;
  const grandTotal = rawTotal + addOnsCost + extrasBuffer;

  const bandLow = Math.round(grandTotal * 0.93);
  const bandHigh = Math.round(grandTotal * 1.08);

  // Timeline in months
  const totalMonths = Math.max(6, Math.round(5.5 + floors * 2.6 + area / 1100));
  const phases = CONSTRUCTION_PHASES.map(p => ({
    ...p,
    amount: Math.round(grandTotal * p.pct),
    weeks: Math.max(2, Math.round(totalMonths * 4.3 * p.weeksShare))
  }));

  // Contractor comparison
  const contracts = {
    turnkey: grandTotal,
    labourOnly: Math.round(grandTotal * 0.89),
    selfManaged: Math.round(grandTotal * 0.83)
  };

  return {
    city,
    grade,
    area,
    ratePerSqFt: Math.round(grandTotal / area),
    civilRate: ratePerSqFt,
    materialsAmt,
    labourAmt,
    addOnsCost,
    liftCost,
    solarCost,
    extrasBuffer,
    grandTotal,
    bandLow,
    bandHigh,
    boq,
    phases,
    totalMonths,
    contracts,
    aacVsBrickSavings: Math.round(area * 38),
    masonryType: useAAC ? 'aac' : 'brick'
  };
}

export function computeLoanEMI(principal, annualRatePct, tenureYears) {
  const P = Math.max(0, Number(principal) || 0);
  const r = (Number(annualRatePct) || 0) / 12 / 100;
  const n = Math.max(1, Math.round((Number(tenureYears) || 1) * 12));
  if (P === 0) return { emi: 0, totalPayable: 0, totalInterest: 0 };
  if (r === 0) {
    const emi = P / n;
    return { emi, totalPayable: P, totalInterest: 0 };
  }
  const factor = Math.pow(1 + r, n);
  const emi = (P * r * factor) / (factor - 1);
  const totalPayable = emi * n;
  const totalInterest = totalPayable - P;
  return { emi, totalPayable, totalInterest };
}
