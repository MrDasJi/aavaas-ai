// ==========================================================================
// Aavaas AI by ARD Corp — CAD-Grade 2D SVG Naksha & Front Elevation Renderer
// Theme-aware, interactive room selection, furniture symbols, door swings,
// Vastu 9-zone grid, RCC column grid, sun path, and ARD Corp title block.
// ==========================================================================

import { tRoom, tDir } from './i18n.js';
import { ARCH_STYLES } from './data.js';

export function formatDim(ft, unit = 'ft') {
  if (unit === 'm') return `${(ft * 0.3048).toFixed(1)}m`;
  const whole = Math.floor(ft);
  const inches = Math.round((ft - whole) * 12);
  if (inches === 12) return `${whole + 1}'0"`;
  return inches > 0 ? `${whole}'${inches}"` : `${whole}'`;
}

export function formatArea(sqft, unit = 'ft') {
  if (unit === 'm') return `${(sqft * 0.0929).toFixed(1)} m²`;
  if (unit === 'gaj') return `${(sqft / 9).toFixed(1)} gaj`;
  return `${Math.round(sqft)} sq ft`;
}

const ROOM_TINTS_LIGHT = {
  living:    'rgba(16, 185, 129, 0.07)',
  master:    'rgba(59, 130, 246, 0.075)',
  bedroom:   'rgba(99, 102, 241, 0.06)',
  guest:     'rgba(14, 165, 233, 0.06)',
  kitchen:   'rgba(245, 158, 11, 0.10)',
  dining:    'rgba(251, 146, 60, 0.07)',
  bath:      'rgba(6, 182, 212, 0.10)',
  pooja:     'rgba(234, 179, 8, 0.14)',
  stair:     'rgba(100, 116, 139, 0.10)',
  parking:   'rgba(100, 116, 139, 0.07)',
  garden:    'rgba(34, 197, 94, 0.14)',
  courtyard: 'rgba(132, 204, 22, 0.12)',
  balcony:   'rgba(148, 163, 184, 0.09)',
  study:     'rgba(168, 85, 247, 0.065)',
  utility:   'rgba(148, 163, 184, 0.08)',
  lift:      'rgba(71, 85, 105, 0.15)'
};

const ROOM_TINTS_DARK = {
  living:    'rgba(52, 211, 153, 0.11)',
  master:    'rgba(96, 165, 250, 0.12)',
  bedroom:   'rgba(129, 140, 248, 0.11)',
  guest:     'rgba(56, 189, 248, 0.10)',
  kitchen:   'rgba(251, 191, 36, 0.13)',
  dining:    'rgba(251, 146, 60, 0.10)',
  bath:      'rgba(34, 211, 238, 0.13)',
  pooja:     'rgba(250, 204, 21, 0.18)',
  stair:     'rgba(148, 163, 184, 0.13)',
  parking:   'rgba(148, 163, 184, 0.09)',
  garden:    'rgba(74, 222, 128, 0.15)',
  courtyard: 'rgba(163, 230, 53, 0.14)',
  balcony:   'rgba(148, 163, 184, 0.12)',
  study:     'rgba(192, 132, 252, 0.10)',
  utility:   'rgba(148, 163, 184, 0.10)',
  lift:      'rgba(148, 163, 184, 0.22)'
};

function esc(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}

function drawFurniture(room, sx, sy, sw, sh, stroke) {
  const fStroke = stroke;
  const fFill = 'none';
  const op = 0.34;
  switch (room.type) {
    case 'master':
    case 'bedroom':
    case 'guest': {
      const bw = Math.min(sw * 0.54, 66);
      const bh = Math.min(sh * 0.52, 72);
      const bx = sx + (sw - bw) / 2;
      const by = sy + 8;
      if (bw < 24 || bh < 24) return '';
      return `<g opacity="${op}" stroke="${fStroke}" fill="${fFill}" stroke-width="1">
        <rect x="${bx}" y="${by}" width="${bw}" height="${bh}" rx="3"/>
        <rect x="${bx + 4}" y="${by + 4}" width="${bw / 2 - 6}" height="${Math.min(12, bh * 0.22)}" rx="2"/>
        <rect x="${bx + bw / 2 + 2}" y="${by + 4}" width="${bw / 2 - 6}" height="${Math.min(12, bh * 0.22)}" rx="2"/>
        <line x1="${bx}" y1="${by + bh * 0.36}" x2="${bx + bw}" y2="${by + bh * 0.36}"/>
      </g>`;
    }
    case 'living': {
      if (sw < 42 || sh < 42) return '';
      const sofaW = Math.min(sw * 0.62, 76);
      const sx0 = sx + (sw - sofaW) / 2;
      const sy0 = sy + sh - 18;
      return `<g opacity="${op}" stroke="${fStroke}" fill="none" stroke-width="1">
        <rect x="${sx0}" y="${sy0}" width="${sofaW}" height="12" rx="3"/>
        <rect x="${sx + 6}" y="${sy + sh * 0.35}" width="11" height="${Math.min(sh * 0.34, 42)}" rx="3"/>
        <rect x="${sx + sw * 0.34}" y="${sy + sh * 0.44}" width="${Math.min(sw * 0.32, 34)}" height="${Math.min(sh * 0.2, 20)}" rx="3"/>
      </g>`;
    }
    case 'kitchen': {
      if (sw < 28 || sh < 28) return '';
      return `<g opacity="${op + 0.1}" stroke="${fStroke}" fill="none" stroke-width="1">
        <rect x="${sx + 3}" y="${sy + 3}" width="${sw - 6}" height="12" rx="1"/>
        <rect x="${sx + sw - 15}" y="${sy + 15}" width="12" height="${Math.max(12, sh - 22)}" rx="1"/>
        <circle cx="${sx + 16}" cy="${sy + 9}" r="3"/>
        <circle cx="${sx + 25}" cy="${sy + 9}" r="3"/>
        <rect x="${sx + sw - 13}" y="${sy + 22}" width="8" height="12" rx="1.5"/>
      </g>`;
    }
    case 'dining': {
      if (sw < 34 || sh < 34) return '';
      const tw = Math.min(sw * 0.56, 54), th = Math.min(sh * 0.38, 32);
      const tx = sx + (sw - tw) / 2, ty = sy + (sh - th) / 2;
      return `<g opacity="${op}" stroke="${fStroke}" fill="none" stroke-width="1">
        <rect x="${tx}" y="${ty}" width="${tw}" height="${th}" rx="4"/>
        <circle cx="${tx + tw * 0.28}" cy="${ty - 5}" r="3"/>
        <circle cx="${tx + tw * 0.72}" cy="${ty - 5}" r="3"/>
        <circle cx="${tx + tw * 0.28}" cy="${ty + th + 5}" r="3"/>
        <circle cx="${tx + tw * 0.72}" cy="${ty + th + 5}" r="3"/>
      </g>`;
    }
    case 'bath': {
      if (sw < 22 || sh < 22) return '';
      return `<g opacity="${op}" stroke="${fStroke}" fill="none" stroke-width="1">
        <ellipse cx="${sx + 11}" cy="${sy + 12}" rx="6" ry="8"/>
        <rect x="${sx + 5}" y="${sy + 2}" width="12" height="4" rx="1"/>
        <rect x="${sx + sw - 14}" y="${sy + sh - 12}" width="10" height="8" rx="2"/>
      </g>`;
    }
    case 'stair': {
      const steps = Math.max(5, Math.min(11, Math.floor(sh / 10)));
      let lines = '';
      for (let i = 1; i < steps; i++) {
        const y = sy + (sh * i) / steps;
        lines += `<line x1="${sx + 3}" y1="${y}" x2="${sx + sw - 3}" y2="${y}"/>`;
      }
      const midX = sx + sw / 2;
      lines += `<line x1="${midX}" y1="${sy + sh - 8}" x2="${midX}" y2="${sy + 10}" stroke-width="1.2"/>`;
      lines += `<polyline points="${midX - 4},${sy + 16} ${midX},${sy + 10} ${midX + 4},${sy + 16}" stroke-width="1.2"/>`;
      return `<g opacity="0.65" stroke="${fStroke}" fill="none" stroke-width="0.9">${lines}</g>`;
    }
    case 'parking': {
      const cw = Math.min(sw * 0.62, 62), ch = Math.min(sh * 0.74, 118);
      const cx = sx + (sw - cw) / 2, cy = sy + (sh - ch) / 2;
      if (cw < 24 || ch < 36) return '';
      return `<g opacity="0.52" stroke="${fStroke}" fill="none" stroke-width="1.1">
        <rect x="${cx}" y="${cy}" width="${cw}" height="${ch}" rx="11"/>
        <rect x="${cx + 6}" y="${cy + ch * 0.22}" width="${cw - 12}" height="${ch * 0.52}" rx="6"/>
        <line x1="${cx + 6}" y1="${cy + ch * 0.34}" x2="${cx + cw - 6}" y2="${cy + ch * 0.34}"/>
      </g>`;
    }
    case 'garden':
    case 'courtyard': {
      const r = Math.min(sw, sh) * 0.16;
      if (r < 5) return '';
      return `<g opacity="0.55" stroke="${fStroke}" fill="none" stroke-width="1">
        <circle cx="${sx + sw * 0.32}" cy="${sy + sh * 0.36}" r="${r}"/>
        <circle cx="${sx + sw * 0.32}" cy="${sy + sh * 0.36}" r="${r * 0.45}"/>
        <circle cx="${sx + sw * 0.70}" cy="${sy + sh * 0.68}" r="${r * 0.85}"/>
      </g>`;
    }
    case 'pooja': {
      const cx = sx + sw / 2, cy = sy + Math.min(sh * 0.32, 22);
      return `<g opacity="0.65" stroke="${fStroke}" fill="none" stroke-width="1">
        <circle cx="${cx}" cy="${cy}" r="6"/>
        <path d="M${cx} ${cy - 9} L${cx + 2.5} ${cy - 2.5} L${cx + 9} ${cy} L${cx + 2.5} ${cy + 2.5} L${cx} ${cy + 9} L${cx - 2.5} ${cy + 2.5} L${cx - 9} ${cy} L${cx - 2.5} ${cy - 2.5} Z"/>
      </g>`;
    }
    case 'lift': {
      return `<g opacity="0.6" stroke="${fStroke}" fill="none" stroke-width="0.9">
        <line x1="${sx + 4}" y1="${sy + 4}" x2="${sx + sw - 4}" y2="${sy + sh - 4}"/>
        <line x1="${sx + sw - 4}" y1="${sy + 4}" x2="${sx + 4}" y2="${sy + sh - 4}"/>
      </g>`;
    }
    default:
      return '';
  }
}

function drawDoorSwing(room, sx, sy, sw, sh, stroke) {
  if (!room.doorWall || room.doorWall === 'none' || room.type === 'garden' || room.type === 'parking' || room.type === 'courtyard') return '';
  const d = Math.min(18, Math.min(sw, sh) * 0.32);
  if (d < 8) return '';
  let path = '';
  if (room.doorWall === 'bottom') {
    const px = sx + Math.min(sw * 0.3, 18), py = sy + sh;
    path = `<line x1="${px}" y1="${py}" x2="${px}" y2="${py - d}" stroke-width="1.3"/><path d="M${px} ${py - d} A${d} ${d} 0 0 1 ${px + d} ${py}" fill="none" stroke-dasharray="2,2" stroke-width="0.9"/>`;
  } else if (room.doorWall === 'top') {
    const px = sx + Math.min(sw * 0.3, 18), py = sy;
    path = `<line x1="${px}" y1="${py}" x2="${px}" y2="${py + d}" stroke-width="1.3"/><path d="M${px} ${py + d} A${d} ${d} 0 0 0 ${px + d} ${py}" fill="none" stroke-dasharray="2,2" stroke-width="0.9"/>`;
  } else if (room.doorWall === 'right') {
    const px = sx + sw, py = sy + Math.min(sh * 0.3, 18);
    path = `<line x1="${px}" y1="${py}" x2="${px - d}" y2="${py}" stroke-width="1.3"/><path d="M${px - d} ${py} A${d} ${d} 0 0 0 ${px} ${py + d}" fill="none" stroke-dasharray="2,2" stroke-width="0.9"/>`;
  } else if (room.doorWall === 'left') {
    const px = sx, py = sy + Math.min(sh * 0.3, 18);
    path = `<line x1="${px}" y1="${py}" x2="${px + d}" y2="${py}" stroke-width="1.3"/><path d="M${px + d} ${py} A${d} ${d} 0 0 1 ${px} ${py + d}" fill="none" stroke-dasharray="2,2" stroke-width="0.9"/>`;
  }
  return `<g stroke="${stroke}" opacity="0.8">${path}</g>`;
}

function drawWindows(room, sx, sy, sw, sh, accent) {
  if (!room.winWalls || !room.winWalls.length) return '';
  let out = '';
  room.winWalls.forEach(w => {
    if (w === 'top' && sw > 26) {
      const len = Math.min(sw * 0.46, 36);
      const x1 = sx + (sw - len) / 2;
      out += `<rect x="${x1}" y="${sy - 2.2}" width="${len}" height="4.4" fill="#fff" stroke="${accent}" stroke-width="1.1"/><line x1="${x1}" y1="${sy}" x2="${x1 + len}" y2="${sy}" stroke="${accent}" stroke-width="0.8"/>`;
    } else if (w === 'bottom' && sw > 26) {
      const len = Math.min(sw * 0.46, 36);
      const x1 = sx + (sw - len) / 2;
      out += `<rect x="${x1}" y="${sy + sh - 2.2}" width="${len}" height="4.4" fill="#fff" stroke="${accent}" stroke-width="1.1"/><line x1="${x1}" y1="${sy + sh}" x2="${x1 + len}" y2="${sy + sh}" stroke="${accent}" stroke-width="0.8"/>`;
    } else if (w === 'left' && sh > 26) {
      const len = Math.min(sh * 0.46, 36);
      const y1 = sy + (sh - len) / 2;
      out += `<rect x="${sx - 2.2}" y="${y1}" width="4.4" height="${len}" fill="#fff" stroke="${accent}" stroke-width="1.1"/><line x1="${sx}" y1="${y1}" x2="${sx}" y2="${y1 + len}" stroke="${accent}" stroke-width="0.8"/>`;
    } else if (w === 'right' && sh > 26) {
      const len = Math.min(sh * 0.46, 36);
      const y1 = sy + (sh - len) / 2;
      out += `<rect x="${sx + sw - 2.2}" y="${y1}" width="4.4" height="${len}" fill="#fff" stroke="${accent}" stroke-width="1.1"/><line x1="${sx + sw}" y1="${y1}" x2="${sx + sw}" y2="${y1 + len}" stroke="${accent}" stroke-width="0.8"/>`;
    }
  });
  return out;
}

export function renderNakshaSVG(plan, floorIdx, opts = {}) {
  const {
    lang = 'en',
    unit = 'ft',
    mode = 'light',
    selectedRoomId = null,
    layers = { dims: true, furn: true, vastu: false, setback: true, columns: true, sun: false },
    interactive = true,
    showTitleBlock = true
  } = opts;

  const floor = plan.floors[floorIdx] || plan.floors[0];
  const plotW = plan.brief.width;
  const plotL = plan.brief.length;
  const isDark = mode === 'dark';

  const padL = 56, padR = 56, padT = 50, padB = showTitleBlock ? 104 : 62;
  const maxDrawW = 460, maxDrawH = 440;
  const scale = Math.min(maxDrawW / plotW, maxDrawH / plotL);
  const drawW = plotW * scale;
  const drawH = plotL * scale;
  const svgW = Math.round(drawW + padL + padR);
  const svgH = Math.round(drawH + padT + padB);

  const ox = padL, oy = padT;
  const wallColor = isDark ? '#e6ebe9' : '#182226';
  const subText = isDark ? '#9fb0ac' : '#556368';
  const dimColor = isDark ? '#7ed5ba' : '#0f6e5b';
  const accentColor = isDark ? '#58c9a4' : '#0f6e5b';
  const paperBg = isDark ? '#121918' : '#ffffff';
  const tints = isDark ? ROOM_TINTS_DARK : ROOM_TINTS_LIGHT;

  // Facing rotation for north compass
  const facingMap = { N: 0, NE: 45, E: 90, SE: 135, S: 180, SW: 225, W: 270, NW: 315 };
  const roadAngle = facingMap[plan.brief.facing] ?? 90;
  const northRotation = -roadAngle + 180; // road is at bottom (+Y in screen coords)

  const sizeAttrs = showTitleBlock ? `width="${svgW}" height="${svgH}"` : `style="width:100%;height:100%;display:block;font-family:'Plus Jakarta Sans','Noto Sans Devanagari',sans-serif;"`;
  const styleAttr = showTitleBlock ? `style="font-family:'Plus Jakarta Sans','Noto Sans Devanagari',sans-serif;"` : '';
  let svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${svgW} ${svgH}" ${sizeAttrs} preserveAspectRatio="xMidYMid meet" data-blueprint="true" ${styleAttr}>`;

  // Soft sheet background
  svg += `<rect x="4" y="4" width="${svgW - 8}" height="${svgH - 8}" rx="12" fill="${paperBg}" stroke="${isDark ? '#283634' : '#dbe3e0'}" stroke-width="1"/>`;

  // Road strip along front (bottom)
  const roadY = oy + drawH + 10;
  svg += `<rect x="${ox - 10}" y="${roadY}" width="${drawW + 20}" height="22" rx="4" fill="${isDark ? '#1f2b29' : '#eef1f0'}" stroke="${isDark ? '#32423f' : '#d2dad7'}" stroke-width="0.9"/>`;
  svg += `<line x1="${ox}" y1="${roadY + 11}" x2="${ox + drawW}" y2="${roadY + 11}" stroke="${subText}" stroke-dasharray="8,7" stroke-width="1" opacity="0.5"/>`;
  svg += `<text x="${ox + drawW / 2}" y="${roadY + 14.5}" text-anchor="middle" font-size="9.5" font-weight="700" fill="${subText}" letter-spacing="0.12em">ROAD · ${esc(tDir(lang, plan.brief.facing).toUpperCase())} FACING</text>`;

  // Plot boundary
  svg += `<rect x="${ox}" y="${oy}" width="${drawW}" height="${drawH}" fill="${isDark ? '#16201f' : '#fbfcfa'}" stroke="${dimColor}" stroke-width="1.3" stroke-dasharray="${layers.setback ? '5,4' : 'none'}"/>`;

  // Setback shading
  if (layers.setback) {
    const b = floor.buildable;
    svg += `<rect x="${ox + b.x * scale}" y="${oy + b.y * scale}" width="${b.w * scale}" height="${b.h * scale}" fill="none" stroke="${accentColor}" stroke-width="0.8" opacity="0.45"/>`;
  }

  // Sun path arc
  if (layers.sun) {
    const cx = ox + drawW / 2, cy = oy + drawH / 2, rr = Math.max(drawW, drawH) * 0.58;
    svg += `<g opacity="0.65">
      <path d="M${cx - rr * 0.78} ${cy + rr * 0.15} A${rr} ${rr * 0.72} 0 0 1 ${cx + rr * 0.78} ${cy + rr * 0.15}" fill="none" stroke="#d97706" stroke-width="1.4" stroke-dasharray="5,5"/>
      <circle cx="${cx + rr * 0.48}" cy="${cy - rr * 0.45}" r="8" fill="#f59e0b"/>
      <text x="${cx + rr * 0.48}" y="${cy - rr * 0.57}" text-anchor="middle" font-size="8.5" font-weight="700" fill="#d97706">☀ SUN</text>
    </g>`;
  }

  // Rooms
  floor.rooms.forEach(room => {
    const rx = ox + room.x * scale;
    const ry = oy + room.y * scale;
    const rw = room.w * scale;
    const rh = room.h * scale;
    const isSel = selectedRoomId === room.id;
    const fill = isSel ? (isDark ? 'rgba(88,201,164,0.28)' : 'rgba(15,110,91,0.18)') : (tints[room.type] || 'transparent');
    const cursor = interactive ? 'cursor:pointer;' : '';
    const vDotColor = room.vastu?.status === 'good' ? '#16a34a' : room.vastu?.status === 'risk' ? '#dc2626' : '#d97706';

    svg += `<g class="room-node" data-room-id="${esc(room.id)}" style="${cursor}">`;
    svg += `<rect x="${rx}" y="${ry}" width="${rw}" height="${rh}" fill="${fill}" stroke="${isSel ? accentColor : wallColor}" stroke-width="${isSel ? 2.6 : 1.8}"/>`;

    if (layers.furn) {
      svg += drawFurniture(room, rx, ry, rw, rh, isDark ? '#9ec5bb' : '#3a4a4e');
    }
    svg += drawDoorSwing(room, rx, ry, rw, rh, isDark ? '#cbe0da' : '#263438');
    svg += drawWindows(room, rx, ry, rw, rh, accentColor);

    // Room Label + Dimensions
    const cx = rx + rw / 2;
    const cy = ry + rh / 2;
    const fontSize = Math.max(7.5, Math.min(11, Math.min(rw, rh) * 0.16));
    const showArea = rw > 34 && rh > 30;
    const labelTxt = tRoom(lang, room.type);
    const dimTxt = `${formatDim(room.w, unit)} × ${formatDim(room.h, unit)}`;

    // Subtle paper pill behind text for high CAD legibility over furniture/stairs
    if (rw > 26 && rh > 22) {
      const textEstW = Math.max(labelTxt.length * fontSize * 0.56, showArea && layers.dims ? dimTxt.length * Math.max(7, fontSize - 1.8) * 0.54 : 0) + 10;
      const plateW = Math.min(rw - 4, textEstW);
      const plateH = showArea && layers.dims ? fontSize * 2.5 + 4 : fontSize + 6;
      svg += `<rect x="${cx - plateW / 2}" y="${cy - plateH / 2}" width="${plateW}" height="${plateH}" rx="4" fill="${paperBg}" fill-opacity="0.86"/>`;
      svg += `<text x="${cx}" y="${cy - (showArea && layers.dims ? fontSize * 0.42 : 0)}" text-anchor="middle" dominant-baseline="middle" font-size="${fontSize}" font-weight="700" fill="${wallColor}">${esc(labelTxt)}</text>`;
      if (showArea && layers.dims) {
        svg += `<text x="${cx}" y="${cy + fontSize * 0.68}" text-anchor="middle" dominant-baseline="middle" font-size="${Math.max(7, fontSize - 1.8)}" font-weight="500" fill="${subText}">${esc(dimTxt)}</text>`;
      }
      if (rw > 56 && rh > 48) {
        svg += `<circle cx="${rx + rw - 9}" cy="${ry + 9}" r="3.4" fill="${vDotColor}" opacity="0.88"/>`;
      }
    }
    svg += `</g>`;
  });

  // Outer Perimeter Thick Structural Wall around buildable area
  const bd = floor.buildable;
  svg += `<rect x="${ox + bd.x * scale}" y="${oy + bd.y * scale}" width="${bd.w * scale}" height="${bd.h * scale}" fill="none" stroke="${wallColor}" stroke-width="3.4" pointer-events="none"/>`;

  // RCC Structural Column Grid
  if (layers.columns) {
    floor.columns.forEach(c => {
      svg += `<rect x="${ox + c.x * scale - 3.6}" y="${oy + c.y * scale - 3.6}" width="7.2" height="7.2" fill="${wallColor}" stroke="${paperBg}" stroke-width="0.9" pointer-events="none"/>`;
    });
  }

  // Vastu 3x3 Overlay Grid
  if (layers.vastu) {
    const gColor = '#d97706';
    for (let i = 1; i <= 2; i++) {
      svg += `<line x1="${ox + (drawW * i) / 3}" y1="${oy}" x2="${ox + (drawW * i) / 3}" y2="${oy + drawH}" stroke="${gColor}" stroke-width="1" stroke-dasharray="4,4" opacity="0.72" pointer-events="none"/>`;
      svg += `<line x1="${ox}" y1="${oy + (drawH * i) / 3}" x2="${ox + drawW}" y2="${oy + (drawH * i) / 3}" stroke="${gColor}" stroke-width="1" stroke-dasharray="4,4" opacity="0.72" pointer-events="none"/>`;
    }
    const labels = [['NW', 'N', 'NE'], ['W', 'BRAHMA', 'E'], ['SW', 'S', 'SE']];
    for (let r = 0; r < 3; r++) {
      for (let c = 0; c < 3; c++) {
        svg += `<text x="${ox + (drawW * (c + 0.5)) / 3}" y="${oy + (drawH * r) / 3 + 12}" text-anchor="middle" font-size="8.5" font-weight="800" fill="${gColor}" opacity="0.88" pointer-events="none">${labels[r][c]}</text>`;
      }
    }
  }

  // Outer Plot Dimension Arrows
  if (layers.dims) {
    // Top width dim
    const ty = oy - 18;
    svg += `<g stroke="${dimColor}" fill="${dimColor}" font-size="10.5" font-weight="700">
      <line x1="${ox}" y1="${ty}" x2="${ox + drawW}" y2="${ty}" stroke-width="1"/>
      <line x1="${ox}" y1="${ty - 5}" x2="${ox}" y2="${ty + 5}" stroke-width="1.2"/>
      <line x1="${ox + drawW}" y1="${ty - 5}" x2="${ox + drawW}" y2="${ty + 5}" stroke-width="1.2"/>
      <rect x="${ox + drawW / 2 - 28}" y="${ty - 8}" width="56" height="16" rx="4" fill="${paperBg}" stroke="none"/>
      <text x="${ox + drawW / 2}" y="${ty + 3.5}" text-anchor="middle" stroke="none">${esc(formatDim(plotW, unit))}</text>
    </g>`;
    // Left length dim
    const lx = ox - 18;
    svg += `<g stroke="${dimColor}" fill="${dimColor}" font-size="10.5" font-weight="700">
      <line x1="${lx}" y1="${oy}" x2="${lx}" y2="${oy + drawH}" stroke-width="1"/>
      <line x1="${lx - 5}" y1="${oy}" x2="${lx + 5}" y2="${oy}" stroke-width="1.2"/>
      <line x1="${lx - 5}" y1="${oy + drawH}" x2="${lx + 5}" y2="${oy + drawH}" stroke-width="1.2"/>
      <text x="${lx - 4}" y="${oy + drawH / 2}" text-anchor="middle" stroke="none" transform="rotate(-90 ${lx - 4} ${oy + drawH / 2})">${esc(formatDim(plotL, unit))}</text>
    </g>`;
  }

  // North Compass Rose (top-right corner)
  const ncx = svgW - 32, ncy = 32;
  svg += `<g transform="translate(${ncx}, ${ncy})">
    <circle r="16" fill="${paperBg}" stroke="${isDark ? '#324440' : '#cdd6d3'}" stroke-width="1"/>
    <g transform="rotate(${northRotation})">
      <polygon points="0,-12 4,2 0,-1 -4,2" fill="${dimColor}"/>
      <polygon points="0,12 3.5,-1 0,1 -3.5,-1" fill="${subText}" opacity="0.45"/>
    </g>
    <text y="-18" text-anchor="middle" font-size="7.5" font-weight="800" fill="${dimColor}">N</text>
  </g>`;

  // Architectural Title Block (ARD Corp branding)
  if (showTitleBlock) {
    const tby = svgH - 52;
    svg += `<g>
      <rect x="14" y="${tby}" width="${svgW - 28}" height="40" rx="8" fill="${isDark ? '#192422' : '#f4f7f6'}" stroke="${isDark ? '#2b3a37' : '#dbe3e0'}" stroke-width="0.9"/>
      <text x="26" y="${tby + 16}" font-size="10.5" font-weight="800" fill="${wallColor}">AAVAAS AI · ${esc(plan.brief.width)}×${esc(plan.brief.length)} ft · ${esc(plan.brief.bhk)}BHK · ${floorIdx === 0 ? 'GROUND' : `FLOOR ${floorIdx}`}</text>
      <text x="26" y="${tby + 30}" font-size="8.8" font-weight="500" fill="${subText}">Built-up: ${esc(formatArea(floor.builtUpArea, unit))} · Vastu: ${plan.vastuScore}/100 · NBC 2026: ${plan.nbcScore}%</text>
      <text x="${svgW - 26}" y="${tby + 17}" text-anchor="end" font-size="8.5" font-weight="800" fill="${dimColor}" letter-spacing="0.08em">ARD CORP</text>
      <text x="${svgW - 26}" y="${tby + 30}" text-anchor="end" font-size="7.8" fill="${subText}">Concept Blueprint</text>
    </g>`;
  }

  svg += `</svg>`;
  return svg;
}

// ==========================================================================
// Procedural Front Elevation SVG Renderer
// Responds dynamically to plot width, floors, style, parking, garden, solar!
// ==========================================================================
export function renderElevationSVG(plan, mode = 'light') {
  const st = ARCH_STYLES.find(s => s.id === plan.brief.style) || ARCH_STYLES[0];
  const floors = Math.max(1, Math.min(4, plan.brief.floors || 2));
  const widthFt = plan.brief.width || 30;
  const extras = plan.brief.extras || {};
  const isDark = mode === 'dark';

  const W = 680, H = 430;
  const groundY = 368;
  const houseW = Math.max(240, Math.min(440, widthFt * 10.5));
  const houseX = (W - houseW) / 2;
  const floorH = floors >= 4 ? 64 : floors === 3 ? 76 : 92;
  const totalH = floors * floorH;
  const roofY = groundY - totalH;

  const sky1 = isDark ? '#0f1722' : '#dbeafe';
  const sky2 = isDark ? '#1a2634' : '#f4f8fb';

  let svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${W}" height="${H}" style="font-family:'Plus Jakarta Sans',sans-serif;">`;
  svg += `<defs>
    <linearGradient id="elevSky" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="${sky1}"/><stop offset="100%" stop-color="${sky2}"/></linearGradient>
    <linearGradient id="elevGlass" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="${isDark ? '#38bdf8' : '#7dd3fc'}" stop-opacity="0.72"/><stop offset="100%" stop-color="${isDark ? '#0f2940' : '#0284c7'}" stop-opacity="0.5"/></linearGradient>
  </defs>`;
  svg += `<rect width="${W}" height="${H}" rx="12" fill="url(#elevSky)"/>`;

  // Sun / Moon glow
  svg += `<circle cx="${W - 110}" cy="76" r="28" fill="${isDark ? '#e2e8f0' : '#fde68a'}" opacity="${isDark ? '0.28' : '0.8'}"/>`;

  // Ground plane & street
  svg += `<rect x="0" y="${groundY}" width="${W}" height="${H - groundY}" fill="${isDark ? '#1f2827' : '#d8dfdc'}"/>`;
  svg += `<rect x="0" y="${groundY}" width="${W}" height="8" fill="${isDark ? '#2f3d3a' : '#b7c4bf'}"/>`;

  // Drop shadow behind house
  svg += `<rect x="${houseX + 12}" y="${roofY + 8}" width="${houseW}" height="${totalH}" fill="rgba(0,0,0,0.12)" rx="2"/>`;

  // Main Massing Floors
  for (let f = 0; f < floors; f++) {
    const fy = groundY - (f + 1) * floorH;
    const isUpper = f > 0;
    const inset = isUpper && st.id === 'contemporary' && f % 2 === 1 ? -14 : 0;
    const fx = houseX + inset;
    const fw = houseW - inset * 2;

    // Exterior wall
    svg += `<rect x="${fx}" y="${fy}" width="${fw}" height="${floorH}" fill="${isDark ? (f % 2 === 0 ? '#273036' : '#303b42') : (f % 2 === 0 ? st.wall : '#ffffff')}" stroke="${isDark ? '#475569' : '#cbd5e1'}" stroke-width="1"/>`;

    // Floor slab band
    svg += `<rect x="${fx - 6}" y="${fy}" width="${fw + 12}" height="9" fill="${st.parapet}" rx="1"/>`;

    // Accent vertical fin for modern/contemporary
    if (st.id === 'modern' || st.id === 'contemporary') {
      svg += `<rect x="${fx + 14}" y="${fy + 9}" width="12" height="${floorH - 9}" fill="${st.accent}" opacity="0.9"/>`;
    }

    // Neo-classical pilasters
    if (st.id === 'neoclassical') {
      for (const px of [fx + 16, fx + fw * 0.34, fx + fw * 0.66, fx + fw - 26]) {
        svg += `<rect x="${px}" y="${fy + 9}" width="10" height="${floorH - 9}" fill="${st.parapet}" stroke="${st.trim}" stroke-width="0.8"/>`;
      }
    }

    // Ground floor: Parking garage + main entrance door
    if (f === 0) {
      if (extras.parking) {
        const pw = Math.min(118, fw * 0.36);
        svg += `<rect x="${fx + 28}" y="${fy + 22}" width="${pw}" height="${floorH - 22}" fill="${isDark ? '#141a1d' : '#334155'}" rx="2"/>`;
        for (let s = 1; s < 5; s++) {
          svg += `<line x1="${fx + 28}" y1="${fy + 22 + ((floorH - 22) * s) / 5}" x2="${fx + 28 + pw}" y2="${fy + 22 + ((floorH - 22) * s) / 5}" stroke="#64748b" stroke-width="1"/>`;
        }
      }
      // Teak main door
      const dx = fx + fw * 0.56;
      svg += `<rect x="${dx}" y="${fy + 22}" width="38" height="${floorH - 22}" fill="#7c4a21" stroke="${st.parapet}" stroke-width="2" rx="1"/>`;
      svg += `<rect x="${dx + 7}" y="${fy + 30}" width="10" height="${floorH - 42}" fill="#9a6232" opacity="0.7"/>`;
      svg += `<circle cx="${dx + 31}" cy="${fy + floorH * 0.62}" r="2.2" fill="#f5c542"/>`;
      // Living room wide window
      svg += `<rect x="${dx + 52}" y="${fy + 24}" width="${Math.max(38, fx + fw - dx - 72)}" height="${floorH * 0.48}" fill="url(#elevGlass)" stroke="${st.windowFrame}" stroke-width="2.5"/>`;
    } else {
      // Upper floor windows + balcony railing
      const winCount = fw > 310 ? 3 : 2;
      for (let i = 0; i < winCount; i++) {
        const ww = Math.min(68, (fw - 88) / winCount - 16);
        const wx = fx + 44 + i * ((fw - 80) / winCount);
        svg += `<rect x="${wx}" y="${fy + 20}" width="${ww}" height="${floorH - 36}" fill="url(#elevGlass)" stroke="${st.windowFrame}" stroke-width="2.4"/>`;
        svg += `<line x1="${wx + ww / 2}" y1="${fy + 20}" x2="${wx + ww / 2}" y2="${fy + floorH - 16}" stroke="${st.windowFrame}" stroke-width="1.3"/>`;
      }
      // Balcony glass/metal railing
      if (extras.balcony || f === 1) {
        const rY = fy + floorH - 26;
        svg += `<rect x="${fx + 20}" y="${rY}" width="${fw - 40}" height="24" fill="${st.rail === 'glass' ? 'rgba(125,211,252,0.26)' : 'none'}" stroke="${st.trim}" stroke-width="2"/>`;
        if (st.rail !== 'glass') {
          for (let rx = fx + 32; rx < fx + fw - 26; rx += 14) {
            svg += `<line x1="${rx}" y1="${rY}" x2="${rx}" y2="${rY + 24}" stroke="${st.trim}" stroke-width="1.4"/>`;
          }
        }
      }
    }
  }

  // Roof Profile based on Style
  if (st.roof === 'sloped') {
    svg += `<polygon points="${houseX - 24},${roofY + 2} ${houseX + houseW / 2},${roofY - 56} ${houseX + houseW + 24},${roofY + 2}" fill="#7c3e26" stroke="#4d2415" stroke-width="2"/>`;
  } else if (st.roof === 'cornice') {
    svg += `<rect x="${houseX - 18}" y="${roofY - 12}" width="${houseW + 36}" height="14" fill="${st.trim}" rx="2"/>`;
    svg += `<rect x="${houseX + 18}" y="${roofY - 26}" width="${houseW - 36}" height="14" fill="${st.parapet}" stroke="${st.trim}" stroke-width="1.5"/>`;
  } else {
    svg += `<rect x="${houseX - 10}" y="${roofY - 18}" width="${houseW + 20}" height="18" fill="${st.parapet}" rx="1"/>`;
    svg += `<rect x="${houseX + houseW * 0.14}" y="${roofY - 40}" width="${houseW * 0.24}" height="22" fill="${isDark ? '#334155' : st.wall}" stroke="${st.parapet}" stroke-width="1.5"/>`;
  }

  // Rooftop Solar Panels
  if (extras.solar) {
    for (let i = 0; i < 4; i++) {
      const px = houseX + houseW * 0.50 + i * 28;
      svg += `<polygon points="${px},${roofY - 18} ${px + 22},${roofY - 18} ${px + 28},${roofY - 34} ${px + 6},${roofY - 34}" fill="#0f3460" stroke="#93c5fd" stroke-width="1"/>`;
    }
  }

  // Flanking Trees / Garden
  const treeColor1 = isDark ? '#14532d' : '#15803d';
  const treeColor2 = isDark ? '#166534' : '#22c55e';
  const drawTree = (tx, ty, s = 1) => `
    <rect x="${tx - 3 * s}" y="${ty - 24 * s}" width="${6 * s}" height="${24 * s}" fill="#5c4033"/>
    <circle cx="${tx}" cy="${ty - 38 * s}" r="${20 * s}" fill="${treeColor1}"/>
    <circle cx="${tx + 12 * s}" cy="${ty - 30 * s}" r="${14 * s}" fill="${treeColor2}"/>`;
  svg += drawTree(houseX - 46, groundY, 1.05);
  svg += drawTree(houseX + houseW + 48, groundY, 0.92);
  if (extras.garden) {
    svg += `<rect x="${houseX - 24}" y="${groundY - 10}" width="${houseW + 48}" height="10" rx="5" fill="#16a34a" opacity="0.72"/>`;
  }

  // Elevation Title Caption
  svg += `<text x="24" y="34" font-size="13" font-weight="800" fill="${isDark ? '#e2e8f0' : '#1e293b'}">FRONT ELEVATION · ${st.id.toUpperCase()} · ${floors === 1 ? 'G' : 'G+' + (floors - 1)}</text>`;
  svg += `<text x="24" y="51" font-size="10.5" fill="${isDark ? '#94a3b8' : '#64748b'}">Plot Width ${widthFt} ft · Facing ${plan.brief.facing} · Aavaas AI by ARD Corp</text>`;
  svg += `</svg>`;
  return svg;
}
