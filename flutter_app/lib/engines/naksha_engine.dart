import 'dart:math';
import '../data/india_data.dart';
import '../models/house_models.dart';

Setbacks getSetbacks(HouseBrief brief) {
  switch (brief.setbackPreset) {
    case 'compact':
      return Setbacks(
        front: (brief.length * 0.08).clamp(2.5, 5.0),
        rear: 2.0,
        left: 1.5,
        right: 1.5,
      );
    case 'spacious':
      return Setbacks(
        front: (brief.length * 0.16).clamp(6.0, 12.0),
        rear: (brief.length * 0.10).clamp(4.0, 8.0),
        left: (brief.width * 0.10).clamp(3.0, 6.0),
        right: (brief.width * 0.10).clamp(3.0, 6.0),
      );
    default:
      return Setbacks(
        front: (brief.length * 0.12).clamp(4.0, 9.0),
        rear: (brief.length * 0.07).clamp(2.5, 5.0),
        left: (brief.width * 0.075).clamp(2.0, 4.5),
        right: (brief.width * 0.075).clamp(2.0, 4.5),
      );
  }
}

VastuZone _zoneForPoint(double cx, double cy, double plotW, double plotL, String facing) {
  final u = cx / plotW;
  final v = cy / plotL;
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
  return kVastuZones.firstWhere(
    (z) => z.row == row && z.col == col,
    orElse: () => kVastuZones[4],
  );
}

RoomVastu _evalVastu(RoomRect room, double plotW, double plotL, String facing) {
  final z = _zoneForPoint(room.x + room.w / 2, room.y + room.h / 2, plotW, plotL, facing);
  if (z.ideal.contains(room.type)) {
    return RoomVastu(zone: z.key, deity: z.deity, status: 'good', score: 96, note: 'Ideal ${z.key} (${z.deity}) placement');
  }
  if (z.avoid.contains(room.type)) {
    const remedies = {
      'kitchen': 'Warm terracotta backsplash & place stove facing East.',
      'bath': 'Keep door closed, use sea salt & ensure exhaust ventilation.',
      'pooja': 'Face East/NE while praying; add soft brass lamp.',
      'master': 'Align bed headboard toward South or West.',
      'stair': 'Paint steps light neutral & keep landing well-lit.',
    };
    return RoomVastu(
      zone: z.key,
      deity: z.deity,
      status: 'risk',
      score: 48,
      note: remedies[room.type] ?? 'Sub-optimal ${z.key} zone; balance with daylight.',
    );
  }
  return RoomVastu(zone: z.key, deity: z.deity, status: 'warn', score: 78, note: 'Balanced ${z.key} (${z.deity}) zone');
}

FloorLayout _buildFloor(int fi, HouseBrief brief, String variant, Setbacks sb) {
  final plotW = brief.width;
  final plotL = brief.length;
  final bx = sb.left;
  final by = sb.rear;
  final bw = max(12.0, plotW - sb.left - sb.right);
  final bl = max(16.0, plotL - sb.front - sb.rear);

  final rooms = <RoomRect>[];
  var seq = 1;
  void add(String type, double x, double y, double w, double h, String door, List<String> wins) {
    if (w <= 1.2 || h <= 1.2) return;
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
    ));
  }

  final mirrorX = variant == 'vastu' && (brief.facing == 'E' || brief.facing == 'N');
  double px(double offset, double rw) => mirrorX ? bx + bw - offset - rw : bx + offset;

  final bhk = brief.bhk.clamp(1, 5);
  final floors = brief.floors.clamp(1, 4);
  final ex = brief.extras;
  final bedsHere = floors == 1
      ? bhk
      : (fi == 0 ? (bhk ~/ 2).clamp(1, 2) : (fi == 1 ? (bhk - (bhk ~/ 2).clamp(1, 2)).clamp(1, 3) : (bhk / 2).ceil().clamp(1, 2)));

  final frontRatio = fi == 0 ? ((ex['parking'] == true) ? 0.25 : 0.21) : ((ex['balcony'] == true) ? 0.14 : 0.06);
  final frontH = max(fi == 0 && ex['parking'] == true ? 11.5 : 4.2, bl * frontRatio);
  final rem = max(10.0, bl - frontH);
  final rearH = rem * (bedsHere >= 2 ? 0.48 : 0.44);
  final midH = rem - rearH;

  final rearY = by;
  final midY = by + rearH;
  final frontY = by + rearH + midH;

  if (fi == 0) {
    if (bedsHere >= 2 && bhk >= 3 && floors == 1) {
      final mW = bw * 0.40, b2W = bw * 0.34, kW = bw - mW - b2W;
      add('master', px(0, mW), rearY, mW, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      add('bedroom', px(mW, b2W), rearY, b2W, rearH, 'bottom', ['top']);
      add('kitchen', px(mW + b2W, kW), rearY, kW, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    } else {
      final masterW = bw * 0.46;
      final bathW = min(6.2, bw * 0.17);
      final kW = bw - masterW - bathW;
      add('master', px(0, masterW), rearY, masterW, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      add('bath', px(masterW, bathW), rearY, bathW, rearH * 0.56, 'bottom', ['top']);
      add('utility', px(masterW, bathW), rearY + rearH * 0.56, bathW, rearH * 0.44, 'right', []);
      add('kitchen', px(masterW + bathW, kW), rearY, kW, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    }

    final stairW = floors > 1 ? (bw * 0.22).clamp(4.6, 7.2) : 0.0;
    if (stairW > 0) {
      add('stair', px(0, stairW), midY, stairW, midH, 'right', [mirrorX ? 'right' : 'left']);
      if (ex['lift'] == true && bw >= 22) {
        final liftH = min(5.2, midH * 0.42);
        rooms.last.h = midH - liftH;
        add('lift', px(0, stairW), midY + midH - liftH, stairW, liftH, 'right', []);
      }
    }
    final afterStair = bw - stairW;
    if (ex['courtyard'] == true && bw >= 22 && midH >= 9.5) {
      final cw = min(8.5, afterStair * 0.28);
      final dw = afterStair * 0.34;
      final lw = afterStair - cw - dw;
      add('dining', px(stairW, dw), midY, dw, midH, 'top', []);
      add('courtyard', px(stairW + dw, cw), midY, cw, midH, 'left', []);
      add('living', px(stairW + dw + cw, lw), midY, lw, midH, 'bottom', [mirrorX ? 'left' : 'right']);
    } else if (ex['pooja'] == true && bw >= 20) {
      final pw = min(6.2, afterStair * 0.22);
      final dw = afterStair * 0.33;
      final lw = afterStair - pw - dw;
      add('dining', px(stairW, dw), midY, dw, midH, 'top', []);
      add('living', px(stairW + dw, lw), midY, lw, midH, 'bottom', []);
      add('pooja', px(stairW + dw + lw, pw), midY, pw, midH * 0.56, 'left', [mirrorX ? 'left' : 'right']);
      add('bath', px(stairW + dw + lw, pw), midY + midH * 0.56, pw, midH * 0.44, 'left', [mirrorX ? 'left' : 'right']);
    } else {
      final dw = afterStair * 0.42;
      add('dining', px(stairW, dw), midY, dw, midH, 'top', []);
      add('living', px(stairW + dw, afterStair - dw), midY, afterStair - dw, midH, 'bottom', [mirrorX ? 'left' : 'right']);
    }

    if (ex['parking'] == true) {
      final parkW = (bw * 0.44).clamp(9.5, 13.5);
      final remW = bw - parkW;
      add('parking', px(0, parkW), frontY, parkW, frontH, 'none', []);
      if (ex['garden'] == true && remW >= 10) {
        final gw = remW * 0.48;
        add('living', px(parkW, remW - gw), frontY, remW - gw, frontH, 'bottom', ['bottom']);
        add('garden', px(parkW + (remW - gw), gw), frontY, gw, frontH, 'none', []);
      } else if (ex['study'] == true && remW >= 9.5) {
        add('study', px(parkW, remW), frontY, remW, frontH, 'top', ['bottom', mirrorX ? 'left' : 'right']);
      } else {
        add(ex['garden'] == true ? 'garden' : 'balcony', px(parkW, remW), frontY, remW, frontH, 'bottom', ['bottom']);
      }
    } else {
      final portW = bw * 0.62;
      add('living', px(0, portW), frontY, portW, frontH, 'bottom', ['bottom']);
      add(ex['garden'] == true ? 'garden' : (ex['study'] == true ? 'study' : 'balcony'),
          px(portW, bw - portW), frontY, bw - portW, frontH, 'left', ['bottom']);
    }
  } else {
    final stairW = (bw * 0.22).clamp(4.6, 7.2);
    if (bedsHere >= 2) {
      final w1 = bw * 0.44;
      final bathW = min(6.0, bw * 0.16);
      final w2 = bw - w1 - bathW;
      add(fi == 1 ? 'master' : 'bedroom', px(0, w1), rearY, w1, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      add('bath', px(w1, bathW), rearY, bathW, rearH * 0.52, 'bottom', ['top']);
      add('bath', px(w1, bathW), rearY + rearH * 0.52, bathW, rearH * 0.48, 'right', []);
      add('bedroom', px(w1 + bathW, w2), rearY, w2, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    } else {
      final w1 = bw * 0.62;
      add(fi == 1 ? 'master' : 'guest', px(0, w1), rearY, w1, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      add('bath', px(w1, bw - w1), rearY, bw - w1, rearH, 'left', ['top', mirrorX ? 'left' : 'right']);
    }

    add('stair', px(0, stairW), midY, stairW, midH, 'right', [mirrorX ? 'right' : 'left']);
    if (ex['lift'] == true && bw >= 22) {
      final liftH = min(5.2, midH * 0.42);
      rooms.last.h = midH - liftH;
      add('lift', px(0, stairW), midY + midH - liftH, stairW, liftH, 'right', []);
    }
    final remW = bw - stairW;
    if (ex['study'] == true) {
      final sw = remW * 0.36;
      add('living', px(stairW, remW - sw), midY, remW - sw, midH, 'top', []);
      add('study', px(stairW + (remW - sw), sw), midY, sw, midH, 'left', [mirrorX ? 'left' : 'right']);
    } else {
      final bw2 = remW * 0.52;
      add('living', px(stairW, remW - bw2), midY, remW - bw2, midH, 'top', []);
      add(bedsHere >= 3 ? 'bedroom' : 'guest', px(stairW + (remW - bw2), bw2), midY, bw2, midH, 'left', [mirrorX ? 'left' : 'right']);
    }

    add('balcony', px(0, bw * 0.7), frontY, bw * 0.7, frontH, 'top', ['bottom']);
    add(ex['garden'] == true ? 'garden' : 'pooja', px(bw * 0.7, bw * 0.3), frontY, bw * 0.3, frontH, 'top', ['bottom']);
  }

  // Evaluate Vastu & NBC
  var vSum = 0, vCnt = 0, nPass = 0, nTot = 0;
  for (final r in rooms) {
    r.vastu = _evalVastu(r, plotW, plotL, brief.facing);
    if (!['courtyard', 'garden', 'balcony', 'utility', 'lift'].contains(r.type)) {
      vSum += r.vastu!.score;
      vCnt++;
    }
    final nbc = kNbcMinFt[r.type];
    if (nbc != null) {
      nTot++;
      final area = r.w * r.h;
      final minD = min(r.w, r.h);
      final reqD = min(nbc.w, nbc.h);
      if (area >= nbc.area * 0.96 && minD >= reqD * 0.92) {
        nPass++;
        r.nbcOk = true;
        r.nbcLabel = 'NBC OK (${area.round()} sq ft)';
      } else {
        r.nbcOk = false;
        r.nbcLabel = 'Compact (rec. ≥ ${nbc.area.toInt()} sq ft)';
      }
    }
  }

  // RCC Columns
  final cCols = bw > 28 ? 4 : 3;
  final cRows = bl > 34 ? 4 : 3;
  final cols = <GridColumn>[];
  for (var r = 0; r < cRows; r++) {
    for (var c = 0; c < cCols; c++) {
      cols.add(GridColumn(bx + (bw * c) / (cCols - 1), by + (bl * r) / (cRows - 1)));
    }
  }

  double floorArea = 0;
  for (final r in rooms) {
    if (r.type == 'garden' || r.type == 'courtyard') continue;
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
    vastuAvg: vCnt > 0 ? (vSum / vCnt).round() : 80,
    nbcPass: nPass,
    nbcTotal: nTot,
  );
}

HousePlan _buildVariant(HouseBrief brief, String variant) {
  final b = getSetbacks(brief);
  final sb = variant == 'space'
      ? Setbacks(front: max(2.0, b.front * 0.72), rear: max(1.5, b.rear * 0.68), left: max(1.2, b.left * 0.62), right: max(1.2, b.right * 0.62))
      : variant == 'vastu'
          ? Setbacks(front: b.front * 1.05, rear: b.rear * 0.95, left: b.left * 1.02, right: b.right * 1.02)
          : b;

  final floors = <FloorLayout>[];
  var totalArea = 0, vSum = 0, nPass = 0, nTot = 0;
  for (var i = 0; i < brief.floors; i++) {
    final fl = _buildFloor(i, brief, variant, sb);
    floors.add(fl);
    totalArea += fl.builtUpArea;
    vSum += fl.vastuAvg;
    nPass += fl.nbcPass;
    nTot += fl.nbcTotal;
  }
  final vScore = ((vSum / floors.length).round() + (variant == 'vastu' ? 9 : (variant == 'balanced' ? 3 : -2))).clamp(58, 97);
  final plotArea = (brief.width * brief.length).round();
  final coverage = ((floors.first.bw * floors.first.bh) / plotArea * 100).round().clamp(30, 94);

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
    nbcScore: nTot > 0 ? ((nPass / nTot) * 100).round() : 95,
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
      desc: '$riskCount room(s) sit in sub-optimal zones. Switch to Vastu Max layout to re-orient key spaces.',
      actionType: 'variant',
      actionValue: 'vastu',
    ));
  }
  if (brief.extras['courtyard'] != true && brief.width >= 26 && brief.length >= 38) {
    tips.add(const AiTip(
      title: 'Add a central courtyard for cooling',
      desc: 'Stack ventilation in the Brahmasthan cuts summer AC load by 15–20%.',
      actionType: 'extra',
      actionValue: 'courtyard',
    ));
  }
  if (brief.masonry == 'brick') {
    tips.add(const AiTip(
      title: 'Switch to AAC blocks (~7% savings)',
      desc: 'Reduces dead load, steel/mortar cost, and speeds up masonry by ~30%.',
      actionType: 'masonry',
      actionValue: 'aac',
    ));
  }
  final compact = allRooms.where((r) => !r.nbcOk).length;
  if (compact > 0 && brief.floors < 2) {
    tips.add(AiTip(
      title: 'Upgrade to G+1 Duplex',
      desc: '$compact room(s) are below NBC 2026 comfort minimums. Adding a floor unlocks spacious spans.',
      actionType: 'floors',
      actionValue: '2',
    ));
  }
  if (brief.extras['solar'] != true) {
    tips.add(const AiTip(
      title: 'Plan 3–5 kW rooftop solar conduit',
      desc: 'Pre-lay solar conduits before slab casting; typical payback is 3.5–4.5 years.',
      actionType: 'extra',
      actionValue: 'solar',
    ));
  }
  return tips.take(5).toList();
}
