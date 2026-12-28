// ==========================================================================
// Aavaas AI by ARD Corp — Verified 2026 India Construction & Architectural Data
// Grounded in 2026 market rates, IS 456:2000 thumb rules, NBC 2026 (SP 7:2026),
// and classical Vastu Shastra directional zoning.
// ==========================================================================

export const CITY_RATES_2026 = {
  delhi:     { id: 'delhi',     name: 'Delhi NCR',  tier: 1, factor: 1.08, basic: 1750, standard: 2350, premium: 3150, luxury: 4300, cementBag: 395, steelKg: 66, sandCft: 64, aggCft: 44, brick: 8.5, aacBlock: 58 },
  mumbai:    { id: 'mumbai',    name: 'Mumbai',     tier: 1, factor: 1.24, basic: 2050, standard: 2950, premium: 3850, luxury: 5200, cementBag: 420, steelKg: 69, sandCft: 78, aggCft: 52, brick: 10.0, aacBlock: 64 },
  bengaluru: { id: 'bengaluru', name: 'Bengaluru',  tier: 1, factor: 1.06, basic: 1700, standard: 2300, premium: 3050, luxury: 4200, cementBag: 405, steelKg: 67, sandCft: 62, aggCft: 42, brick: 9.0, aacBlock: 60 },
  pune:      { id: 'pune',      name: 'Pune',       tier: 1, factor: 1.00, basic: 1620, standard: 2180, premium: 2900, luxury: 3950, cementBag: 390, steelKg: 65, sandCft: 60, aggCft: 40, brick: 8.2, aacBlock: 55 },
  hyderabad: { id: 'hyderabad', name: 'Hyderabad',  tier: 1, factor: 0.96, basic: 1550, standard: 2080, premium: 2780, luxury: 3800, cementBag: 380, steelKg: 64, sandCft: 54, aggCft: 38, brick: 7.8, aacBlock: 54 },
  chennai:   { id: 'chennai',   name: 'Chennai',    tier: 1, factor: 0.98, basic: 1580, standard: 2120, premium: 2850, luxury: 3900, cementBag: 395, steelKg: 66, sandCft: 58, aggCft: 41, brick: 8.5, aacBlock: 56 },
  kolkata:   { id: 'kolkata',   name: 'Kolkata',    tier: 1, factor: 0.90, basic: 1450, standard: 1940, premium: 2620, luxury: 3550, cementBag: 370, steelKg: 63, sandCft: 48, aggCft: 36, brick: 7.5, aacBlock: 50 },
  ahmedabad: { id: 'ahmedabad', name: 'Ahmedabad',  tier: 2, factor: 0.92, basic: 1480, standard: 1980, premium: 2680, luxury: 3600, cementBag: 375, steelKg: 64, sandCft: 46, aggCft: 35, brick: 7.2, aacBlock: 52 },
  jaipur:    { id: 'jaipur',    name: 'Jaipur',     tier: 2, factor: 0.88, basic: 1420, standard: 1880, premium: 2520, luxury: 3450, cementBag: 368, steelKg: 63, sandCft: 44, aggCft: 34, brick: 6.8, aacBlock: 49 },
  kochi:     { id: 'kochi',     name: 'Kochi',      tier: 2, factor: 0.98, basic: 1600, standard: 2150, premium: 2820, luxury: 3850, cementBag: 410, steelKg: 68, sandCft: 64, aggCft: 45, brick: 9.2, aacBlock: 58 },
  lucknow:   { id: 'lucknow',   name: 'Lucknow',    tier: 2, factor: 0.84, basic: 1380, standard: 1820, premium: 2420, luxury: 3250, cementBag: 360, steelKg: 62, sandCft: 42, aggCft: 32, brick: 6.5, aacBlock: 48 },
  indore:    { id: 'indore',    name: 'Indore',     tier: 2, factor: 0.83, basic: 1360, standard: 1790, premium: 2380, luxury: 3200, cementBag: 358, steelKg: 62, sandCft: 40, aggCft: 31, brick: 6.4, aacBlock: 47 },
  patna:     { id: 'patna',     name: 'Patna',      tier: 2, factor: 0.82, basic: 1350, standard: 1780, premium: 2350, luxury: 3150, cementBag: 365, steelKg: 63, sandCft: 44, aggCft: 35, brick: 6.8, aacBlock: 50 },
  tier3:     { id: 'tier3',     name: 'Tier-3 Town',tier: 3, factor: 0.78, basic: 1280, standard: 1680, premium: 2220, luxury: 2980, cementBag: 355, steelKg: 62, sandCft: 38, aggCft: 30, brick: 6.0, aacBlock: 46 }
};

export const QUALITY_GRADES = {
  basic:    { id: 'basic',    mult: 0.76, paintRate: 24, tileRate: 48, electricalPct: 0.065, plumbingPct: 0.070, doorsPct: 0.075, finishingSpec: 'Vitrified 2×2, flush doors, distemper/basic emulsion, standard CP' },
  standard: { id: 'standard', mult: 1.00, paintRate: 36, tileRate: 78, electricalPct: 0.080, plumbingPct: 0.085, doorsPct: 0.095, finishingSpec: 'Double-charge vitrified, teak main door, premium emulsion, Jaguar/Hindware' },
  premium:  { id: 'premium',  mult: 1.32, paintRate: 54, tileRate: 135, electricalPct: 0.095, plumbingPct: 0.100, doorsPct: 0.115, finishingSpec: 'Large-format porcelain/granite, UPVC soundproof, modular kitchen prep, Kohler' },
  luxury:   { id: 'luxury',   mult: 1.78, paintRate: 85, tileRate: 260, electricalPct: 0.115, plumbingPct: 0.120, doorsPct: 0.135, finishingSpec: 'Italian marble, smart home automation, veneer doors, GROHE/TOTO' }
};

// Material consumption thumb rules per sq ft of built-up area (IS 456 / 2026 Indian norms)
export const MATERIAL_THUMBRULES = {
  cementBagsPerSqFt: 0.43,       // 50 kg bags (scales slightly up with floors)
  steelKgPerSqFt: 3.9,           // Fe-550D TMT bars
  sandCftPerSqFt: 1.45,          // M-Sand / River Sand
  aggCftPerSqFt: 1.35,           // 20mm + 10mm coarse aggregate
  redBricksPerSqFt: 8.5,         // 9"x4.5"x3" clay bricks (full wall take-off proxy)
  aacBlocksPerSqFt: 1.15,        // 600×200×150mm AAC blocks (saves ~30% dead load & mortar)
  tilesSqFtFactor: 1.28,         // floor + bathroom dado + 10% wastage
  paintLitresPerSqFt: 0.19       // primer + 2 coats interior/exterior emulsion
};

// Construction disbursement phases (must total 100%)
export const CONSTRUCTION_PHASES = [
  { id: 'foundation', pct: 0.15, weeksShare: 0.14 },
  { id: 'plinth',     pct: 0.12, weeksShare: 0.11 },
  { id: 'masonry',    pct: 0.16, weeksShare: 0.15 },
  { id: 'rccSlab',    pct: 0.15, weeksShare: 0.14 },
  { id: 'mep',        pct: 0.12, weeksShare: 0.12 },
  { id: 'plasterTile',pct: 0.14, weeksShare: 0.15 },
  { id: 'doorsPaint', pct: 0.11, weeksShare: 0.12 },
  { id: 'handover',   pct: 0.05, weeksShare: 0.07 }
];

// NBC 2026 (SP 7:2026) indicative minimum dimensions in feet
export const NBC_MIN_FT = {
  living:   { w: 11.5, h: 13.0, area: 145 },
  master:   { w: 11.0, h: 12.0, area: 130 },
  bedroom:  { w: 9.5,  h: 10.0, area: 100 },
  kitchen:  { w: 7.5,  h: 9.0,  area: 68 },
  dining:   { w: 8.5,  h: 9.0,  area: 76 },
  bath:     { w: 4.5,  h: 6.5,  area: 28 },
  stair:    { w: 3.3,  h: 9.0,  area: 30 }
};

// Architectural Elevation Styles
export const ARCH_STYLES = [
  { id: 'modern',       roof: 'flat',   parapet: '#1f2937', wall: '#f6f7f5', trim: '#d97706', accent: '#0f766e', windowFrame: '#1e293b', rail: 'glass' },
  { id: 'contemporary', roof: 'cantil', parapet: '#2d3138', wall: '#f3f1ed', trim: '#8b5e3c', accent: '#475569', windowFrame: '#111827', rail: 'ms' },
  { id: 'tropical',     roof: 'sloped', parapet: '#5c4033', wall: '#f8f5ef', trim: '#b45309', accent: '#3f6212', windowFrame: '#451a03', rail: 'wood' },
  { id: 'neoclassical', roof: 'cornice',parapet: '#e5e0d5', wall: '#fbf9f4', trim: '#b69760', accent: '#6b7280', windowFrame: '#334155', rail: 'baluster' }
];

// Vastu Shastra 9-zone ideal placements (row 0 = North, row 2 = South; col 0 = West, col 2 = East)
export const VASTU_ZONES = [
  { key: 'NW', row: 0, col: 0, deity: 'Vayu',    ideal: ['guest', 'bath', 'parking', 'stair', 'bedroom'], avoid: ['pooja'] },
  { key: 'N',  row: 0, col: 1, deity: 'Kubera',  ideal: ['living', 'study', 'balcony', 'garden', 'entrance'], avoid: ['bath', 'stair'] },
  { key: 'NE', row: 0, col: 2, deity: 'Ishanya', ideal: ['pooja', 'living', 'garden', 'courtyard', 'balcony'], avoid: ['bath', 'kitchen', 'stair', 'master'] },
  { key: 'W',  row: 1, col: 0, deity: 'Varuna',  ideal: ['dining', 'stair', 'bath', 'bedroom', 'study'], avoid: ['pooja'] },
  { key: 'C',  row: 1, col: 1, deity: 'Brahma',  ideal: ['courtyard', 'living', 'dining', 'lobby'], avoid: ['bath', 'stair', 'kitchen'] },
  { key: 'E',  row: 1, col: 2, deity: 'Indra',   ideal: ['living', 'balcony', 'study', 'pooja', 'garden'], avoid: ['bath', 'stair'] },
  { key: 'SW', row: 2, col: 0, deity: 'Nairuti', ideal: ['master', 'bedroom', 'stair', 'store'], avoid: ['pooja', 'kitchen', 'garden'] },
  { key: 'S',  row: 2, col: 1, deity: 'Yama',    ideal: ['bedroom', 'stair', 'dining', 'store'], avoid: ['pooja', 'courtyard'] },
  { key: 'SE', row: 2, col: 2, deity: 'Agni',    ideal: ['kitchen', 'utility', 'parking', 'stair'], avoid: ['pooja', 'master'] }
];

// Minimal Theme Catalog
export const THEMES = [
  { id: 'emerald',    dot: 'hsl(166 72% 28%)', labelKey: 'themeEmerald' },
  { id: 'porcelain',  dot: 'hsl(222 26% 18%)', labelKey: 'themePorcelain' },
  { id: 'terracotta', dot: 'hsl(18 58% 45%)',  labelKey: 'themeTerracotta' },
  { id: 'sapphire',   dot: 'hsl(216 74% 40%)', labelKey: 'themeSapphire' },
  { id: 'champagne',  dot: 'hsl(38 56% 44%)',  labelKey: 'themeChampagne' }
];
