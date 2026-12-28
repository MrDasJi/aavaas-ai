import 'dart:math';
import '../data/india_data.dart';
import '../models/house_models.dart';

Setbacks getSetbacks(HouseBrief brief) {
  final isTiny = brief.width <= 16 || brief.length <= 24;
  if (isTiny) {
    // Middle-class narrow urban row-house plots (e.g. 12×18, 15×30) build side-to-side with front/OTS ventilation
    return Setbacks(
      front: brief.setbackPreset == 'spacious' ? 2.5 : (brief.setbackPreset == 'standard' ? 1.5 : 0.0),
      rear: brief.extras['ots'] == true ? 0.0 : (brief.setbackPreset == 'spacious' ? 2.0 : 0.0),
      left: 0.0,
      right: 0.0,
    );
  }
  switch (brief.setbackPreset) {
    case 'compact':
      return Setbacks(
        front: (brief.length * 0.05).clamp(0.0, 3.0),
        rear: 0.0,
        left: 0.0,
        right: 0.0,
      );
    case 'spacious':
      return Setbacks(
        front: (brief.length * 0.14).clamp(4.0, 10.0),
        rear: (brief.length * 0.08).clamp(2.5, 6.0),
        left: (brief.width * 0.08).clamp(2.0, 5.0),
        right: (brief.width * 0.08).clamp(2.0, 5.0),
      );
    default:
      return Setbacks(
        front: (brief.length * 0.09).clamp(2.5, 6.0),
        rear: (brief.length * 0.05).clamp(1.5, 3.5),
        left: brief.width <= 22 ? 0.0 : (brief.width * 0.06).clamp(1.5, 3.5),
        right: brief.width <= 22 ? 0.0 : (brief.width * 0.06).clamp(1.5, 3.5),
      );
  }
}

VastuZone _zoneForPoint(double cx, double cy, double plotW, double plotL, String facing) {
  final u = cx / max(1, plotW);
  final v = cy / max(1, plotL);
  const facingMap = {
    'N': 0.0, 'NE': 45.0, 'E': 90.0, 'SE': 135.0,
    'S': 180.0, 'SW': 225.0, 'W': 270.0, 'NW': 315.0,
  };
  final rad = (facingMap[facing] ?? 90.0) * pi / 180.0;
  final fX = sin(rad), fY = -cos(rad);
  final rX = cos(rad), rY = sin(rad);
  final dx = (u - 0.5) * rX + (v - 0.5) * fX;
  final dy = (u - 0.5) * rY + (v - 0.5) * fY;
  final col = dx < -0.17 ? 0 : (dx > 0.17 ? 2 : 1);
  final row = dy < -0.17 ? 0 : (dy > 0.17 ? 2 : 1);
  return kVastuZones.firstWhere((z) => z.row == row && z.col == col, orElse: () => kVastuZones[4]);
}

RoomVastu _evalVastu(RoomRect room, double plotW, double plotL, String facing) {
  final z = _zoneForPoint(room.x + room.w / 2, room.y + room.h / 2, plotW, plotL, facing);
  if (z.ideal.contains(room.type) || room.type == 'ots' || room.type == 'shop') {
    return RoomVastu(zone: z.key, deity: z.deity, status: 'good', score: 95, note: 'Ideal ${z.key} (${z.deity}) placement');
  }
  if (z.avoid.contains(room.type)) {
    const remedies = {
      'kitchen': 'Use warm terracotta backsplash & keep gas hob facing East.',
      'bath': 'Keep door shut, place sea-salt bowl & add exhaust fan.',
      'wc': 'Use exhaust ventilation, neutral tiles & avoid mirror facing door.',
      'pooja': 'Face East/NE during prayer; add soft warm brass lamp.',
      'master': 'Align headboard toward South or West wall for calm sleep.',
      'stair': 'Keep risers light cream & bright overhead lighting.',
    };
    return RoomVastu(
      zone: z.key,
      deity: z.deity,
      status: 'risk',
      score: 52,
      note: remedies[room.type] ?? 'Sub-optimal ${z.key} zone; balance with daylight.',
    );
  }
  return RoomVastu(zone: z.key, deity: z.deity, status: 'warn', score: 80, note: 'Balanced ${z.key} (${z.deity}) zone');
}

FloorLayout _buildFloor(int fi, HouseBrief brief, String variant, Setbacks sb) {
  final plotW = brief.width.clamp(10.0, 120.0);
  final plotL = brief.length.clamp(12.0, 150.0);
  final bx = sb.left;
  final by = sb.rear;
  final bw = max(9.0, plotW - sb.left - sb.right);
  final bl = max(11.0, plotL - sb.front - sb.rear);

  final rooms = <RoomRect>[];
  var seq = 1;
  void add(
    String type,
    double x,
    double y,
    double w,
    double h,
    String door,
    List<String> wins, {
    bool isMain = false,
    String? label,
  }) {
    if (w < 1.8 || h < 1.8) return;
    rooms.add(RoomRect(
      id: 'f${fi}_r${seq++}',
      type: type,
      x: x,
      y: y,
      w: w,
      h: h,
      floor: fi,
      doorWall: door,
      winWalls: wins,
      isMainEntrance: isMain,
      labelOverride: label,
    ));
  }

  final mirrorX = (brief.stairSide == 'right') ^ (variant == 'vastu' && (brief.facing == 'E' || brief.facing == 'N'));
  double px(double off, double rw) => mirrorX ? bx + bw - off - rw : bx + off;

  final ex = brief.extras;
  final floors = brief.floors.clamp(1, 4);
  final hasShop = fi == 0 && ex['shop'] == true && bw >= 11 && bl >= 16;
  final hasOts = ex['ots'] == true && bw >= 11 && bl >= 18;
  final sepWc = brief.washroomMode == 'separate' && bw >= 12;
  final bothWc = brief.washroomMode == 'both' && bw >= 16;
  final sepDrawing = (brief.drawingHallMode == 'separate' || ex['drawing'] == true) && bw >= 14 && bl >= 24;
  final isUltraSmall = plotW <= 14.5 || plotL <= 20;

  // ── CASE A: ULTRA-COMPACT CUSTOM PLOT (e.g. 12×18 ft!) ──
  if (isUltraSmall && fi == 0) {
    final rearH = bl * 0.44;
    final frontH = bl - rearH;
    final bathW = (bw * 0.34).clamp(3.6, 5.2);
    final kW = bw - bathW;
    if (sepWc && bathW >= 3.8 && rearH >= 6.8) {
      add('wc', px(0, bathW), by, bathW, rearH * 0.46, 'right', ['top'], label: 'WC');
      add('bath', px(0, bathW), by + rearH * 0.46, bathW, rearH * 0.54, 'right', [], label: 'Bath');
    } else {
      add('bath', px(0, bathW), by, bathW, rearH * (hasOts ? 0.70 : 1.0), 'right', ['top'], label: 'Bath+WC');
      if (hasOts) add('ots', px(0, bathW), by + rearH * 0.70, bathW, rearH * 0.30, 'none', [], label: 'OTS');
    }
    add('kitchen', px(bathW, kW), by, kW, rearH * 0.46, 'bottom', ['top'], label: 'Kitchen');
    add('master', px(bathW, kW), by + rearH * 0.46, kW, rearH * 0.54, 'bottom', [], label: 'Room');

    if (hasShop) {
      final sw = bw * 0.54;
      add('shop', px(0, sw), by + rearH, sw, frontH, 'bottom', ['bottom'], isMain: true, label: 'Shop');
      add('stair', px(sw, bw - sw), by + rearH, bw - sw, frontH, 'bottom', ['bottom'], label: floors > 1 ? 'Stair' : 'Entry');
    } else {
      final stW = floors > 1 ? (bw * 0.30).clamp(3.2, 4.5) : 0.0;
      if (stW > 0) add('stair', px(0, stW), by + rearH, stW, frontH, 'bottom', ['bottom'], label: 'Stair');
      add('living', px(stW, bw - stW), by + rearH, bw - stW, frontH, 'bottom', ['bottom'], isMain: true, label: 'Hall / Living');
    }
  }
  // ── CASE B: COMPACT MIDDLE-CLASS URBAN LAYOUT (15×30, 18×45, 21×30, etc.) ──
  else if (fi == 0) {
    final frontH = hasShop
        ? (brief.shopDepthFt).clamp(8.0, bl * 0.38)
        : ((ex['parking'] == true && bw >= 17) ? (bl * 0.30).clamp(9.5, 14.0) : (bl * 0.27).clamp(7.2, 12.0));
    final remainL = bl - frontH;
    final rearH = remainL * 0.49;
    final midH = remainL - rearH;
    final rearY = by;
    final midY = by + rearH;
    final frontY = by + rearH + midH;

    // 1. REAR BAND: Bedroom + (OTS / Separate WC / Bath) + Kitchen
    final wcW = (bw * 0.22).clamp(3.8, 5.8);
    final otsW = hasOts ? (bw * 0.16).clamp(2.8, 4.5) : 0.0;
    final bedW = (bw - wcW - otsW) * (bw >= 19 ? 0.57 : 0.54);
    final kW = max(4.2, bw - bedW - wcW - otsW);

    add('master', px(0, bedW), rearY, bedW, rearH, 'bottom', ['top', if (sb.left > 0) 'left'], label: 'Master Bed');
    if (sepWc && rearH >= 7.5) {
      add('wc', px(bedW, wcW), rearY, wcW, rearH * 0.45, 'bottom', ['top'], label: 'WC');
      add('bath', px(bedW, wcW), rearY + rearH * 0.45, wcW, rearH * 0.55, 'bottom', [], label: 'Bath');
    } else if (bothWc && rearH >= 8.0) {
      add('bath', px(bedW, wcW), rearY, wcW, rearH * 0.50, 'left', ['top'], label: 'Att. Bath');
      add('bath', px(bedW, wcW), rearY + rearH * 0.50, wcW, rearH * 0.50, 'bottom', [], label: 'C. Bath+WC');
    } else {
      add('bath', px(bedW, wcW), rearY, wcW, rearH * 0.72, 'bottom', ['top'], label: 'Bath+WC');
      add('utility', px(bedW, wcW), rearY + rearH * 0.72, wcW, rearH * 0.28, 'right', [], label: 'Wash');
    }
    if (otsW > 0) {
      add('ots', px(bedW + wcW, otsW), rearY, otsW, rearH * 0.55, 'none', [], label: 'OTS');
      add('pooja', px(bedW + wcW, otsW), rearY + rearH * 0.55, otsW, rearH * 0.45, 'bottom', [], label: ex['pooja'] == true ? 'Pooja' : 'Store');
    }
    add('kitchen', px(bedW + wcW + otsW, kW), rearY, kW, rearH, 'bottom', ['top', if (sb.right > 0) 'right'],
        label: brief.kitchenStyle == 'open' ? 'Open Kitchen' : (brief.kitchenStyle == 'parallel' ? 'Kitchen (∥)' : 'Kitchen'));

    // 2. MIDDLE BAND: Staircase (consistent stacked shaft!) + Drawing/Hall + Dining/Lobby
    final stairW = floors > 1 ? (bw * 0.24).clamp(3.6, 6.4) : 0.0;
    if (stairW > 0) {
      add('stair', px(0, stairW), midY, stairW, midH, 'right', [], label: 'Staircase');
      if (ex['lift'] == true && bw >= 20 && midH >= 8.5) {
        final lh = min(4.6, midH * 0.42);
        rooms.last.h = midH - lh;
        add('lift', px(0, stairW), midY + midH - lh, stairW, lh, 'right', [], label: 'Lift');
      }
    }
    final afterStair = bw - stairW;
    if (sepDrawing && afterStair >= 10) {
      final dW = afterStair * 0.50;
      add('living', px(stairW, dW), midY, dW, midH, 'bottom', [], label: 'Hall / Dining');
      add('drawing', px(stairW + dW, afterStair - dW), midY, afterStair - dW, midH, 'bottom', ['right'], label: 'Drawing');
    } else if (ex['courtyard'] == true && afterStair >= 12) {
      final cw = min(6.5, afterStair * 0.28);
      add('dining', px(stairW, afterStair * 0.36), midY, afterStair * 0.36, midH, 'top', [], label: 'Dining');
      add('courtyard', px(stairW + afterStair * 0.36, cw), midY, cw, midH, 'none', [], label: 'Courtyard');
      add('living', px(stairW + afterStair * 0.36 + cw, afterStair - afterStair * 0.36 - cw), midY, afterStair - afterStair * 0.36 - cw, midH, 'bottom', [], label: 'Hall');
    } else {
      add('living', px(stairW, afterStair), midY, afterStair, midH, 'bottom', [if (sb.right > 0) 'right'], label: 'Hall / Living');
    }

    // 3. FRONT BAND: Shop Shutter + Entry OR Car/Bike Parking + Drawing/Bedroom/Garden
    if (hasShop) {
      final shopW = brief.shopWidthFt.clamp(6.5, bw * 0.62);
      add('shop', px(0, shopW), frontY, shopW, frontH, 'bottom', ['bottom'], label: 'Shop (Shutter)');
      add(ex['bikeParking'] == true ? 'parking' : 'living', px(shopW, bw - shopW), frontY, bw - shopW, frontH, 'bottom', ['bottom'],
          isMain: true, label: ex['bikeParking'] == true ? 'Entry + Bike' : 'Main Entry');
    } else if (ex['parking'] == true && bw >= 17) {
      final pw = (bw * 0.45).clamp(8.0, 12.5);
      add('parking', px(0, pw), frontY, pw, frontH, 'none', ['bottom'], label: 'Car Parking');
      final rw = bw - pw;
      add(ex['study'] == true ? 'study' : (ex['garden'] == true ? 'garden' : 'drawing'), px(pw, rw), frontY, rw, frontH, 'bottom', ['bottom'],
          isMain: true, label: ex['study'] == true ? 'Study / Entry' : (ex['garden'] == true ? 'Lawn / Sitout' : 'Drawing Room'));
    } else {
      final entryW = ex['bikeParking'] == true ? (bw * 0.38).clamp(5.0, 8.0) : 0.0;
      if (entryW > 0) {
        add('parking', px(0, entryW), frontY, entryW, frontH, 'none', ['bottom'], isMain: true, label: 'Bike Porch');
      }
      final rw = bw - entryW;
      add(ex['study'] == true ? 'study' : (ex['drawing'] == true ? 'drawing' : 'bedroom'), px(entryW, rw), frontY, rw, frontH, 'bottom', ['bottom'],
          isMain: entryW == 0, label: ex['study'] == true ? 'Study / Room' : (ex['drawing'] == true ? 'Drawing Room' : (brief.bhk >= 2 ? 'Front Room' : 'Sit-out Hall')));
    }
  }
  // ── CASE C: UPPER FLOORS (1st, 2nd, 3rd Floor!) ──
  else {
    final balH = (bl * 0.14).clamp(3.2, 5.0);
    final remL = bl - balH;
    final rearH = remL * 0.50;
    final midH = remL - rearH;
    final rearY = by;
    final midY = by + rearH;
    final frontY = by + rearH + midH;

    final wcW = (bw * 0.22).clamp(3.6, 5.6);
    final otsW = hasOts ? (bw * 0.15).clamp(2.5, 4.2) : 0.0;
    final bed1W = (bw - wcW - otsW) * 0.55;
    final bed2W = max(4.2, bw - bed1W - wcW - otsW);

    add('master', px(0, bed1W), rearY, bed1W, rearH, 'bottom', ['top'], label: fi == 1 ? 'Master Bed' : 'Bedroom ${fi * 2}');
    if (sepWc && rearH >= 7.0) {
      add('wc', px(bed1W, wcW), rearY, wcW, rearH * 0.46, 'bottom', ['top'], label: 'WC');
      add('bath', px(bed1W, wcW), rearY + rearH * 0.46, wcW, rearH * 0.54, 'bottom', [], label: 'Bath');
    } else {
      add('bath', px(bed1W, wcW), rearY, wcW, rearH, 'bottom', ['top'], label: 'Bath+WC');
    }
    if (otsW > 0) add('ots', px(bed1W + wcW, otsW), rearY, otsW, rearH, 'none', [], label: 'OTS Cut');
    add('bedroom', px(bed1W + wcW + otsW, bed2W), rearY, bed2W, rearH, 'bottom', ['top'], label: 'Bedroom ${fi + 1}');

    final stairW = (bw * 0.24).clamp(3.6, 6.4);
    add('stair', px(0, stairW), midY, stairW, midH, 'right', [], label: 'Staircase');
    if (ex['lift'] == true && bw >= 20 && midH >= 8.5) {
      final lh = min(4.6, midH * 0.42);
      rooms.last.h = midH - lh;
      add('lift', px(0, stairW), midY + midH - lh, stairW, lh, 'right', [], label: 'Lift');
    }
    final afterStair = bw - stairW;
    if (afterStair >= 12) {
      add('living', px(stairW, afterStair * 0.55), midY, afterStair * 0.55, midH, 'bottom', [], label: 'Family Lounge');
      add(ex['study'] == true ? 'study' : 'guest', px(stairW + afterStair * 0.55, afterStair * 0.45), midY, afterStair * 0.45, midH, 'bottom', [],
          label: ex['study'] == true ? 'Study' : 'Kids Room');
    } else {
      add('living', px(stairW, afterStair), midY, afterStair, midH, 'bottom', [], label: 'Lounge / Hall');
    }

    add('balcony', px(0, bw * 0.72), frontY, bw * 0.72, balH, 'top', ['bottom'], label: 'Balcony');
    add(ex['pooja'] == true ? 'pooja' : 'garden', px(bw * 0.72, bw * 0.28), frontY, bw * 0.28, balH, 'top', ['bottom'],
        label: ex['pooja'] == true ? 'Pooja' : 'Planter');
  }

  // Score Vastu + NBC
  var vSum = 0, vCnt = 0, nPass = 0, nTot = 0;
  for (final r in rooms) {
    r.vastu = _evalVastu(r, plotW, plotL, brief.facing);
    if (!['ots', 'courtyard', 'garden', 'balcony', 'utility', 'lift'].contains(r.type)) {
      vSum += r.vastu!.score;
      vCnt++;
    }
    final nbc = kNbcMinFt[r.type];
    if (nbc != null) {
      nTot++;
      final area = r.w * r.h;
      final minD = min(r.w, r.h);
      // Adjust comfort threshold slightly for compact middle-class plots (≤ 650 sf)
      final compactAdj = (plotW * plotL <= 660) ? 0.62 : 0.92;
      if (area >= nbc.area * compactAdj && minD >= min(nbc.w, nbc.h) * (compactAdj + 0.08)) {
        nPass++;
        r.nbcOk = true;
        r.nbcLabel = 'Optimal (${area.round()} sq ft)';
      } else {
        r.nbcOk = false;
        r.nbcLabel = 'Compact (${area.round()} sf · rec ≥ ${(nbc.area * compactAdj).round()} sf)';
      }
    }
  }

  // RCC Columns (at structural perimeter & room line intersections)
  final cCols = bw >= 22 ? 4 : (bw >= 14 ? 3 : 2);
  final cRows = bl >= 34 ? 4 : (bl >= 22 ? 3 : 2);
  final colIn = floors >= 3 ? 12 : 9;
  final cols = <GridColumn>[];
  for (var r = 0; r < cRows; r++) {
    for (var c = 0; c < cCols; c++) {
      cols.add(GridColumn(bx + (bw * c) / (cCols - 1), by + (bl * r) / (cRows - 1), sizeIn: colIn));
    }
  }

  double floorArea = 0;
  for (final r in rooms) {
    if (r.type == 'garden' || r.type == 'courtyard' || r.type == 'ots') continue;
    floorArea += r.w * r.h * ((r.type == 'parking' || r.type == 'balcony') ? 0.65 : 1.0);
  }

  return FloorLayout(
    floorIdx: fi,
    bx: bx,
    by: by,
    bw: bw,
    bh: bl,
    rooms: rooms,
    columns: cols,
    builtUpArea: floorArea.round(),
    vastuAvg: vCnt > 0 ? (vSum / vCnt).round() : 82,
    nbcPass: nPass,
    nbcTotal: nTot,
  );
}

HousePlan _buildVariant(HouseBrief brief, String variant) {
  final b = getSetbacks(brief);
  final sb = variant == 'space'
      ? Setbacks(front: max(0.0, b.front * 0.5), rear: max(0.0, b.rear * 0.5), left: max(0.0, b.left * 0.5), right: max(0.0, b.right * 0.5))
      : b;

  final floors = <FloorLayout>[];
  var totalArea = 0, vSum = 0, nPass = 0, nTot = 0;
  for (var i = 0; i < brief.floors.clamp(1, 4); i++) {
    final fl = _buildFloor(i, brief, variant, sb);
    floors.add(fl);
    totalArea += fl.builtUpArea;
    vSum += fl.vastuAvg;
    nPass += fl.nbcPass;
    nTot += fl.nbcTotal;
  }
  final vScore = ((vSum / floors.length).round() + (variant == 'vastu' ? 8 : (variant == 'balanced' ? 2 : -2))).clamp(58, 97);
  final plotArea = (brief.width * brief.length).round();
  final coverage = ((floors.first.bw * floors.first.bh) / max(1, plotArea) * 100).round().clamp(30, 100);

  return HousePlan(
    id: variant,
    labelKey: variant == 'vastu' ? 'variantVastu' : (variant == 'space' ? 'variantSpace' : 'variantBalanced'),
    brief: brief.copy(),
    setbacks: sb,
    floors: floors,
    plotArea: plotArea,
    totalBuiltUp: totalArea,
    groundCoverage: coverage,
    vastuScore: vScore,
    nbcScore: nTot > 0 ? ((nPass / nTot) * 100).round() : 94,
    nbcPass: nPass,
    nbcTotal: nTot,
  );
}

List<HousePlan> generateAllVariants(HouseBrief brief) => [
      _buildVariant(brief, 'balanced'),
      _buildVariant(brief, 'vastu'),
      _buildVariant(brief, 'space'),
    ];

List<AiTip> buildAiTips(HousePlan plan, HouseBrief brief) {
  final tips = <AiTip>[];
  final allRooms = plan.floors.expand((f) => f.rooms).toList();
  final riskCount = allRooms.where((r) => r.vastu?.status == 'risk').length;
  if (riskCount > 0 && plan.id != 'vastu') {
    tips.add(AiTip(
      title: 'Boost Vastu score (${plan.vastuScore} → higher)',
      desc: '$riskCount space(s) sit in sub-optimal zones. Switch to Vastu Max orientation.',
      actionType: 'variant',
      actionValue: 'vastu',
    ));
  }
  if (brief.extras['ots'] != true) {
    tips.add(const AiTip(
      title: 'Add OTS shaft for natural daylight & air',
      desc: 'Essential for zero-setback plots like 15×30 & 21×30 to eliminate dampness.',
      actionType: 'extra',
      actionValue: 'ots',
    ));
  }
  if (brief.masonry == 'brick') {
    tips.add(const AiTip(
      title: 'Switch to AAC blocks (~7% total savings)',
      desc: 'Lighter walls save foundation steel, mortar, and speed up masonry by 30%.',
      actionType: 'masonry',
      actionValue: 'aac',
    ));
  }
  if (brief.floors < 2) {
    tips.add(const AiTip(
      title: 'Add 1st Floor (G+1 Duplex / Rental Income)',
      desc: 'Doubles usable area on the same land and reduces cost per sq ft by ~12%.',
      actionType: 'floors',
      actionValue: '2',
    ));
  }
  if (brief.extras['solar'] != true) {
    tips.add(const AiTip(
      title: 'Pre-lay 3 kW rooftop solar conduit',
      desc: 'Saves core-drilling later; pays back within ~3.8 years in India.',
      actionType: 'extra',
      actionValue: 'solar',
    ));
  }
  return tips.take(5).toList();
}
