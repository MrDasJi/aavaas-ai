import 'package:flutter/material.dart';

class CityRate {
  const CityRate({
    required this.id,
    required this.name,
    required this.basic,
    required this.standard,
    required this.premium,
    required this.luxury,
    required this.cementBag,
    required this.steelKg,
    required this.sandCft,
    required this.aggCft,
    required this.brick,
    required this.aacBlock,
  });

  final String id;
  final String name;
  final int basic;
  final int standard;
  final int premium;
  final int luxury;
  final int cementBag;
  final int steelKg;
  final int sandCft;
  final int aggCft;
  final double brick;
  final double aacBlock;

  int rateFor(String grade) {
    switch (grade) {
      case 'basic':
        return basic;
      case 'premium':
        return premium;
      case 'luxury':
        return luxury;
      default:
        return standard;
    }
  }
}

const Map<String, CityRate> kCityRates2026 = {
  'delhi': CityRate(id: 'delhi', name: 'Delhi NCR', basic: 1750, standard: 2350, premium: 3150, luxury: 4300, cementBag: 395, steelKg: 66, sandCft: 64, aggCft: 44, brick: 8.5, aacBlock: 58),
  'mumbai': CityRate(id: 'mumbai', name: 'Mumbai', basic: 2050, standard: 2950, premium: 3850, luxury: 5200, cementBag: 420, steelKg: 69, sandCft: 78, aggCft: 52, brick: 10.0, aacBlock: 64),
  'bengaluru': CityRate(id: 'bengaluru', name: 'Bengaluru', basic: 1700, standard: 2300, premium: 3050, luxury: 4200, cementBag: 405, steelKg: 67, sandCft: 62, aggCft: 42, brick: 9.0, aacBlock: 60),
  'pune': CityRate(id: 'pune', name: 'Pune', basic: 1620, standard: 2180, premium: 2900, luxury: 3950, cementBag: 390, steelKg: 65, sandCft: 60, aggCft: 40, brick: 8.2, aacBlock: 55),
  'hyderabad': CityRate(id: 'hyderabad', name: 'Hyderabad', basic: 1550, standard: 2080, premium: 2780, luxury: 3800, cementBag: 380, steelKg: 64, sandCft: 54, aggCft: 38, brick: 7.8, aacBlock: 54),
  'chennai': CityRate(id: 'chennai', name: 'Chennai', basic: 1580, standard: 2120, premium: 2850, luxury: 3900, cementBag: 395, steelKg: 66, sandCft: 58, aggCft: 41, brick: 8.5, aacBlock: 56),
  'kolkata': CityRate(id: 'kolkata', name: 'Kolkata', basic: 1450, standard: 1940, premium: 2620, luxury: 3550, cementBag: 370, steelKg: 63, sandCft: 48, aggCft: 36, brick: 7.5, aacBlock: 50),
  'ahmedabad': CityRate(id: 'ahmedabad', name: 'Ahmedabad', basic: 1480, standard: 1980, premium: 2680, luxury: 3600, cementBag: 375, steelKg: 64, sandCft: 46, aggCft: 35, brick: 7.2, aacBlock: 52),
  'jaipur': CityRate(id: 'jaipur', name: 'Jaipur', basic: 1420, standard: 1880, premium: 2520, luxury: 3450, cementBag: 368, steelKg: 63, sandCft: 44, aggCft: 34, brick: 6.8, aacBlock: 49),
  'kochi': CityRate(id: 'kochi', name: 'Kochi', basic: 1600, standard: 2150, premium: 2820, luxury: 3850, cementBag: 410, steelKg: 68, sandCft: 64, aggCft: 45, brick: 9.2, aacBlock: 58),
  'lucknow': CityRate(id: 'lucknow', name: 'Lucknow', basic: 1380, standard: 1820, premium: 2420, luxury: 3250, cementBag: 360, steelKg: 62, sandCft: 42, aggCft: 32, brick: 6.5, aacBlock: 48),
  'indore': CityRate(id: 'indore', name: 'Indore', basic: 1360, standard: 1790, premium: 2380, luxury: 3200, cementBag: 358, steelKg: 62, sandCft: 40, aggCft: 31, brick: 6.4, aacBlock: 47),
  'patna': CityRate(id: 'patna', name: 'Patna', basic: 1350, standard: 1780, premium: 2350, luxury: 3150, cementBag: 365, steelKg: 63, sandCft: 44, aggCft: 35, brick: 6.8, aacBlock: 50),
  'tier3': CityRate(id: 'tier3', name: 'Tier-3 Town', basic: 1280, standard: 1680, premium: 2220, luxury: 2980, cementBag: 355, steelKg: 62, sandCft: 38, aggCft: 30, brick: 6.0, aacBlock: 46),
};

class QualitySpec {
  const QualitySpec({
    required this.tileRate,
    required this.paintRate,
    required this.elecPct,
    required this.plumbPct,
    required this.doorsPct,
    required this.summary,
  });

  final int tileRate;
  final int paintRate;
  final double elecPct;
  final double plumbPct;
  final double doorsPct;
  final String summary;
}

const Map<String, QualitySpec> kQualitySpecs = {
  'basic': QualitySpec(tileRate: 48, paintRate: 24, elecPct: 0.065, plumbPct: 0.070, doorsPct: 0.075, summary: 'Vitrified 2×2, flush doors, distemper'),
  'standard': QualitySpec(tileRate: 78, paintRate: 36, elecPct: 0.080, plumbPct: 0.085, doorsPct: 0.095, summary: 'Double-charge tiles, teak main door, Jaguar'),
  'premium': QualitySpec(tileRate: 135, paintRate: 54, elecPct: 0.095, plumbPct: 0.100, doorsPct: 0.115, summary: 'Porcelain/granite, UPVC, Kohler fixtures'),
  'luxury': QualitySpec(tileRate: 260, paintRate: 85, elecPct: 0.115, plumbPct: 0.120, doorsPct: 0.135, summary: 'Italian marble, smart home, GROHE/TOTO'),
};

class PhaseSpec {
  const PhaseSpec(this.id, this.pct, this.weeksShare);
  final String id;
  final double pct;
  final double weeksShare;
}

const List<PhaseSpec> kPhases = [
  PhaseSpec('foundation', 0.15, 0.14),
  PhaseSpec('plinth', 0.12, 0.11),
  PhaseSpec('masonry', 0.16, 0.15),
  PhaseSpec('rccSlab', 0.15, 0.14),
  PhaseSpec('mep', 0.12, 0.12),
  PhaseSpec('plasterTile', 0.14, 0.15),
  PhaseSpec('doorsPaint', 0.11, 0.12),
  PhaseSpec('handover', 0.05, 0.07),
];

class NbcMin {
  const NbcMin(this.w, this.h, this.area);
  final double w;
  final double h;
  final double area;
}

const Map<String, NbcMin> kNbcMinFt = {
  'living': NbcMin(11.5, 13.0, 145),
  'master': NbcMin(11.0, 12.0, 130),
  'bedroom': NbcMin(9.5, 10.0, 100),
  'kitchen': NbcMin(7.5, 9.0, 68),
  'dining': NbcMin(8.5, 9.0, 76),
  'bath': NbcMin(4.5, 6.5, 28),
  'stair': NbcMin(3.3, 9.0, 30),
};

class ArchStyle {
  const ArchStyle({
    required this.id,
    required this.roof,
    required this.parapet,
    required this.wall,
    required this.trim,
    required this.accent,
    required this.windowFrame,
    required this.rail,
  });

  final String id;
  final String roof;
  final Color parapet;
  final Color wall;
  final Color trim;
  final Color accent;
  final Color windowFrame;
  final String rail;
}

const Map<String, ArchStyle> kArchStyles = {
  'modern': ArchStyle(
    id: 'modern', roof: 'flat', parapet: Color(0xFF1F2937), wall: Color(0xFFF6F7F5),
    trim: Color(0xFFD97706), accent: Color(0xFF0F766E), windowFrame: Color(0xFF1E293B), rail: 'glass',
  ),
  'contemporary': ArchStyle(
    id: 'contemporary', roof: 'cantil', parapet: Color(0xFF2D3138), wall: Color(0xFFF3F1ED),
    trim: Color(0xFF8B5E3C), accent: Color(0xFF475569), windowFrame: Color(0xFF111827), rail: 'ms',
  ),
  'tropical': ArchStyle(
    id: 'tropical', roof: 'sloped', parapet: Color(0xFF5C4033), wall: Color(0xFFF8F5EF),
    trim: Color(0xFFB45309), accent: Color(0xFF3F6212), windowFrame: Color(0xFF451A03), rail: 'wood',
  ),
  'neoclassical': ArchStyle(
    id: 'neoclassical', roof: 'cornice', parapet: Color(0xFFE5E0D5), wall: Color(0xFFFBF9F4),
    trim: Color(0xFFB69760), accent: Color(0xFF6B7280), windowFrame: Color(0xFF334155), rail: 'baluster',
  ),
};

class VastuZone {
  const VastuZone({
    required this.key,
    required this.row,
    required this.col,
    required this.deity,
    required this.ideal,
    required this.avoid,
  });

  final String key;
  final int row;
  final int col;
  final String deity;
  final List<String> ideal;
  final List<String> avoid;
}

const List<VastuZone> kVastuZones = [
  VastuZone(key: 'NW', row: 0, col: 0, deity: 'Vayu', ideal: ['guest', 'bath', 'parking', 'stair', 'bedroom'], avoid: ['pooja']),
  VastuZone(key: 'N', row: 0, col: 1, deity: 'Kubera', ideal: ['living', 'study', 'balcony', 'garden'], avoid: ['bath', 'stair']),
  VastuZone(key: 'NE', row: 0, col: 2, deity: 'Ishanya', ideal: ['pooja', 'living', 'garden', 'courtyard', 'balcony'], avoid: ['bath', 'kitchen', 'stair', 'master']),
  VastuZone(key: 'W', row: 1, col: 0, deity: 'Varuna', ideal: ['dining', 'stair', 'bath', 'bedroom', 'study'], avoid: ['pooja']),
  VastuZone(key: 'C', row: 1, col: 1, deity: 'Brahma', ideal: ['courtyard', 'living', 'dining'], avoid: ['bath', 'stair', 'kitchen']),
  VastuZone(key: 'E', row: 1, col: 2, deity: 'Indra', ideal: ['living', 'balcony', 'study', 'pooja', 'garden'], avoid: ['bath', 'stair']),
  VastuZone(key: 'SW', row: 2, col: 0, deity: 'Nairuti', ideal: ['master', 'bedroom', 'stair'], avoid: ['pooja', 'kitchen', 'garden']),
  VastuZone(key: 'S', row: 2, col: 1, deity: 'Yama', ideal: ['bedroom', 'stair', 'dining'], avoid: ['pooja', 'courtyard']),
  VastuZone(key: 'SE', row: 2, col: 2, deity: 'Agni', ideal: ['kitchen', 'utility', 'parking', 'stair'], avoid: ['pooja', 'master']),
];
