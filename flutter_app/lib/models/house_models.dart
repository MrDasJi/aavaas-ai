class HouseBrief {
  HouseBrief({
    this.width = 30,
    this.length = 45,
    this.city = 'delhi',
    this.facing = 'E',
    this.bhk = 3,
    this.floors = 2,
    this.quality = 'standard',
    this.masonry = 'aac',
    this.setbackPreset = 'standard',
    this.style = 'modern',
    this.includeExtras = true,
    Map<String, bool>? extras,
  }) : extras = extras ??
            {
              'parking': true,
              'pooja': true,
              'garden': false,
              'courtyard': false,
              'balcony': true,
              'study': false,
              'lift': false,
              'solar': false,
            };

  double width;
  double length;
  String city;
  String facing;
  int bhk;
  int floors;
  String quality;
  String masonry;
  String setbackPreset;
  String style;
  bool includeExtras;
  Map<String, bool> extras;

  HouseBrief copy() => HouseBrief(
        width: width,
        length: length,
        city: city,
        facing: facing,
        bhk: bhk,
        floors: floors,
        quality: quality,
        masonry: masonry,
        setbackPreset: setbackPreset,
        style: style,
        includeExtras: includeExtras,
        extras: Map<String, bool>.from(extras),
      );

  Map<String, dynamic> toJson() => {
        'width': width,
        'length': length,
        'city': city,
        'facing': facing,
        'bhk': bhk,
        'floors': floors,
        'quality': quality,
        'masonry': masonry,
        'setbackPreset': setbackPreset,
        'style': style,
        'includeExtras': includeExtras,
        'extras': extras,
      };

  factory HouseBrief.fromJson(Map<String, dynamic> j) => HouseBrief(
        width: (j['width'] as num?)?.toDouble() ?? 30,
        length: (j['length'] as num?)?.toDouble() ?? 45,
        city: j['city'] as String? ?? 'delhi',
        facing: j['facing'] as String? ?? 'E',
        bhk: (j['bhk'] as num?)?.toInt() ?? 3,
        floors: (j['floors'] as num?)?.toInt() ?? 2,
        quality: j['quality'] as String? ?? 'standard',
        masonry: j['masonry'] as String? ?? 'aac',
        setbackPreset: j['setbackPreset'] as String? ?? 'standard',
        style: j['style'] as String? ?? 'modern',
        includeExtras: j['includeExtras'] as bool? ?? true,
        extras: (j['extras'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v == true),
            ),
      );
}

class Setbacks {
  const Setbacks({required this.front, required this.rear, required this.left, required this.right});
  final double front;
  final double rear;
  final double left;
  final double right;
}

class RoomVastu {
  const RoomVastu({
    required this.zone,
    required this.deity,
    required this.status,
    required this.score,
    required this.note,
  });

  final String zone;
  final String deity;
  final String status; // good, warn, risk
  final int score;
  final String note;
}

class RoomRect {
  RoomRect({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.floor,
    required this.doorWall,
    required this.winWalls,
  });

  final String id;
  final String type;
  final double x;
  final double y;
  double w;
  double h;
  final int floor;
  final String doorWall;
  final List<String> winWalls;

  int get area => (w * h).round();
  RoomVastu? vastu;
  bool nbcOk = true;
  String nbcLabel = 'OK';
}

class GridColumn {
  const GridColumn(this.x, this.y);
  final double x;
  final double y;
}

class FloorLayout {
  FloorLayout({
    required this.floorIdx,
    required this.bx,
    required this.by,
    required this.bw,
    required this.bh,
    required this.rooms,
    required this.columns,
    required this.builtUpArea,
    required this.vastuAvg,
    required this.nbcPass,
    required this.nbcTotal,
  });

  final int floorIdx;
  final double bx;
  final double by;
  final double bw;
  final double bh;
  final List<RoomRect> rooms;
  final List<GridColumn> columns;
  final int builtUpArea;
  final int vastuAvg;
  final int nbcPass;
  final int nbcTotal;
}

class HousePlan {
  HousePlan({
    required this.id,
    required this.labelKey,
    required this.brief,
    required this.setbacks,
    required this.floors,
    required this.plotArea,
    required this.totalBuiltUp,
    required this.groundCoverage,
    required this.vastuScore,
    required this.nbcScore,
    required this.nbcPass,
    required this.nbcTotal,
  });

  final String id;
  final String labelKey;
  final HouseBrief brief;
  final Setbacks setbacks;
  final List<FloorLayout> floors;
  final int plotArea;
  final int totalBuiltUp;
  final int groundCoverage;
  final int vastuScore;
  final int nbcScore;
  final int nbcPass;
  final int nbcTotal;
}

class BoqItem {
  const BoqItem({required this.key, required this.qty, required this.rate, required this.amount});
  final String key;
  final String qty;
  final String rate;
  final double amount;
}

class PhaseEstimate {
  const PhaseEstimate({required this.id, required this.pct, required this.amount, required this.weeks});
  final String id;
  final double pct;
  final double amount;
  final int weeks;
}

class CostEstimate {
  const CostEstimate({
    required this.cityName,
    required this.gradeSummary,
    required this.area,
    required this.ratePerSqFt,
    required this.materialsAmt,
    required this.labourAmt,
    required this.addOnsCost,
    required this.extrasBuffer,
    required this.grandTotal,
    required this.bandLow,
    required this.bandHigh,
    required this.boq,
    required this.phases,
    required this.totalMonths,
    required this.turnkey,
    required this.labourOnly,
    required this.selfManaged,
    required this.aacSavings,
    required this.masonryType,
  });

  final String cityName;
  final String gradeSummary;
  final int area;
  final int ratePerSqFt;
  final double materialsAmt;
  final double labourAmt;
  final double addOnsCost;
  final double extrasBuffer;
  final double grandTotal;
  final double bandLow;
  final double bandHigh;
  final List<BoqItem> boq;
  final List<PhaseEstimate> phases;
  final int totalMonths;
  final double turnkey;
  final double labourOnly;
  final double selfManaged;
  final double aacSavings;
  final String masonryType;
}

class AiTip {
  const AiTip({
    required this.title,
    required this.desc,
    required this.actionType,
    required this.actionValue,
  });
  final String title;
  final String desc;
  final String actionType;
  final String actionValue;
}

class SavedPlanEntry {
  SavedPlanEntry({
    required this.id,
    required this.name,
    required this.savedAt,
    required this.variantId,
    required this.vastuScore,
    required this.totalBuiltUp,
    required this.cost,
    required this.brief,
  });

  final String id;
  final String name;
  final String savedAt;
  final String variantId;
  final int vastuScore;
  final int totalBuiltUp;
  final double cost;
  final HouseBrief brief;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'savedAt': savedAt,
        'variantId': variantId,
        'vastuScore': vastuScore,
        'totalBuiltUp': totalBuiltUp,
        'cost': cost,
        'brief': brief.toJson(),
      };

  factory SavedPlanEntry.fromJson(Map<String, dynamic> j) => SavedPlanEntry(
        id: j['id'] as String? ?? 'p',
        name: j['name'] as String? ?? 'Plan',
        savedAt: j['savedAt'] as String? ?? '',
        variantId: j['variantId'] as String? ?? 'balanced',
        vastuScore: (j['vastuScore'] as num?)?.toInt() ?? 80,
        totalBuiltUp: (j['totalBuiltUp'] as num?)?.toInt() ?? 1500,
        cost: (j['cost'] as num?)?.toDouble() ?? 3000000,
        brief: HouseBrief.fromJson((j['brief'] as Map).cast<String, dynamic>()),
      );
}
