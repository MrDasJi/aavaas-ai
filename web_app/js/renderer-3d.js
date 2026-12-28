// ==========================================================================
// Aavaas AI by ARD Corp — Interactive 3D Isometric/Orbit Canvas Engine
// Real 3D box projection with drag-to-orbit, zoom, floor explosion slider,
// dynamic sun lighting, rooftop solar, parapet, balcony slabs, and trees.
// ==========================================================================

import { ARCH_STYLES } from './data.js';

export class House3DViewer {
  constructor(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.yaw = -0.62;
    this.pitch = 0.56;
    this.zoom = 1.0;
    this.explode = 0; // 0..1
    this.sunAngle = 0.8;
    this.plan = null;
    this.mode = 'light';
    this._dragging = false;
    this._lastX = 0;
    this._lastY = 0;

    this._bindEvents();
  }

  _bindEvents() {
    const start = (x, y) => { this._dragging = true; this._lastX = x; this._lastY = y; };
    const move = (x, y) => {
      if (!this._dragging) return;
      const dx = x - this._lastX;
      const dy = y - this._lastY;
      this._lastX = x;
      this._lastY = y;
      this.yaw += dx * 0.008;
      this.pitch = Math.max(0.22, Math.min(1.18, this.pitch + dy * 0.006));
      this.render();
    };
    const end = () => { this._dragging = false; };

    this.canvas.addEventListener('pointerdown', e => { start(e.clientX, e.clientY); this.canvas.setPointerCapture(e.pointerId); });
    this.canvas.addEventListener('pointermove', e => move(e.clientX, e.clientY));
    this.canvas.addEventListener('pointerup', end);
    this.canvas.addEventListener('pointercancel', end);
    this.canvas.addEventListener('wheel', e => {
      e.preventDefault();
      this.zoom = Math.max(0.6, Math.min(1.75, this.zoom - e.deltaY * 0.001));
      this.render();
    }, { passive: false });
  }

  setPlan(plan, mode = 'light') {
    this.plan = plan;
    this.mode = mode;
    this.render();
  }

  setExplode(v) { this.explode = Number(v) || 0; this.render(); }
  setSun(v) { this.sunAngle = Number(v) || 0; this.render(); }
  resetView() { this.yaw = -0.62; this.pitch = 0.56; this.zoom = 1.0; this.render(); }
  zoomBy(delta) { this.zoom = Math.max(0.6, Math.min(1.75, this.zoom + delta)); this.render(); }

  _project(x, y, z, cx, cy, s) {
    const cosY = Math.cos(this.yaw), sinY = Math.sin(this.yaw);
    const cosP = Math.cos(this.pitch), sinP = Math.sin(this.pitch);
    const rx = x * cosY - y * sinY;
    const ry = x * sinY + y * cosY;
    const sx = cx + rx * s;
    const sy = cy + (ry * sinP - z * cosP) * s;
    const depth = ry * cosP + z * sinP;
    return { x: sx, y: sy, depth };
  }

  _shadeHex(hex, factor) {
    const clean = hex.replace('#', '');
    const num = parseInt(clean, 16);
    const r = Math.min(255, Math.max(0, Math.round(((num >> 16) & 255) * factor)));
    const g = Math.min(255, Math.max(0, Math.round(((num >> 8) & 255) * factor)));
    const b = Math.min(255, Math.max(0, Math.round((num & 255) * factor)));
    return `rgb(${r},${g},${b})`;
  }

  render() {
    if (!this.plan) return;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const rect = this.canvas.getBoundingClientRect();
    const w = Math.max(300, rect.width || 640);
    const h = Math.max(300, rect.height || 460);
    if (this.canvas.width !== w * dpr || this.canvas.height !== h * dpr) {
      this.canvas.width = w * dpr;
      this.canvas.height = h * dpr;
    }
    const ctx = this.ctx;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    const isDark = this.mode === 'dark';
    const st = ARCH_STYLES.find(a => a.id === this.plan.brief.style) || ARCH_STYLES[0];
    const plotW = this.plan.brief.width;
    const plotL = this.plan.brief.length;
    const floors = this.plan.floors.length;
    const floorH = 10.2;
    const explodeGap = this.explode * 11.5;

    const maxSpan = Math.max(plotW, plotL, floors * (floorH + explodeGap));
    const scale = (Math.min(w, h) * 0.56 * this.zoom) / Math.max(28, maxSpan);
    const cx = w / 2;
    const cy = h * 0.62 + (this.explode * 28);

    const faces = [];
    const pushQuad = (pts, color, stroke = null, strokeW = 0.8) => {
      const pr = pts.map(p => this._project(p[0], p[1], p[2], cx, cy, scale));
      const depth = pr.reduce((a, p) => a + p.depth, 0) / pr.length;
      faces.push({ pr, depth, color, stroke, strokeW });
    };

    const addBox = (x0, y0, z0, x1, y1, z1, baseHex, strokeHex) => {
      const sunX = Math.cos(this.sunAngle);
      const sunY = Math.sin(this.sunAngle);
      const fTop   = 1.04;
      const fFront = Math.max(0.70, Math.min(1.06, 0.88 + sunY * 0.16));
      const fBack  = Math.max(0.62, Math.min(1.00, 0.78 - sunY * 0.14));
      const fRight = Math.max(0.66, Math.min(1.04, 0.84 + sunX * 0.16));
      const fLeft  = Math.max(0.60, Math.min(0.98, 0.74 - sunX * 0.14));

      // Top
      pushQuad([[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]], this._shadeHex(baseHex, fTop), strokeHex);
      // Front (+y)
      pushQuad([[x0,y1,z0],[x1,y1,z0],[x1,y1,z1],[x0,y1,z1]], this._shadeHex(baseHex, fFront), strokeHex);
      // Back (-y)
      pushQuad([[x0,y0,z0],[x1,y0,z0],[x1,y0,z1],[x0,y0,z1]], this._shadeHex(baseHex, fBack), strokeHex);
      // Right (+x)
      pushQuad([[x1,y0,z0],[x1,y1,z0],[x1,y1,z1],[x1,y0,z1]], this._shadeHex(baseHex, fRight), strokeHex);
      // Left (-x)
      pushQuad([[x0,y0,z0],[x0,y1,z0],[x0,y1,z1],[x0,y0,z1]], this._shadeHex(baseHex, fLeft), strokeHex);
    };

    // Plot Ground Pad
    const hw = plotW / 2, hl = plotL / 2;
    addBox(-hw, -hl, -1.2, hw, hl, 0, isDark ? '#253230' : '#dde4e0', isDark ? '#3a4d49' : '#c0cbc6');

    // Subtle Front Road Ribbon
    pushQuad([[-hw - 4, hl + 1.5, -0.8], [hw + 4, hl + 1.5, -0.8], [hw + 4, hl + 9.5, -0.8], [-hw - 4, hl + 9.5, -0.8]], isDark ? '#1a2324' : '#cbd5d2', null);

    // Room-tinted interior plates + extruded building floors
    const roomColors = {
      living: '#8bd8bf', master: '#93c5fd', bedroom: '#a5b4fc', guest: '#7dd3fc',
      kitchen: '#fcd34d', dining: '#fdba74', bath: '#67e8f9', pooja: '#fde047',
      stair: '#cbd5e1', parking: '#94a3b8', garden: '#4ade80', courtyard: '#a3e635',
      balcony: '#d6d3d1', study: '#d8b4fe', utility: '#cbd5e1', lift: '#64748b'
    };

    this.plan.floors.forEach((fl, fi) => {
      const z0 = fi * (floorH + explodeGap);
      const b = fl.buildable;
      const bx0 = b.x - hw, by0 = b.y - hl;
      const bx1 = bx0 + b.w, by1 = by0 + b.h;

      // Floor Slab
      addBox(bx0 - 0.6, by0 - 0.6, z0, bx1 + 0.6, by1 + 0.6, z0 + 0.9, isDark ? '#3a4847' : '#d5ddd9', isDark ? '#1e2827' : '#b2beb8');

      // Extrude rooms as crisp architectural walls
      const showSolidExterior = this.explode < 0.15;
      fl.rooms.forEach(r => {
        const rx0 = r.x - hw, ry0 = r.y - hl;
        const rx1 = rx0 + r.w, ry1 = ry0 + r.h;
        if (r.type === 'garden' || r.type === 'courtyard') {
          pushQuad([[rx0,ry0,z0+1.0],[rx1,ry0,z0+1.0],[rx1,ry1,z0+1.0],[rx0,ry1,z0+1.0]], roomColors[r.type], isDark ? '#2a3a35' : '#65a30d', 0.6);
          return;
        }
        const hBox = showSolidExterior ? (floorH - 0.9) : 4.2;
        const hex = showSolidExterior ? (isDark ? '#4a5a5d' : st.wall) : (roomColors[r.type] || '#cbd5e1');
        addBox(rx0 + 0.18, ry0 + 0.18, z0 + 0.9, rx1 - 0.18, ry1 - 0.18, z0 + 0.9 + hBox, hex, isDark ? '#1f2b2b' : '#b0bab7');

        // Front glazing band on exterior-facing living/bedroom walls
        if (showSolidExterior && r.winWalls && r.winWalls.includes('bottom')) {
          const wx0 = rx0 + r.w * 0.22, wx1 = rx1 - r.w * 0.22;
          pushQuad([[wx0, ry1 + 0.05, z0 + 3.2], [wx1, ry1 + 0.05, z0 + 3.2], [wx1, ry1 + 0.05, z0 + 7.6], [wx0, ry1 + 0.05, z0 + 7.6]], isDark ? 'rgba(56,189,248,0.6)' : 'rgba(14,165,233,0.48)', '#1e293b', 0.9);
        }
      });

      // Roof Slab & Parapet on top floor
      if (fi === floors - 1 && this.explode < 0.22) {
        const rz = z0 + floorH;
        addBox(bx0 - 1.1, by0 - 1.1, rz, bx1 + 1.1, by1 + 1.1, rz + 0.9, st.parapet, isDark ? '#0f172a' : '#334155');
        // Rooftop parapet trim
        const pH = 2.6;
        addBox(bx0 - 0.4, by0 - 0.4, rz + 0.9, bx1 + 0.4, by0 + 0.4, rz + pH, st.wall, '#64748b');
        addBox(bx0 - 0.4, by1 - 0.4, rz + 0.9, bx1 + 0.4, by1 + 0.4, rz + pH, st.wall, '#64748b');
        // Stair head-room mumty
        addBox(bx0 + 1.2, by0 + 2, rz + 0.9, bx0 + Math.min(8, b.w * 0.3), by0 + Math.min(11, b.h * 0.3), rz + 7.4, st.wall, '#64748b');
        // Rooftop Solar Panels
        if (this.plan.brief.extras?.solar) {
          const sx0 = bx0 + b.w * 0.45, sy0 = by0 + b.h * 0.28;
          for (let k = 0; k < 3; k++) {
            pushQuad(
              [[sx0 + k * 4.2, sy0, rz + 1.3], [sx0 + k * 4.2 + 3.4, sy0, rz + 1.3], [sx0 + k * 4.2 + 3.4, sy0 + 6.5, rz + 3.0], [sx0 + k * 4.2, sy0 + 6.5, rz + 3.0]],
              '#173b6e', '#93c5fd', 0.9
            );
          }
        }
      }
    });

    // Painter's Sort back-to-front
    faces.sort((a, b) => a.depth - b.depth);
    faces.forEach(f => {
      ctx.beginPath();
      ctx.moveTo(f.pr[0].x, f.pr[0].y);
      for (let i = 1; i < f.pr.length; i++) ctx.lineTo(f.pr[i].x, f.pr[i].y);
      ctx.closePath();
      ctx.fillStyle = f.color;
      ctx.fill();
      if (f.stroke) {
        ctx.strokeStyle = f.stroke;
        ctx.lineWidth = f.strokeW;
        ctx.stroke();
      }
    });

    // Subtle helper caption
    ctx.fillStyle = isDark ? 'rgba(226,232,240,0.65)' : 'rgba(30,41,59,0.6)';
    ctx.font = '600 11px "Plus Jakarta Sans", sans-serif';
    ctx.fillText(`Drag to orbit · Scroll to zoom · ${floors === 1 ? 'G' : 'G+' + (floors - 1)} · ARD Corp`, 18, 26);
  }
}
