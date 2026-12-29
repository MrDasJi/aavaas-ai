class HouseBrief {
  HouseBrief({
    this.width = 21,
    this.length = 30,
    this.city = 'delhi',
    this.facing = 'E',
    this.bhk = 2,
    this.floors = 2,
    this.quality = 'standard',
    this.masonry = 'brick',
    this.setbackPreset = 'compact',
    this.style = 'modern',
    this.includeExtras = true,
    this.washroomMode = 'separate', // 'combined' | 'separate' | 'both'
    this.kitchenStyle = 'lshape',   // 'standard' | 'open' | 'lshape' | 'parallel'
    this.drawingHallMode = 'combined', // 'combined' | 'separate'
    this.outerWallIn = 4.5,         // 4.5" (6" w/ plaster) | 9.0" (10.5" w/ plaster) | 8.0"
    this.innerWallIn = 4.5,         // 4.5" | 4.0" | 6.0"
    this.plasterSideIn = 0.75,      // 0" | 0.5" (1" total) | 0.75" (1.5" total) | 1.0" (2" total)
    this.brickPreset = 'red_std',   // 'red_std' | 'red_mod' | 'fly_ash' | 'aac_150' | 'aac_100'
    this.brickLenMm = 230,
    this.brickWidMm = 115,
    this.brickHgtMm = 75,
    this.mortarRatio = '1:6',       // '1:4' | '1:5' | '1:6'
    this.soilType = 'medium',       // 'hard' | 'medium' | 'soft' | 'black_cotton'
    this.seismicZone = 'III',       // 'II' | 'III' | 'IV' | 'V'
    this.plinthHeightFt = 2.5,
    this.ceilingHeightFt = 10.0,
    this.footingDepthFt = 5.0,
    this.shopWidthFt = 9.0,
    this.shopDepthFt = 9.5,
    this.stairSide = 'left',        // 'left' | 'right'
    this.mainEntrancePos = 'center', // 'left' | 'center' | 'right'
    this.unit = 'ft',               // 'ft' | 'm' | 'gaj'
    this.roadWidthFt = 20.0,
    this.northDeg = 0.0,
    this.customName = '',
    this.catalogId,
    Map<String, bool>? extras,
  }) : extras = extras ??
            {
              'parking': true,
              'bikeParking': false,
              'pooja': true,
              'garden': false,
              'courtyard': false,
              'ots': true,
              'balcony': true,
              'study': false,
              'shop': true,
              'drawing': false,
              'store': false,
              'utility': true,
              'lift': false,
              'solar': false,
              'rainwater': true,
              'terraceGarden': false,
              'wardrobe': true,
              'tvUnit': true,
              'falseCeiling': false,
              'evCharger': false,
              'cctv': false,
              'overheadTank': true,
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
  String washroomMode;
  String kitchenStyle;
  String drawingHallMode;
  double outerWallIn;
  double innerWallIn;
  double plasterSideIn;
  double get finishedOuterWallIn => outerWallIn + plasterSideIn * 2.0;
  double get finishedInnerWallIn => innerWallIn + plasterSideIn * 2.0;
  double get finishedOuterWallFt => finishedOuterWallIn / 12.0;
  double get finishedInnerWallFt => finishedInnerWallIn / 12.0;
  String brickPreset;
  double brickLenMm;
  double brickWidMm;
  double brickHgtMm;
  String mortarRatio;
  String soilType;
  String seismicZone;
  double plinthHeightFt;
  double ceilingHeightFt;
  double footingDepthFt;
  double shopWidthFt;
  double shopDepthFt;
  String stairSide;
  String mainEntrancePos;
  String unit;
  double roadWidthFt;
  double northDeg;
  String customName;
  String? catalogId;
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
        washroomMode: washroomMode,
        kitchenStyle: kitchenStyle,
        drawingHallMode: drawingHallMode,
        outerWallIn: outerWallIn,
        innerWallIn: innerWallIn,
        plasterSideIn: plasterSideIn,
        brickPreset: brickPreset,
        brickLenMm: brickLenMm,
        brickWidMm: brickWidMm,
        brickHgtMm: brickHgtMm,
        mortarRatio: mortarRatio,
        soilType: soilType,
        seismicZone: seismicZone,
        plinthHeightFt: plinthHeightFt,
        ceilingHeightFt: ceilingHeightFt,
        footingDepthFt: footingDepthFt,
        shopWidthFt: shopWidthFt,
        shopDepthFt: shopDepthFt,
        stairSide: stairSide,
        mainEntrancePos: mainEntrancePos,
        unit: unit,
        roadWidthFt: roadWidthFt,
        northDeg: northDeg,
        customName: customName,
        catalogId: catalogId,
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
        'washroomMode': washroomMode,
        'kitchenStyle': kitchenStyle,
        'drawingHallMode': drawingHallMode,
        'outerWallIn': outerWallIn,
        'innerWallIn': innerWallIn,
        'plasterSideIn': plasterSideIn,
        'brickPreset': brickPreset,
        'brickLenMm': brickLenMm,
        'brickWidMm': brickWidMm,
        'brickHgtMm': brickHgtMm,
        'mortarRatio': mortarRatio,
        'soilType': soilType,
        'seismicZone': seismicZone,
        'plinthHeightFt': plinthHeightFt,
        'ceilingHeightFt': ceilingHeightFt,
        'footingDepthFt': footingDepthFt,
        'shopWidthFt': shopWidthFt,
        'shopDepthFt': shopDepthFt,
        'stairSide': stairSide,
        'mainEntrancePos': mainEntrancePos,
        'unit': unit,
        'roadWidthFt': roadWidthFt,
        'northDeg': northDeg,
        'customName': customName,
        'catalogId': catalogId,
        'extras': extras,
      };

  factory HouseBrief.fromJson(Map<String, dynamic> j) => HouseBrief(
        width: (j['width'] as num?)?.toDouble() ?? 21,
        length: (j['length'] as num?)?.toDouble() ?? 30,
        city: j['city'] as String? ?? 'delhi',
        facing: j['facing'] as String? ?? 'E',
        bhk: (j['bhk'] as num?)?.toInt() ?? 2,
        floors: (j['floors'] as num?)?.toInt() ?? 2,
        quality: j['quality'] as String? ?? 'standard',
        masonry: j['masonry'] as String? ?? 'brick',
        setbackPreset: j['setbackPreset'] as String? ?? 'compact',
        style: j['style'] as String? ?? 'modern',
        includeExtras: j['includeExtras'] as bool? ?? true,
        washroomMode: j['washroomMode'] as String? ?? 'separate',
        kitchenStyle: j['kitchenStyle'] as String? ?? 'lshape',
        drawingHallMode: j['drawingHallMode'] as String? ?? 'combined',
        outerWallIn: (j['outerWallIn'] as num?)?.toDouble() ?? 4.5,
        innerWallIn: (j['innerWallIn'] as num?)?.toDouble() ?? 4.5,
        plasterSideIn: (j['plasterSideIn'] as num?)?.toDouble() ?? 0.75,
        brickPreset: j['brickPreset'] as String? ?? 'red_std',
        brickLenMm: (j['brickLenMm'] as num?)?.toDouble() ?? 230,
        brickWidMm: (j['brickWidMm'] as num?)?.toDouble() ?? 115,
        brickHgtMm: (j['brickHgtMm'] as num?)?.toDouble() ?? 75,
        mortarRatio: j['mortarRatio'] as String? ?? '1:6',
        soilType: j['soilType'] as String? ?? 'medium',
        seismicZone: j['seismicZone'] as String? ?? 'III',
        plinthHeightFt: (j['plinthHeightFt'] as num?)?.toDouble() ?? 2.5,
        ceilingHeightFt: (j['ceilingHeightFt'] as num?)?.toDouble() ?? 10.0,
        footingDepthFt: (j['footingDepthFt'] as num?)?.toDouble() ?? 5.0,
        shopWidthFt: (j['shopWidthFt'] as num?)?.toDouble() ?? 9.0,
        shopDepthFt: (j['shopDepthFt'] as num?)?.toDouble() ?? 9.5,
        stairSide: j['stairSide'] as String? ?? 'left',
        mainEntrancePos: j['mainEntrancePos'] as String? ?? 'center',
        unit: j['unit'] as String? ?? 'ft',
        roadWidthFt: (j['roadWidthFt'] as num?)?.toDouble() ?? 20.0,
        northDeg: (j['northDeg'] as num?)?.toDouble() ?? 0.0,
        customName: j['customName'] as String? ?? '',
        catalogId: j['catalogId'] as String?,
        extras: (j['extras'] as Map?)?.map((k, v) => MapEntry(k.toString(), v == true)),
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
  final String status;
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
    this.isMainEntrance = false,
    this.doorFlip = false,
    this.labelOverride,
  });

  final String id;
  String type;
  double x;
  double y;
  double w;
  double h;
  final int floor;
  String doorWall;
  List<String> winWalls;
  bool isMainEntrance;
  bool doorFlip;
  String? labelOverride;

  int get area => (w * h).round();
  RoomVastu? vastu;
  bool nbcOk = true;
  String nbcLabel = 'OK';

  RoomRect copy() => RoomRect(
        id: id,
        type: type,
        x: x,
        y: y,
        w: w,
        h: h,
        floor: floor,
        doorWall: doorWall,
        winWalls: List<String>.from(winWalls),
        isMainEntrance: isMainEntrance,
        doorFlip: doorFlip,
        labelOverride: labelOverride,
      );
}

class GridColumn {
  const GridColumn(this.x, this.y, {this.sizeIn = 9});
  final double x;
  final double y;
  final int sizeIn;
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
    this.title,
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
  final String? title;
}

class WallBrickReport {
  const WallBrickReport({
    required this.outerWallLenFt,
    required this.innerWallLenFt,
    required this.grossWallAreaSqFt,
    required this.netWallAreaSqFt,
    required this.masonryVolCft,
    required this.brickCount,
    required this.wastageCount,
    required this.totalBricks,
    required this.cementBagsMortar,
    required this.sandCftMortar,
    required this.coursesCount,
    required this.bricksPerSqFt9In,
    required this.bricksPerSqFt4In,
    required this.estimatedWallCost,
    required this.plasterAreaSqFt,
    required this.puttyKg,
    required this.paintLitres,
  });

  final double outerWallLenFt;
  final double innerWallLenFt;
  final double grossWallAreaSqFt;
  final double netWallAreaSqFt;
  final double masonryVolCft;
  final int brickCount;
  final int wastageCount;
  final int totalBricks;
  final int cementBagsMortar;
  final int sandCftMortar;
  final int coursesCount;
  final double bricksPerSqFt9In;
  final double bricksPerSqFt4In;
  final double estimatedWallCost;
  final int plasterAreaSqFt;
  final int puttyKg;
  final int paintLitres;
}

class SubstructureReport {
  const SubstructureReport({
    required this.footingCount,
    required this.footingSizeFt,
    required this.footingDepthFt,
    required this.excavationCft,
    required this.pccCft,
    required this.rccFootingCft,
    required this.plinthBeamLenFt,
    required this.plinthHeightFt,
    required this.columnSizeStr,
    required this.columnRebarStr,
    required this.slabThicknessIn,
    required this.sumpCapacityL,
    required this.septicSizeStr,
    required this.steelTotalKg,
    required this.cementTotalBags,
    required this.antiTermiteSqFt,
    required this.dpcSqFt,
    required this.estimatedSubCost,
  });

  final int footingCount;
  final String footingSizeFt;
  final double footingDepthFt;
  final int excavationCft;
  final int pccCft;
  final int rccFootingCft;
  final int plinthBeamLenFt;
  final double plinthHeightFt;
  final String columnSizeStr;
  final String columnRebarStr;
  final double slabThicknessIn;
  final int sumpCapacityL;
  final String septicSizeStr;
  final int steelTotalKg;
  final int cementTotalBags;
  final int antiTermiteSqFt;
  final int dpcSqFt;
  final double estimatedSubCost;
}

class DoorWindowEntry {
  const DoorWindowEntry({
    required this.code,
    required this.label,
    required this.sizeFt,
    required this.qty,
    required this.sillFt,
    required this.material,
  });
  final String code;
  final String label;
  final String sizeFt;
  final int qty;
  final String sillFt;
  final String material;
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
        totalBuiltUp: (j['totalBuiltUp'] as num?)?.toInt() ?? 900,
        cost: (j['cost'] as num?)?.toDouble() ?? 2200000,
        brief: HouseBrief.fromJson((j['brief'] as Map).cast<String, dynamic>()),
      );
}

class CatalogTemplate {
  const CatalogTemplate({
    required this.id,
    required this.code,
    required this.name,
    required this.sizeTag,
    required this.summary,
    required this.tags,
    required this.briefBuilder,
    required this.variantId,
  });

  final String id;
  final String code;
  final String name;
  final String sizeTag; // '15x30' | '21x30'
  final String summary;
  final List<String> tags;
  final HouseBrief Function() briefBuilder;
  final String variantId;
}
