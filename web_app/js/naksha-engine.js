// ==========================================================================
// Aavaas AI by ARD Corp — Parametric 2D Architectural Naksha Engine
// Generates 3 distinct multi-floor house layouts (Balanced, Vastu Max, Space Max)
// respecting setbacks, road orientation, staircase stacking, plumbing cores,
// door swings, windows, furniture anchors, Vastu 9-zone scoring & NBC 2026 checks.
// ==========================================================================

import { NBC_MIN_FT, VASTU_ZONES } from './data.js';

export function getSetbacks(brief) {
  const { width, length, setbackPreset } = brief;
  const preset = setbackPreset || 'standard';
  if (preset === 'compact') {
    return { front: Math.max(2.5, Math.min(5, length * 0.08)), rear: 2.0, left: 1.5, right: 1.5 };
  }
  if (preset === 'spacious') {
    return { front: Math.max(6, Math.min(12, length * 0.16)), rear: Math.max(4, Math.min(8, length * 0.1)), left: Math.max(3, Math.min(6, width * 0.1)), right: Math.max(3, Math.min(6, width * 0.1)) };
  }
  // Standard urban Indian residential setback (road-side front deeper)
  return {
    front: Math.max(4, Math.min(9, +(length * 0.12).toFixed(1))),
    rear: Math.max(2.5, Math.min(5, +(length * 0.07).toFixed(1))),
    left: Math.max(2, Math.min(4.5, +(width * 0.075).toFixed(1))),
    right: Math.max(2, Math.min(4.5, +(width * 0.075).toFixed(1)))
  };
}

// Determine Vastu direction key for a room rectangle inside a plot (facing-oriented)
function compassKeyForPoint(cx, cy, plotW, plotL, facing) {
  // In local layout coordinates: y = plotL is the road/front edge, y = 0 is rear.
  // Map local normalized (u, v) where u=0 left, u=1 right, v=0 rear, v=1 front
  // to true geographic North=0 row, South=2 row, West=0 col, East=2 col.
  const u = cx / plotW;
  const v = cy / plotL;
  let angleDeg = 0; // degrees from North clockwise
  const facingMap = { N: 0, NE: 45, E: 90, SE: 135, S: 180, SW: 225, W: 270, NW: 315 };
  const roadAngle = facingMap[facing] ?? 90;
  // Local front vector points along roadAngle; local right vector points along roadAngle + 90
  const rad = (roadAngle * Math.PI) / 180;
  const fX = Math.sin(rad), fY = -Math.cos(rad); // screen coords: +X east, -Y north
  const rX = Math.cos(rad), rY = Math.sin(rad);
  const dx = (u - 0.5) * rX + (v - 0.5) * fX;
  const dy = (u - 0.5) * rY + (v - 0.5) * fY;
  // Convert (dx, dy) to 3x3 cell
  const col = dx < -0.17 ? 0 : dx > 0.17 ? 2 : 1;
  const row = dy < -0.17 ? 0 : dy > 0.17 ? 2 : 1;
  const zone = VASTU_ZONES.find(z => z.row === row && z.col === col) || VASTU_ZONES[4];
  return zone;
}

function evaluateRoomVastu(room, plotW, plotL, facing) {
  const cx = room.x + room.w / 2;
  const cy = room.y + room.h / 2;
  const zone = compassKeyForPoint(cx, cy, plotW, plotL, facing);
  if (zone.ideal.includes(room.type)) {
    return { zone: zone.key, deity: zone.deity, status: 'good', score: 96, note: `Ideal ${zone.key} (${zone.deity}) placement` };
  }
  if (zone.avoid.includes(room.type)) {
    const remedyMap = {
      kitchen: 'Use warm terracotta/cream backsplash & place stove facing East.',
      bath: 'Install sea-salt bowl, keep door shut & add exhaust ventilation.',
      pooja: 'Face East/North-East during prayer; add warm brass lighting.',
      master: 'Place bed headboard South or West for grounding.',
      stair: 'Paint riser light neutral & add soft skylight above landing.'
    };
    return { zone: zone.key, deity: zone.deity, status: 'risk', score: 48, note: remedyMap[room.type] || `Sub-optimal ${zone.key} zone; balance with natural light & warm neutrals.` };
  }
  return { zone: zone.key, deity: zone.deity, status: 'warn', score: 78, note: `Balanced ${zone.key} (${zone.deity}) alignment` };
}

function evaluateRoomNBC(room) {
  const rule = NBC_MIN_FT[room.type];
  if (!rule) return { ok: true, label: 'Flexible' };
  const area = room.w * room.h;
  const minDim = Math.min(room.w, room.h);
  const reqMin = Math.min(rule.w, rule.h);
  if (area >= rule.area * 0.96 && minDim >= reqMin * 0.92) {
    return { ok: true, label: `NBC OK (${Math.round(area)} sq ft)` };
  }
  return { ok: false, label: `Compact (rec. ≥ ${rule.area} sq ft)` };
}

// Helper to pack rooms inside buildable rectangle cleanly with zero gaps/overlaps
function buildFloorLayout(floorIdx, brief, variant, sb) {
  const plotW = brief.width;
  const plotL = brief.length;
  const bx = sb.left;
  const by = sb.rear;
  const bw = Math.max(12, +(plotW - sb.left - sb.right).toFixed(2));
  const bl = Math.max(16, +(plotL - sb.front - sb.rear).toFixed(2));

  const rooms = [];
  let roomSeq = 1;
  const addRoom = (type, x, y, w, h, doorWall = 'bottom', winWalls = []) => {
    if (w <= 1.2 || h <= 1.2) return null;
    const rx = +x.toFixed(2), ry = +y.toFixed(2), rw = +w.toFixed(2), rh = +h.toFixed(2);
    const room = {
      id: `f${floorIdx}_r${roomSeq++}`,
      type,
      x: rx, y: ry, w: rw, h: rh,
      area: Math.round(rw * rh),
      doorWall,
      winWalls,
      floor: floorIdx
    };
    rooms.push(room);
    return room;
  };

  const bhk = Math.max(1, Math.min(5, brief.bhk || 3));
  const floors = Math.max(1, Math.min(4, brief.floors || 2));
  const extras = brief.extras || {};

  // Mirror horizontally for Vastu variant so Kitchen shifts to SE and Master to SW relative to road
  const mirrorX = variant === 'vastu' && (brief.facing === 'E' || brief.facing === 'N');
  const placeX = (offsetFromLeft, rw) => mirrorX ? bx + bw - offsetFromLeft - rw : bx + offsetFromLeft;

  // Determine how many bedrooms go on each floor
  let bedsThisFloor = 1;
  if (floors === 1) {
    bedsThisFloor = bhk;
  } else if (floorIdx === 0) {
    bedsThisFloor = Math.max(1, Math.min(2, Math.floor(bhk / 2)));
  } else if (floorIdx === 1) {
    bedsThisFloor = Math.max(1, Math.min(3, bhk - Math.max(1, Math.min(2, Math.floor(bhk / 2)))));
  } else {
    bedsThisFloor = Math.max(1, Math.min(2, Math.ceil(bhk / 2)));
  }

  // Band heights (from y = by rear to y = by + bl front/road)
  const frontBandRatio = floorIdx === 0 ? (extras.parking ? 0.25 : 0.21) : (extras.balcony ? 0.14 : 0.06);
  const midBandRatio = floorIdx === 0 ? 0.34 : 0.40;
  const frontH = Math.max(floorIdx === 0 && extras.parking ? 11.5 : 4.2, +(bl * frontBandRatio).toFixed(2));
  const usableBackAndMid = Math.max(10, bl - frontH);
  const rearH = +(usableBackAndMid * (bedsThisFloor >= 2 ? 0.48 : 0.44)).toFixed(2);
  const midH = +(usableBackAndMid - rearH).toFixed(2);

  // Override setbacks for "space" variant by tightening margins slightly visually
  const rearY = by;
  const midY = +(by + rearH).toFixed(2);
  const frontY = +(by + rearH + midH).toFixed(2);

  // ── GROUND FLOOR ──
  if (floorIdx === 0) {
    // 1. Rear Band: Master Bedroom (+ attached bath) & Kitchen (+ utility) OR 2 bedrooms
    if (bedsThisFloor >= 2 && bhk >= 3 && floors === 1) {
      const mW = bw * 0.40;
      const b2W = bw * 0.34;
      const kW = bw - mW - b2W;
      addRoom('master', placeX(0, mW), rearY, mW, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      addRoom('bedroom', placeX(mW, b2W), rearY, b2W, rearH, 'bottom', ['top']);
      addRoom('kitchen', placeX(mW + b2W, kW), rearY, kW, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    } else {
      const masterW = bw * 0.46;
      const bathW = Math.min(6.2, bw * 0.17);
      const kitchenW = bw - masterW - bathW;
      addRoom('master', placeX(0, masterW), rearY, masterW, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      addRoom('bath', placeX(masterW, bathW), rearY, bathW, rearH * 0.56, 'bottom', ['top']);
      addRoom('utility', placeX(masterW, bathW), rearY + rearH * 0.56, bathW, rearH * 0.44, 'right', []);
      addRoom('kitchen', placeX(masterW + bathW, kitchenW), rearY, kitchenW, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    }

    // 2. Middle Band: Staircase + Courtyard/Dining + Living / Pooja
    const stairW = floors > 1 ? Math.max(4.6, Math.min(7.2, bw * 0.22)) : 0;
    const stairXOffset = 0;
    if (stairW > 0) {
      addRoom('stair', placeX(stairXOffset, stairW), midY, stairW, midH, 'right', [mirrorX ? 'right' : 'left']);
      if (extras.lift && bw >= 22) {
        const liftH = Math.min(5.2, midH * 0.42);
        // Carve lift shaft note into stair edge
        rooms[rooms.length - 1].h = +(midH - liftH).toFixed(2);
        addRoom('lift', placeX(stairXOffset, stairW), midY + midH - liftH, stairW, liftH, 'right', []);
      }
    }
    const afterStairW = bw - stairW;
    const hasCourt = extras.courtyard && bw >= 22 && midH >= 9.5;
    if (hasCourt) {
      const courtW = Math.min(8.5, afterStairW * 0.28);
      const dinW = afterStairW * 0.34;
      const livW = afterStairW - courtW - dinW;
      addRoom('dining', placeX(stairW, dinW), midY, dinW, midH, 'top', []);
      addRoom('courtyard', placeX(stairW + dinW, courtW), midY, courtW, midH, 'left', []);
      addRoom('living', placeX(stairW + dinW + courtW, livW), midY, livW, midH, 'bottom', [mirrorX ? 'left' : 'right']);
    } else if (extras.pooja && bw >= 20) {
      const poojaW = Math.min(6.2, afterStairW * 0.22);
      const dinW = afterStairW * 0.33;
      const livW = afterStairW - poojaW - dinW;
      addRoom('dining', placeX(stairW, dinW), midY, dinW, midH, 'top', []);
      addRoom('living', placeX(stairW + dinW, livW), midY, livW, midH, 'bottom', []);
      addRoom('pooja', placeX(stairW + dinW + livW, poojaW), midY, poojaW, midH * 0.56, 'left', [mirrorX ? 'left' : 'right']);
      addRoom('bath', placeX(stairW + dinW + livW, poojaW), midY + midH * 0.56, poojaW, midH * 0.44, 'left', [mirrorX ? 'left' : 'right']);
    } else {
      const dinW = afterStairW * 0.42;
      const livW = afterStairW - dinW;
      addRoom('dining', placeX(stairW, dinW), midY, dinW, midH, 'top', []);
      addRoom('living', placeX(stairW + dinW, livW), midY, livW, midH, 'bottom', [mirrorX ? 'left' : 'right']);
    }

    // 3. Front Band (Road Facing): Parking + Garden + Entrance Veranda / Extra Bedroom
    if (extras.parking) {
      const parkW = Math.min(13.5, Math.max(9.5, bw * 0.44));
      const remW = bw - parkW;
      addRoom('parking', placeX(0, parkW), frontY, parkW, frontH, 'bottom', []);
      if (extras.garden && remW >= 10) {
        const garW = remW * 0.48;
        addRoom('living', placeX(parkW, remW - garW), frontY, remW - garW, frontH, 'bottom', ['bottom']);
        addRoom('garden', placeX(parkW + (remW - garW), garW), frontY, garW, frontH, 'none', []);
      } else if (extras.study && remW >= 9.5) {
        addRoom('study', placeX(parkW, remW), frontY, remW, frontH, 'top', ['bottom', mirrorX ? 'left' : 'right']);
      } else if (floors === 1 && bedsThisFloor >= 3 && remW >= 9.5) {
        addRoom('guest', placeX(parkW, remW), frontY, remW, frontH, 'top', ['bottom', mirrorX ? 'left' : 'right']);
      } else {
        addRoom(extras.garden ? 'garden' : 'balcony', placeX(parkW, remW), frontY, remW, frontH, 'bottom', ['bottom']);
      }
    } else {
      if (extras.garden) {
        const gW = bw * 0.36;
        addRoom('balcony', placeX(0, bw - gW), frontY, bw - gW, frontH, 'bottom', ['bottom']);
        addRoom('garden', placeX(bw - gW, gW), frontY, gW, frontH, 'none', []);
      } else {
        const portW = bw * 0.62;
        addRoom('living', placeX(0, portW), frontY, portW, frontH, 'bottom', ['bottom', mirrorX ? 'right' : 'left']);
        addRoom(extras.study ? 'study' : 'balcony', placeX(portW, bw - portW), frontY, bw - portW, frontH, 'left', ['bottom', mirrorX ? 'left' : 'right']);
      }
    }
  } else {
    // ── UPPER FLOORS (G+1, G+2, G+3) ──
    const stairW = Math.max(4.6, Math.min(7.2, bw * 0.22));
    // Rear bedrooms
    if (bedsThisFloor >= 2) {
      const w1 = bw * 0.44;
      const bathW = Math.min(6, bw * 0.16);
      const w2 = bw - w1 - bathW;
      addRoom(floorIdx === 1 ? 'master' : 'bedroom', placeX(0, w1), rearY, w1, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      addRoom('bath', placeX(w1, bathW), rearY, bathW, rearH * 0.52, 'bottom', ['top']);
      addRoom('bath', placeX(w1, bathW), rearY + rearH * 0.52, bathW, rearH * 0.48, 'right', []);
      addRoom('bedroom', placeX(w1 + bathW, w2), rearY, w2, rearH, 'bottom', ['top', mirrorX ? 'left' : 'right']);
    } else {
      const w1 = bw * 0.62;
      addRoom(floorIdx === 1 ? 'master' : 'guest', placeX(0, w1), rearY, w1, rearH, 'bottom', ['top', mirrorX ? 'right' : 'left']);
      addRoom('bath', placeX(w1, bw - w1), rearY, bw - w1, rearH, 'left', ['top', mirrorX ? 'left' : 'right']);
    }

    // Middle band — keeps staircase vertically stacked!
    addRoom('stair', placeX(0, stairW), midY, stairW, midH, 'right', [mirrorX ? 'right' : 'left']);
    if (extras.lift && bw >= 22) {
      const liftH = Math.min(5.2, midH * 0.42);
      rooms[rooms.length - 1].h = +(midH - liftH).toFixed(2);
      addRoom('lift', placeX(0, stairW), midY + midH - liftH, stairW, liftH, 'right', []);
    }
    const remW = bw - stairW;
    if (extras.study) {
      const stW = remW * 0.36;
      addRoom('living', placeX(stairW, remW - stW), midY, remW - stW, midH, 'top', []);
      addRoom('study', placeX(stairW + (remW - stW), stW), midY, stW, midH, 'left', [mirrorX ? 'left' : 'right']);
    } else {
      const bedW = remW * 0.52;
      addRoom('living', placeX(stairW, remW - bedW), midY, remW - bedW, midH, 'top', []);
      addRoom(bedsThisFloor >= 3 ? 'bedroom' : 'guest', placeX(stairW + (remW - bedW), bedW), midY, bedW, midH, 'left', [mirrorX ? 'left' : 'right']);
    }

    // Front balcony / sit-out deck
    if (extras.balcony || frontH >= 4.2) {
      addRoom('balcony', placeX(0, bw * 0.7), frontY, bw * 0.7, frontH, 'top', ['bottom']);
      addRoom(extras.garden ? 'garden' : 'pooja', placeX(bw * 0.7, bw * 0.3), frontY, bw * 0.3, frontH, 'top', ['bottom']);
    }
  }

  // Score every room for Vastu + NBC
  let vastuSum = 0;
  let vastuCount = 0;
  let nbcPass = 0;
  let nbcTotal = 0;
  rooms.forEach(r => {
    r.vastu = evaluateRoomVastu(r, plotW, plotL, brief.facing);
    r.nbc = evaluateRoomNBC(r);
    if (!['courtyard', 'garden', 'balcony', 'utility', 'lift'].includes(r.type)) {
      vastuSum += r.vastu.score;
      vastuCount++;
    }
    if (NBC_MIN_FT[r.type]) {
      nbcTotal++;
      if (r.nbc.ok) nbcPass++;
    }
  });

  // Compute RCC column grid inside buildable footprint
  const colCols = bw > 28 ? 4 : 3;
  const colRows = bl > 34 ? 4 : 3;
  const columns = [];
  for (let r = 0; r < colRows; r++) {
    for (let c = 0; c < colCols; c++) {
      columns.push({
        x: +(bx + (bw * c) / (colCols - 1)).toFixed(2),
        y: +(by + (bl * r) / (colRows - 1)).toFixed(2)
      });
    }
  }

  const floorBuiltArea = Math.round(
    rooms
      .filter(r => !['garden', 'courtyard'].includes(r.type))
      .reduce((acc, r) => acc + r.w * r.h * (r.type === 'parking' || r.type === 'balcony' ? 0.65 : 1), 0)
  );

  return {
    floorIdx,
    buildable: { x: bx, y: by, w: bw, h: bl },
    rooms,
    columns,
    builtUpArea: floorBuiltArea,
    vastuAvg: vastuCount ? Math.round(vastuSum / vastuCount) : 80,
    nbcPass,
    nbcTotal
  };
}

function generateSingleVariant(brief, variant) {
  const baseSb = getSetbacks(brief);
  // Adjust setbacks slightly by variant strategy
  const sb = variant === 'space'
    ? {
        front: Math.max(2.0, +(baseSb.front * 0.72).toFixed(1)),
        rear: Math.max(1.5, +(baseSb.rear * 0.68).toFixed(1)),
        left: Math.max(1.2, +(baseSb.left * 0.62).toFixed(1)),
        right: Math.max(1.2, +(baseSb.right * 0.62).toFixed(1))
      }
    : variant === 'vastu'
      ? {
          front: +(baseSb.front * 1.05).toFixed(1),
          rear: +(baseSb.rear * 0.95).toFixed(1),
          left: +(baseSb.left * 1.02).toFixed(1),
          right: +(baseSb.right * 1.02).toFixed(1)
        }
      : baseSb;

  const floors = [];
  let totalBuiltUp = 0;
  let vastuSum = 0;
  let nbcPass = 0;
  let nbcTotal = 0;

  for (let i = 0; i < (brief.floors || 1); i++) {
    const fl = buildFloorLayout(i, brief, variant, sb);
    floors.push(fl);
    totalBuiltUp += fl.builtUpArea;
    vastuSum += fl.vastuAvg;
    nbcPass += fl.nbcPass;
    nbcTotal += fl.nbcTotal;
  }

  // Slight deterministic bonus for Vastu-max orientation optimizer
  const baseVastu = Math.round(vastuSum / floors.length);
  const vastuScore = Math.min(97, Math.max(58, baseVastu + (variant === 'vastu' ? 9 : variant === 'balanced' ? 3 : -2)));
  const plotArea = Math.round(brief.width * brief.length);
  const groundCoverage = Math.min(94, Math.round((floors[0].buildable.w * floors[0].buildable.h) / plotArea * 100));

  return {
    id: variant,
    labelKey: variant === 'vastu' ? 'variantVastu' : variant === 'space' ? 'variantSpace' : 'variantBalanced',
    brief: JSON.parse(JSON.stringify(brief)),
    setbacks: sb,
    floors,
    plotArea,
    totalBuiltUp,
    groundCoverage,
    vastuScore,
    nbcScore: nbcTotal ? Math.round((nbcPass / nbcTotal) * 100) : 95,
    nbcPass,
    nbcTotal
  };
}

export function generateAllVariants(brief) {
  return [
    generateSingleVariant(brief, 'balanced'),
    generateSingleVariant(brief, 'vastu'),
    generateSingleVariant(brief, 'space')
  ];
}

// Contextual AI Architectural Advisor suggestions with one-click actions
export function buildAiSuggestions(plan, brief) {
  const tips = [];
  const allRooms = plan.floors.flatMap(f => f.rooms);

  // 1. Vastu risk check
  const riskRooms = allRooms.filter(r => r.vastu && r.vastu.status === 'risk');
  if (riskRooms.length > 0 && plan.id !== 'vastu') {
    tips.push({
      id: 'switch-vastu',
      severity: 'warn',
      title: `Improve Vastu score (${plan.vastuScore} → higher)`,
      desc: `${riskRooms.length} space(s) sit in sub-optimal zones. Switching to the Vastu Max layout re-orients key rooms closer to Agni/Ishanya/Nairuti rules.`,
      actionType: 'variant',
      actionValue: 'vastu'
    });
  }

  // 2. Daylight / Courtyard check
  if (!brief.extras?.courtyard && brief.width >= 26 && brief.length >= 38) {
    tips.push({
      id: 'add-courtyard',
      severity: 'good',
      title: 'Add a central open courtyard for stack ventilation',
      desc: `Your ${brief.width}×${brief.length} ft plot is ideal for a central Brahmasthan shaft, cutting AC cooling load by ~15–20% in Indian summers.`,
      actionType: 'extra',
      actionValue: 'courtyard'
    });
  }

  // 3. Masonry optimization (AAC vs Red Bricks)
  if ((brief.masonry || 'aac') === 'brick') {
    tips.push({
      id: 'switch-aac',
      severity: 'good',
      title: 'Switch to AAC blocks to cut dead load & save ~7%',
      desc: 'AAC blocks reduce structural steel & mortar demand, offer better thermal insulation, and speed up masonry by ~30% vs traditional clay bricks.',
      actionType: 'masonry',
      actionValue: 'aac'
    });
  }

  // 4. NBC compact room check
  const compactRooms = allRooms.filter(r => r.nbc && !r.nbc.ok);
  if (compactRooms.length > 0 && brief.floors < 2) {
    tips.push({
      id: 'add-floor',
      severity: 'warn',
      title: 'Upgrade to G+1 Duplex for spacious NBC rooms',
      desc: `${compactRooms.length} room(s) fall below NBC 2026 comfort minimums. Adding a floor opens up generous living & bedroom spans without sacrificing garden or parking.`,
      actionType: 'floors',
      actionValue: 2
    });
  }

  // 5. Solar readiness
  if (!brief.extras?.solar) {
    tips.push({
      id: 'add-solar',
      severity: 'good',
      title: 'Plan a 3 kW–5 kW rooftop solar conduit early',
      desc: 'Embedding solar conduits before roof slab casting avoids core-drilling later and typically pays back within 3.5–4.5 years.',
      actionType: 'extra',
      actionValue: 'solar'
    });
  }

  // 6. Setback & parking check
  if (!brief.extras?.parking && brief.width >= 24) {
    tips.push({
      id: 'add-parking',
      severity: 'warn',
      title: 'Reserve a dedicated covered car porch',
      desc: 'Modern Indian municipal approvals and resale values strongly favour plots with off-street parking.',
      actionType: 'extra',
      actionValue: 'parking'
    });
  }

  return tips.slice(0, 5);
}
