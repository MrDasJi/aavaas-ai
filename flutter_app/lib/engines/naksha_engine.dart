import 'dart:math';
import '../data/india_data.dart';
import '../models/house_models.dart';

Setbacks getSetbacks(HouseBrief brief) {
  final isTiny = brief.width <= 16 || brief.length <= 24;
  if (isTiny) {
    return Setbacks(
      front: brief.setbackPreset == 'spacious' ? 2.0 : (brief.setbackPreset == 'standard' ? 1.0 : 0.0),
      rear: brief.extras['ots'] == true ? 0.0 : (brief.setbackPreset == 'spacious' ? 1.5 : 0.0),
      left: 0.0,
      right: 0.0,
    );
  }
  switch (brief.setbackPreset) {
    case 'compact':
      return const Setbacks(front: 0.0, rear: 0.0, left: 0.0, right: 0.0);
    case 'spacious':
      return Setbacks(
        front: (brief.length * 0.12).clamp(3.5, 9.0),
        rear: (brief.length * 0.06).clamp(2.0, 5.0),
        left: (brief.width * 0.06).clamp(1.5, 4.0),
        right: (brief.width * 0.06).clamp(1.5, 4.0),
      );
    default:
      return Setbacks(
        front: (brief.length * 0.07).clamp(2.0, 5.0),
        rear: (brief.length * 0.04).clamp(1.0, 3.0),
        left: brief.width <= 24 ? 0.0 : (brief.width * 0.05).clamp(1.0, 3.0),
        right: brief.width <= 24 ? 0.0 : (brief.width * 0.05).clamp(1.0, 3.0),
      );
  }
}

VastuZone _zoneForPoint(double cx, double cy, double plotW, double plotL, String facing) {
  final u = cx / max(1, plotW);
  final v = cy / max(1, plotL);
  const facingMap = {'N': 0.0, 'NE': 45.0, 'E': 90.0, 'SE': 135.0, 'S': 180.0, 'SW': 225.0, 'W': 270.0, 'NW': 315.0};
  final rad = (facingMap[facing] ?? 90.0) * pi / 180.0;
  final fX = sin(rad), fY = -cos(rad);
  final rX = cos(rad), rY = sin(rad);
  final dx = (u - 0.5) * rX + (v - 0.5) * fX;
  final dy = (u - 0.5) * rY + (v - 0.5) * fY;
  final col = dx < -0.17 ? 0 : (dx > 0.17 ? 2 : 1);
  final row = dy < -0.17 ? 0 : (dy > 0.17 ? 2 : 1);
  return kVastuZones.firstWhere((z) => z.row == row && z.col == col, orElse: () => kVastuZones[4]);
}

RoomVastu evaluateRoomVastu(RoomRect room, double plotW, double plotL, String facing) {
  final z = _zoneForPoint(room.x + room.w / 2, room.y + room.h / 2, plotW, plotL, facing);
  if (z.ideal.contains(room.type) || ['ots', 'shop', 'bike'].contains(room.type)) {
    return RoomVastu(zone: z.key, deity: z.deity, status: 'good', score: 95, note: 'Ideal ${z.key} (${z.deity}) placement');
  }
  if (z.avoid.contains(room.type)) {
    const remedies = {
      'kitchen': 'Use warm terracotta backsplash & keep gas hob facing East.',
      'bath': 'Keep door shut, place sea-salt bowl & add exhaust fan.',
      'wc': 'Exhaust ventilation, neutral tiles & avoid mirror facing door.',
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

FloorLayout finalizeFloorLayout(int fi, List<RoomRect> rooms, HouseBrief brief, Setbacks sb) {
  final plotW = brief.width.clamp(10.0, 120.0);
  final plotL = brief.length.clamp(12.0, 150.0);
  final bx = sb.left;
  final by = sb.rear;
  final bw = max(9.0, plotW - sb.left - sb.right);
  final bh = max(11.0, plotL - sb.front - sb.rear);

  // HARD INVARIANT: Car parking, bike porch & commercial shop can NEVER sit on upper floors!
  if (fi > 0) {
    for (final r in rooms) {
      if (r.type == 'parking') {
        r.type = 'balcony';
        r.labelOverride = 'Front Balcony';
        r.doorWall = 'top';
      } else if (r.type == 'bike') {
        r.type = 'balcony';
        r.labelOverride = 'Sit-out Balcony';
        r.doorWall = 'top';
      } else if (r.type == 'shop') {
        r.type = 'bedroom';
        r.labelOverride = 'Front Bedroom';
        r.doorWall = 'top';
      }
    }
  }

  var vSum = 0, vCnt = 0, nPass = 0, nTot = 0;
  for (final r in rooms) {
    r.vastu = evaluateRoomVastu(r, plotW, plotL, brief.facing);
    if (!['ots', 'courtyard', 'garden', 'balcony', 'utility', 'lift'].contains(r.type)) {
      vSum += r.vastu!.score;
      vCnt++;
    }
    final nbc = kNbcMinFt[r.type];
    if (nbc != null) {
      nTot++;
      final area = r.w * r.h;
      final minD = min(r.w, r.h);
      final compactAdj = (plotW * plotL <= 660) ? 0.62 : 0.90;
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

  final cCols = bw >= 22 ? 4 : (bw >= 14 ? 3 : 2);
  final cRows = bh >= 34 ? 4 : (bh >= 22 ? 3 : 2);
  final colIn = brief.floors >= 3 ? 12 : 9;
  final cols = <GridColumn>[];
  for (var r = 0; r < cRows; r++) {
    for (var c = 0; c < cCols; c++) {
      cols.add(GridColumn(bx + (bw * c) / (cCols - 1), by + (bh * r) / (cRows - 1), sizeIn: colIn));
    }
  }

  double floorArea = 0;
  for (final r in rooms) {
    if (r.type == 'garden' || r.type == 'courtyard' || r.type == 'ots') continue;
    floorArea += r.w * r.h * ((r.type == 'parking' || r.type == 'bike' || r.type == 'balcony') ? 0.65 : 1.0);
  }

  return FloorLayout(
    floorIdx: fi,
    bx: bx,
    by: by,
    bw: bw,
    bh: bh,
    rooms: rooms,
    columns: cols,
    builtUpArea: floorArea.round(),
    vastuAvg: vCnt > 0 ? (vSum / vCnt).round() : 82,
    nbcPass: nPass,
    nbcTotal: nTot,
  );
}

FloorLayout _buildFloor(int fi, HouseBrief brief, String variant, Setbacks sb) {
  final plotW = brief.width.clamp(10.0, 120.0);
  final plotL = brief.length.clamp(12.0, 150.0);
  final bx = sb.left;
  final by = sb.rear;
  final bw = max(9.0, plotW - sb.left - sb.right);
  final bl = max(11.0, plotL - sb.front - sb.rear);

  // EXACT finished wall thickness (brick + dual-side plaster!) in feet
  final tO = brief.finishedOuterWallFt.clamp(0.25, 1.1);
  final tI = brief.finishedInnerWallFt.clamp(0.25, 0.9);

  // Clear interior bounding box after deducting Left & Right / Rear & Front outer finished walls
  final inX = bx + tO;
  final inY = by + tO;
  final inW = max(6.5, bw - 2 * tO);
  final inL = max(8.5, bl - 2 * tO);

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
    if (w < 1.6 || h < 1.6) return;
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
  double placeX(double clearOffset, double rw) => mirrorX ? (inX + inW - clearOffset - rw) : (inX + clearOffset);

  final ex = brief.extras;
  final floors = brief.floors.clamp(1, 4);
  final hasShop = fi == 0 && ex['shop'] == true && bw >= 11 && bl >= 16;
  final hasCarPark = fi == 0 && ex['parking'] == true && bw >= 16.5 && bl >= 24;
  final hasOts = ex['ots'] == true && bw >= 11 && bl >= 18;
  final sepWc = brief.washroomMode == 'separate' && bw >= 12;
  final bothWc = brief.washroomMode == 'both' && bw >= 17;
  final sepDrawing = (brief.drawingHallMode == 'separate' || ex['drawing'] == true) && bw >= 15 && bl >= 24;
  final isUltraSmall = plotW <= 14.5 || plotL <= 20;

  // ── CASE A: ULTRA-COMPACT CUSTOM PLOT (e.g. 12×18 ft!) ──
  if (isUltraSmall && fi == 0) {
    final clearRearAndFront = max(6.0, inL - tI);
    final rearH = clearRearAndFront * 0.44;
    final frontH = clearRearAndFront - rearH;
    final frontY = inY + rearH + tI;

    final colSplit = max(4.0, inW - tI);
    final leftW = (colSplit * 0.36).clamp(3.0, 5.0);
    final rightW = colSplit - leftW;

    if (sepWc && rearH >= 6.0) {
      final rh = rearH - tI;
      add('wc', placeX(0, leftW), inY, leftW, rh * 0.46, 'right', ['top'], label: 'WC');
      add('bath', placeX(0, leftW), inY + rh * 0.46 + tI, leftW, rh * 0.54, 'right', [], label: 'Bath');
    } else if (hasOts && rearH >= 6.2) {
      final rh = rearH - tI;
      add('bath', placeX(0, leftW), inY, leftW, rh * 0.70, 'right', ['top'], label: 'Bath+WC');
      add('ots', placeX(0, leftW), inY + rh * 0.70 + tI, leftW, rh * 0.30, 'none', [], label: 'OTS');
    } else {
      add('bath', placeX(0, leftW), inY, leftW, rearH, 'right', ['top'], label: 'Bath+WC');
    }

    final kr = max(4.0, rearH - tI);
    add('kitchen', placeX(leftW + tI, rightW), inY, rightW, kr * 0.46, 'bottom', ['top'], label: 'Kitchen');
    add('master', placeX(leftW + tI, rightW), inY + kr * 0.46 + tI, rightW, kr * 0.54, 'bottom', [], label: 'Room');

    if (hasShop) {
      final fw = inW - tI;
      final shopW = fw * 0.56;
      add('shop', placeX(0, shopW), frontY, shopW, frontH, 'bottom', ['bottom'], label: 'Shop');
      add(floors > 1 ? 'stair' : 'living', placeX(shopW + tI, fw - shopW), frontY, fw - shopW, frontH, 'bottom', ['bottom'], isMain: true, label: floors > 1 ? 'Stair / Entry' : 'Entry Hall');
    } else {
      final stW = floors > 1 ? (inW * 0.30).clamp(2.8, 4.0) : 0.0;
      if (stW > 0) {
        add('stair', placeX(0, stW), frontY, stW, frontH, 'bottom', ['bottom'], label: 'Stair');
        add('living', placeX(stW + tI, inW - stW - tI), frontY, inW - stW - tI, frontH, 'bottom', ['bottom'], isMain: true, label: 'Hall / Living');
      } else {
        add('living', placeX(0, inW), frontY, inW, frontH, 'bottom', ['bottom'], isMain: true, label: 'Hall / Living');
      }
    }
  }
  // ── CASE B: GROUND FLOOR (15×30, 18×45, 21×30, 30×45, etc.) WITH EXACT WALL+PLASTER MATH ──
  else if (fi == 0) {
    // 3 vertical bands -> 2 horizontal inner walls (2 * tI)
    final clearBandsL = max(8.0, inL - 2 * tI);
    final frontH = hasShop
        ? brief.shopDepthFt.clamp(7.5, clearBandsL * 0.36)
        : (hasCarPark ? (clearBandsL * 0.32).clamp(9.0, 14.0) : (clearBandsL * 0.25).clamp(6.8, 11.5));
    final remainL = clearBandsL - frontH;
    final rearH = remainL * 0.50;
    final midH = remainL - rearH;

    final rearY = inY;
    final midY = rearY + rearH + tI;
    final frontY = midY + midH + tI;

    // 1. REAR BAND: Master Bed | (Separate WC + Bath) | (OTS + Pooja) | Open Kitchen
    final rearWallsCount = hasOts ? 3 : 2;
    final rClearW = max(6.0, inW - rearWallsCount * tI);
    final wcW = (rClearW * 0.23).clamp(3.5, 5.2);
    final otsW = hasOts ? (rClearW * 0.16).clamp(2.5, 3.8) : 0.0;
    final remRear = rClearW - wcW - otsW;
    final bedW = remRear * 0.56;
    final kW = remRear - bedW;

    add('master', placeX(0, bedW), rearY, bedW, rearH, 'bottom', ['top', if (sb.left > 0) 'left'], label: 'Bedroom');
    final wcX = bedW + tI;
    if (sepWc && rearH >= 7.0) {
      final wh = rearH - tI;
      add('wc', placeX(wcX, wcW), rearY, wcW, wh * 0.44, 'bottom', ['top'], label: 'Toilet');
      add('bath', placeX(wcX, wcW), rearY + wh * 0.44 + tI, wcW, wh * 0.56, 'bottom', [], label: 'Bath');
    } else if (bothWc && rearH >= 7.5) {
      final wh = rearH - tI;
      add('bath', placeX(wcX, wcW), rearY, wcW, wh * 0.50, 'left', ['top'], label: 'Att. Bath');
      add('bath', placeX(wcX, wcW), rearY + wh * 0.50 + tI, wcW, wh * 0.50, 'bottom', [], label: 'C. Bath+WC');
    } else {
      add('bath', placeX(wcX, wcW), rearY, wcW, rearH, 'bottom', ['top'], label: 'Bath+WC');
    }
    if (otsW > 0) {
      final ox = wcX + wcW + tI;
      final oh = rearH - tI;
      add('ots', placeX(ox, otsW), rearY, otsW, oh * 0.54, 'none', [], label: 'OTS');
      add(ex['pooja'] == true ? 'pooja' : 'utility', placeX(ox, otsW), rearY + oh * 0.54 + tI, otsW, oh * 0.46, 'bottom', [], label: ex['pooja'] == true ? 'Pooja' : 'Wash');
      add('kitchen', placeX(ox + otsW + tI, kW), rearY, kW, rearH, 'bottom', ['top', if (sb.right > 0) 'right'],
          label: brief.kitchenStyle == 'open' ? 'Open Kitchen' : (brief.kitchenStyle == 'parallel' ? 'Kitchen (∥)' : 'Kitchen'));
    } else {
      add('kitchen', placeX(wcX + wcW + tI, kW), rearY, kW, rearH, 'bottom', ['top', if (sb.right > 0) 'right'],
          label: brief.kitchenStyle == 'open' ? 'Open Kitchen' : 'Kitchen');
    }

    // 2. MIDDLE BAND: External/Corner Staircase | Living/Dining | Drawing (optional)
    final stairW = floors > 1 ? (inW * 0.22).clamp(3.0, 5.5) : 0.0;
    if (stairW > 0) {
      add('stair', placeX(0, stairW), midY, stairW, midH, 'right', [], label: 'Staircase');
    }
    final afterStairX = stairW > 0 ? (stairW + tI) : 0.0;
    final afterStairW = max(5.0, inW - afterStairX);
    if (sepDrawing && afterStairW >= 10) {
      final dw = (afterStairW - tI) * 0.52;
      add('living', placeX(afterStairX, dw), midY, dw, midH, 'bottom', [], label: 'Living & Dining');
      add('drawing', placeX(afterStairX + dw + tI, afterStairW - tI - dw), midY, afterStairW - tI - dw, midH, 'bottom', ['right'], label: 'Drawing');
    } else {
      add('living', placeX(afterStairX, afterStairW), midY, afterStairW, midH, 'bottom', [if (sb.right > 0) 'right'], label: 'Living & Dining');
    }

    // 3. FRONT BAND — EXACT 3-WALL SPLIT:
    // Left wall (tO) + Left Room + Middle wall (tI) + Right Room + Right wall (tO) == plotW!
    final front2ClearW = max(6.0, inW - tI);
    if (hasShop && hasCarPark) {
      // EXACT user example: 21ft -> Left Car Parking + Middle wall + Right Shop!
      final parkW = (front2ClearW * 0.50).clamp(7.5, front2ClearW - 6.5);
      final shopW = front2ClearW - parkW;
      add('parking', placeX(0, parkW), frontY, parkW, frontH, 'none', ['bottom'], label: 'Car Parking');
      add('shop', placeX(parkW + tI, shopW), frontY, shopW, frontH, 'bottom', ['bottom'], label: 'Small Shop');
    } else if (hasShop) {
      final shopW = brief.shopWidthFt.clamp(6.0, front2ClearW * 0.62);
      final entryW = front2ClearW - shopW;
      add(ex['bikeParking'] == true ? 'bike' : 'living', placeX(0, entryW), frontY, entryW, frontH, 'bottom', ['bottom'],
          isMain: true, label: ex['bikeParking'] == true ? 'Bike / Entry' : 'Main Entry');
      add('shop', placeX(entryW + tI, shopW), frontY, shopW, frontH, 'bottom', ['bottom'], label: 'Small Shop');
    } else if (hasCarPark) {
      final parkW = (front2ClearW * 0.48).clamp(8.0, 12.0);
      final remW = front2ClearW - parkW;
      add('parking', placeX(0, parkW), frontY, parkW, frontH, 'none', ['bottom'], label: 'Car Parking');
      add(ex['garden'] == true ? 'garden' : 'drawing', placeX(parkW + tI, remW), frontY, remW, frontH, 'bottom', ['bottom'],
          isMain: true, label: ex['garden'] == true ? 'Garden / Sitout' : 'Drawing Room');
    } else {
      final hasBike = ex['bikeParking'] == true;
      if (hasBike) {
        final bW = (front2ClearW * 0.36).clamp(4.0, 7.0);
        add('bike', placeX(0, bW), frontY, bW, frontH, 'none', ['bottom'], label: 'Bike Porch');
        add('drawing', placeX(bW + tI, front2ClearW - bW), frontY, front2ClearW - bW, frontH, 'bottom', ['bottom'], isMain: true, label: 'Main Hall');
      } else {
        add('drawing', placeX(0, inW), frontY, inW, frontH, 'bottom', ['bottom'], isMain: true, label: 'Drawing / Entry');
      }
    }
  }
  // ── CASE C: UPPER FLOORS (1st, 2nd, 3rd Floor) — ZERO CAR PARKING, ZERO SHOP! ──
  else {
    final clearBandsL = max(8.0, inL - 2 * tI);
    final balH = (clearBandsL * 0.16).clamp(3.2, 4.6);
    final remL = clearBandsL - balH;
    final rearH = remL * 0.46;
    final midH = remL - rearH;

    final rearY = inY;
    final midY = rearY + rearH + tI;
    final frontY = midY + midH + tI;

    // Rear Band: Master/Bed 2 | Separate WC+Bath | OTS | Open Kitchen / Bed
    final rWalls = hasOts ? 3 : 2;
    final rClearW = max(6.0, inW - rWalls * tI);
    final wcW = (rClearW * 0.23).clamp(3.5, 5.2);
    final otsW = hasOts ? (rClearW * 0.16).clamp(2.5, 3.8) : 0.0;
    final remRear = rClearW - wcW - otsW;
    final b1W = remRear * 0.56;
    final b2W = remRear - b1W;

    add('master', placeX(0, b1W), rearY, b1W, rearH, 'bottom', ['top'], label: fi == 1 ? 'Bedroom 2' : 'Bedroom ${fi * 2}');
    final wcX = b1W + tI;
    if (sepWc && rearH >= 7.0) {
      final wh = rearH - tI;
      add('wc', placeX(wcX, wcW), rearY, wcW, wh * 0.44, 'bottom', ['top'], label: 'Toilet');
      add('bath', placeX(wcX, wcW), rearY + wh * 0.44 + tI, wcW, wh * 0.56, 'bottom', [], label: 'Bath');
    } else {
      add('bath', placeX(wcX, wcW), rearY, wcW, rearH, 'bottom', ['top'], label: 'Bath+WC');
    }
    if (otsW > 0) {
      final ox = wcX + wcW + tI;
      add('ots', placeX(ox, otsW), rearY, otsW, rearH, 'none', [], label: 'OTS Cut');
      add(fi == 1 ? 'kitchen' : 'bedroom', placeX(ox + otsW + tI, b2W), rearY, b2W, rearH, 'bottom', ['top'],
          label: fi == 1 ? 'Kitchen' : 'Bedroom ${fi + 2}');
    } else {
      add(fi == 1 ? 'kitchen' : 'bedroom', placeX(wcX + wcW + tI, b2W), rearY, b2W, rearH, 'bottom', ['top'],
          label: fi == 1 ? 'Kitchen' : 'Bedroom ${fi + 2}');
    }

    // Middle Band: Staircase (aligned with GF!) | Family Living Lounge | Bedroom 1
    final stairW = (inW * 0.22).clamp(3.0, 5.5);
    add('stair', placeX(0, stairW), midY, stairW, midH, 'right', [], label: 'Staircase');
    final remW = max(5.0, inW - stairW - 2 * tI);
    final livW = remW * 0.54;
    final bed1W = remW - livW;
    add('living', placeX(stairW + tI, livW), midY, livW, midH, 'bottom', [], label: 'Living Room');
    add(ex['study'] == true ? 'study' : 'bedroom', placeX(stairW + tI + livW + tI, bed1W), midY, bed1W, midH, 'bottom', [],
        label: ex['study'] == true ? 'Study Room' : 'Bedroom 1');

    // Front Band: Front Balcony (NO CAR PARKING, NO SHOP!) + Sit-out / Pooja
    final fw = max(5.0, inW - tI);
    add('balcony', placeX(0, fw * 0.68), frontY, fw * 0.68, balH, 'top', ['bottom'], label: 'Front Balcony');
    add(ex['pooja'] == true ? 'pooja' : 'garden', placeX(fw * 0.68 + tI, fw * 0.32), frontY, fw * 0.32, balH, 'top', ['bottom'],
        label: ex['pooja'] == true ? 'Pooja' : 'Planter');
  }

  return finalizeFloorLayout(fi, rooms, brief, sb);
}

HousePlan _buildVariant(HouseBrief brief, String variant) {
  final sb = variant == 'space' ? const Setbacks(front: 0, rear: 0, left: 0, right: 0) : getSetbacks(brief);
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

/// Converts user's hand-crafted Floor Plan Creator rooms directly into a full scored HousePlan
/// alongside 2 AI-suggested optimized alternatives!
List<HousePlan> buildVariantsFromCustom(HouseBrief brief, List<List<RoomRect>> customFloors) {
  final sb = const Setbacks(front: 0, rear: 0, left: 0, right: 0);
  final floors = <FloorLayout>[];
  var totalArea = 0, vSum = 0, nPass = 0, nTot = 0;
  for (var fi = 0; fi < customFloors.length; fi++) {
    final copied = customFloors[fi].map((r) => r.copy()).toList();
    final fl = finalizeFloorLayout(fi, copied, brief, sb);
    floors.add(fl);
    totalArea += fl.builtUpArea;
    vSum += fl.vastuAvg;
    nPass += fl.nbcPass;
    nTot += fl.nbcTotal;
  }
  final plotArea = (brief.width * brief.length).round();
  final customPlan = HousePlan(
    id: 'custom',
    labelKey: 'My Custom',
    brief: brief.copy()..floors = customFloors.length,
    setbacks: sb,
    floors: floors,
    plotArea: plotArea,
    totalBuiltUp: totalArea,
    groundCoverage: 100,
    vastuScore: (vSum / max(1, floors.length)).round().clamp(50, 99),
    nbcScore: nTot > 0 ? ((nPass / nTot) * 100).round() : 95,
    nbcPass: nPass,
    nbcTotal: nTot,
    title: 'My Custom Plan',
  );
  return [customPlan, _buildVariant(brief, 'balanced'), _buildVariant(brief, 'vastu')];
}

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
      desc: 'Essential for narrow zero-setback plots (15×30, 21×30) to prevent dampness.',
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
      title: 'Add 1st Floor (Independent Rental / Duplex)',
      desc: 'Doubles usable area on the same land (GF shop/parking, FF 2BHK + balcony!).',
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
