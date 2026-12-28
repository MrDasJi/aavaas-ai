// ==========================================================================
// Aavaas AI by ARD Corp — Main Interactive Application Controller
// ==========================================================================

import { CITY_RATES_2026, QUALITY_GRADES, ARCH_STYLES, VASTU_ZONES, THEMES } from './data.js';
import { t, tRoom, tMat, tPhase, tDir } from './i18n.js';
import { parseBriefPrompt } from './prompt-parser.js';
import { generateAllVariants, buildAiSuggestions, getSetbacks } from './naksha-engine.js';
import { computeCostEstimate, computeLoanEMI, formatINR, formatINRExact } from './cost-engine.js';
import { renderNakshaSVG, renderElevationSVG, formatDim, formatArea } from './renderer-2d.js';
import { House3DViewer } from './renderer-3d.js';

const STORAGE_KEY = 'aavaas_ai_vault_v1';
const PREF_KEY = 'aavaas_ai_prefs_v1';

const state = {
  view: 'design',
  lang: 'en',
  unit: 'ft',
  theme: 'emerald',
  mode: 'light',
  brief: {
    width: 30,
    length: 45,
    city: 'delhi',
    facing: 'E',
    bhk: 3,
    floors: 2,
    quality: 'standard',
    masonry: 'aac',
    setbackPreset: 'standard',
    style: 'modern',
    includeExtras: true,
    extras: {
      parking: true,
      pooja: true,
      garden: false,
      courtyard: false,
      balcony: true,
      study: false,
      lift: false,
      solar: false
    }
  },
  variants: [],
  activeVariantIdx: 0,
  activeFloorIdx: 0,
  studioSubmode: '2d',
  zoom: 1,
  selectedRoomId: null,
  layers: { dims: true, furn: true, vastu: false, setback: true, columns: true, sun: false },
  vault: [],
  compareIds: []
};

let viewer3D = null;
let toastTimer = null;

// ── Utilities ──
const $ = id => document.getElementById(id);
const activePlan = () => state.variants[state.activeVariantIdx] || state.variants[0];

function showToast(msg) {
  const el = $('toast');
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove('show'), 2500);
}

function loadPrefsAndVault() {
  try {
    const prefs = JSON.parse(localStorage.getItem(PREF_KEY) || '{}');
    if (prefs.theme) state.theme = prefs.theme;
    if (prefs.mode) state.mode = prefs.mode;
    if (prefs.lang) state.lang = prefs.lang;
    if (prefs.unit) state.unit = prefs.unit;
  } catch {}
  try {
    state.vault = JSON.parse(localStorage.getItem(STORAGE_KEY) || '[]');
    if (!Array.isArray(state.vault)) state.vault = [];
  } catch { state.vault = []; }
}

function savePrefs() {
  try {
    localStorage.setItem(PREF_KEY, JSON.stringify({
      theme: state.theme, mode: state.mode, lang: state.lang, unit: state.unit
    }));
  } catch {}
}

function saveVault() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state.vault)); } catch {}
}

// ── Theme & Language Application ──
function applyTheme() {
  document.documentElement.setAttribute('data-theme', state.theme);
  document.documentElement.setAttribute('data-mode', state.mode);
  $('mode-light-btn').classList.toggle('active', state.mode === 'light');
  $('mode-dark-btn').classList.toggle('active', state.mode === 'dark');
  document.querySelectorAll('.swatch-btn').forEach(b => {
    b.classList.toggle('active', b.dataset.themeId === state.theme);
  });
  if (state.variants.length) {
    renderStudioCanvas();
    if (state.view === 'cost') renderCostView();
  }
}

function applyTranslations() {
  document.querySelectorAll('[data-i18n]').forEach(el => {
    el.textContent = t(state.lang, el.dataset.i18n);
  });
  document.querySelectorAll('[data-i18n-placeholder]').forEach(el => {
    el.setAttribute('placeholder', t(state.lang, el.dataset.i18nPlaceholder));
  });
  renderThemeSwatches();
  renderBriefControls();
  updateTopbarMeta();
  if (state.variants.length) {
    renderStudio();
    renderCostView();
    renderVastuView();
    renderVault();
  }
}

function renderThemeSwatches() {
  $('theme-swatch-list').innerHTML = THEMES.map(th => `
    <button class="swatch-btn ${state.theme === th.id ? 'active' : ''}" data-theme-id="${th.id}">
      <span class="swatch-dot" style="background:${th.dot}"></span>
      <span>${t(state.lang, th.labelKey)}</span>
    </button>
  `).join('');
  $('theme-swatch-list').querySelectorAll('.swatch-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      state.theme = btn.dataset.themeId;
      savePrefs();
      applyTheme();
      $('theme-popover').classList.remove('open');
      showToast(t(state.lang, THEMES.find(x => x.id === state.theme).labelKey));
    });
  });
}

// ── Navigation ──
function switchView(viewName) {
  state.view = viewName;
  document.querySelectorAll('.view').forEach(v => v.classList.toggle('active', v.id === `view-${viewName}`));
  document.querySelectorAll('[data-nav]').forEach(b => b.classList.toggle('active', b.dataset.nav === viewName));
  updateTopbarMeta();
  if (viewName === 'studio') {
    renderStudio();
    setTimeout(() => { if (viewer3D && state.studioSubmode === '3d') viewer3D.render(); }, 60);
  }
  if (viewName === 'cost') renderCostView();
  if (viewName === 'vastu') renderVastuView();
  if (viewName === 'vault') renderVault();
  window.scrollTo({ top: 0, behavior: 'smooth' });
}

function updateTopbarMeta() {
  const titles = {
    design: t(state.lang, 'navDesign'),
    studio: t(state.lang, 'navStudio'),
    cost: t(state.lang, 'navCost'),
    vastu: t(state.lang, 'navVastu'),
    vault: t(state.lang, 'navVault')
  };
  $('topbar-title').textContent = titles[state.view] || 'Aavaas AI';
  const b = state.brief;
  const flLabel = b.floors === 1 ? 'G' : `G+${b.floors - 1}`;
  $('topbar-summary').textContent = `${b.width}×${b.length} ft · ${b.facing} · ${b.bhk}BHK · ${flLabel}`;
  $('nav-floor-badge').textContent = flLabel;
  $('nav-vault-count').textContent = state.vault.length;
  const plan = activePlan();
  if (plan) $('nav-vastu-badge').textContent = plan.vastuScore;
}

// ── Brief Form Rendering ──
function renderBriefControls() {
  const b = state.brief;

  // Cities
  const citySel = $('inp-city');
  citySel.innerHTML = Object.values(CITY_RATES_2026)
    .map(c => `<option value="${c.id}" ${c.id === b.city ? 'selected' : ''}>${c.name} · ₹${c.standard}</option>`)
    .join('');

  $('inp-width').value = b.width;
  $('inp-length').value = b.length;

  // Facing Compass
  const dirs = [
    ['N', 'Kubera'], ['NE', 'Ishanya'], ['E', 'Indra'], ['SE', 'Agni'],
    ['S', 'Yama'], ['SW', 'Nairuti'], ['W', 'Varuna'], ['NW', 'Vayu']
  ];
  $('facing-grid').innerHTML = dirs.map(([d, sub]) => `
    <button class="facing-btn ${b.facing === d ? 'active' : ''}" data-facing="${d}">
      ${tDir(state.lang, d)}<span>${sub}</span>
    </button>
  `).join('');
  $('facing-grid').querySelectorAll('.facing-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.facing = btn.dataset.facing; syncBriefUI(); });
  });

  // BHK
  $('bhk-group').innerHTML = [1, 2, 3, 4, 5].map(n => `
    <button class="seg-btn ${b.bhk === n ? 'active' : ''}" data-bhk="${n}">${n}</button>
  `).join('');
  $('bhk-group').querySelectorAll('.seg-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.bhk = +btn.dataset.bhk; syncBriefUI(); });
  });

  // Floors
  const floorOpts = [[1, 'G'], [2, 'G+1'], [3, 'G+2'], [4, 'G+3']];
  $('floors-group').innerHTML = floorOpts.map(([n, lbl]) => `
    <button class="seg-btn ${b.floors === n ? 'active' : ''}" data-floors="${n}">${lbl}</button>
  `).join('');
  $('floors-group').querySelectorAll('.seg-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.floors = +btn.dataset.floors; syncBriefUI(); });
  });

  // Quality Grade
  const qOpts = [['basic', 'qBasic'], ['standard', 'qStandard'], ['premium', 'qPremium'], ['luxury', 'qLuxury']];
  $('quality-group').innerHTML = qOpts.map(([k, lk]) => `
    <button class="seg-btn ${b.quality === k ? 'active' : ''}" data-q="${k}">${t(state.lang, lk)}</button>
  `).join('');
  $('quality-group').querySelectorAll('.seg-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.quality = btn.dataset.q; syncBriefUI(); });
  });

  // Masonry
  $('masonry-group').innerHTML = [
    ['aac', t(state.lang, 'aacBlock')],
    ['brick', t(state.lang, 'redBrick')]
  ].map(([k, lbl]) => `
    <button class="seg-btn ${b.masonry === k ? 'active' : ''}" data-masonry="${k}">${lbl}</button>
  `).join('');
  $('masonry-group').querySelectorAll('.seg-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.masonry = btn.dataset.masonry; syncBriefUI(); });
  });

  // Setbacks
  const sbOpts = [['compact', 'sbCompact'], ['standard', 'sbStandard'], ['spacious', 'sbSpacious']];
  $('setback-group').innerHTML = sbOpts.map(([k, lk]) => `
    <button class="seg-btn ${b.setbackPreset === k ? 'active' : ''}" data-sb="${k}">${t(state.lang, lk)}</button>
  `).join('');
  $('setback-group').querySelectorAll('.seg-btn').forEach(btn => {
    btn.addEventListener('click', () => { b.setbackPreset = btn.dataset.sb; syncBriefUI(); });
  });

  // Extras
  const extrasList = [
    ['parking', 'carParking'], ['pooja', 'poojaRoom'], ['garden', 'garden'],
    ['courtyard', 'courtyard'], ['balcony', 'balcony'], ['study', 'studyRoom'],
    ['lift', 'lift'], ['solar', 'solar']
  ];
  $('extras-grid').innerHTML = extrasList.map(([k, lk]) => `
    <button class="toggle-chip ${b.extras[k] ? 'active' : ''}" data-extra="${k}">
      ${b.extras[k] ? '✓' : '+'} ${t(state.lang, lk)}
    </button>
  `).join('');
  $('extras-grid').querySelectorAll('.toggle-chip').forEach(btn => {
    btn.addEventListener('click', () => {
      const k = btn.dataset.extra;
      b.extras[k] = !b.extras[k];
      syncBriefUI();
    });
  });

  // Architectural Styles
  const styleKeys = [
    ['modern', 'styleModern', 'styleModernSub'],
    ['contemporary', 'styleContemporary', 'styleContemporarySub'],
    ['tropical', 'styleTropical', 'styleTropicalSub'],
    ['neoclassical', 'styleNeoclassical', 'styleNeoclassicalSub']
  ];
  $('style-grid').innerHTML = styleKeys.map(([id, tk, sk]) => `
    <button class="style-card ${b.style === id ? 'active' : ''}" data-style="${id}">
      <strong>${t(state.lang, tk)}</strong>
      <small>${t(state.lang, sk)}</small>
    </button>
  `).join('');
  $('style-grid').querySelectorAll('.style-card').forEach(btn => {
    btn.addEventListener('click', () => { b.style = btn.dataset.style; syncBriefUI(); });
  });

  updateLiveRail();
}

function updateLiveRail() {
  const b = state.brief;
  const plotSqFt = Math.round(b.width * b.length);
  const sb = getSetbacks(b);
  const bw = Math.max(10, b.width - sb.left - sb.right);
  const bl = Math.max(12, b.length - sb.front - sb.rear);
  const approxBuilt = Math.round(bw * bl * b.floors * 0.96);
  const est = computeCostEstimate(approxBuilt, b);

  $('brief-area-badge').textContent = `${plotSqFt.toLocaleString('en-IN')} sq ft · ${Math.round(plotSqFt / 9)} gaj`;
  $('rail-cost').textContent = formatINR(est.grandTotal);
  $('rail-cost-sub').textContent = b.includeExtras ? t(state.lang, 'includesExtras') : `${est.city.name} · Civil only`;
  $('rail-plot-area').textContent = formatArea(plotSqFt, state.unit);
  $('rail-built-area').textContent = formatArea(approxBuilt, state.unit);
  $('rail-rate').textContent = `₹${est.ratePerSqFt.toLocaleString('en-IN')}${t(state.lang, 'perSqFt')}`;
  $('rail-timeline').textContent = `${est.totalMonths} ${t(state.lang, 'months')}`;

  // Mini live plot footprint SVG
  const maxW = 140, maxH = 72;
  const sc = Math.min(maxW / b.width, maxH / b.length);
  const pw = b.width * sc, pl = b.length * sc;
  const ox = (180 - pw) / 2, oy = Math.max(8, (80 - pl) / 2 + 4);
  $('mini-plot-svg').innerHTML = `<svg width="180" height="106" viewBox="0 0 180 106">
    <rect x="${ox}" y="${oy}" width="${pw}" height="${pl}" rx="3" fill="var(--surface)" stroke="var(--text-muted)" stroke-dasharray="3,2" stroke-width="1"/>
    <rect x="${ox + sb.left * sc}" y="${oy + sb.rear * sc}" width="${bw * sc}" height="${bl * sc}" rx="2" fill="var(--accent-soft)" stroke="var(--accent)" stroke-width="1.6"/>
    <text x="90" y="${Math.min(100, oy + pl + 13)}" text-anchor="middle" font-size="8.5" font-weight="700" fill="var(--text-muted)">${b.width} × ${b.length} ft · ${b.facing} ROAD</text>
  </svg>`;
  updateTopbarMeta();
}

function syncBriefUI() {
  renderBriefControls();
  // Silently regenerate active variants so Cost/Vastu stay live
  state.variants = generateAllVariants(state.brief);
  if (state.activeFloorIdx >= state.brief.floors) state.activeFloorIdx = 0;
  updateTopbarMeta();
}

// ── Animated AI Plan Generation ──
function runSynthesisAndOpen() {
  const overlay = $('synth-overlay');
  const steps = overlay.querySelectorAll('.synth-step');
  steps.forEach(s => s.classList.remove('done'));
  overlay.classList.add('open');

  state.variants = generateAllVariants(state.brief);
  state.activeVariantIdx = 0;
  state.activeFloorIdx = 0;
  state.selectedRoomId = null;

  const delays = [180, 420, 680, 920];
  delays.forEach((d, idx) => {
    setTimeout(() => steps[idx].classList.add('done'), d);
  });
  setTimeout(() => {
    overlay.classList.remove('open');
    switchView('studio');
    showToast(`3 AI layouts generated for ${state.brief.width}×${state.brief.length} ft`);
  }, 1180);
}

// ── Blueprint Studio Rendering ──
function renderStudio() {
  const plan = activePlan();
  if (!plan) return;

  // Variant Tabs
  $('variant-strip').innerHTML = state.variants.map((v, i) => `
    <button class="variant-tab ${i === state.activeVariantIdx ? 'active' : ''}" data-vi="${i}">
      <span>${t(state.lang, v.labelKey)}</span>
      <span class="variant-score tabular">${v.vastuScore}</span>
    </button>
  `).join('');
  $('variant-strip').querySelectorAll('.variant-tab').forEach(btn => {
    btn.addEventListener('click', () => {
      state.activeVariantIdx = +btn.dataset.vi;
      state.selectedRoomId = null;
      renderStudio();
    });
  });

  // Floor Pills
  const fKeys = ['floorG', 'floor1', 'floor2', 'floor3'];
  $('floor-pills').innerHTML = plan.floors.map((_, i) => `
    <button class="floor-pill ${i === state.activeFloorIdx ? 'active' : ''}" data-fi="${i}">${t(state.lang, fKeys[i] || 'floor1')}</button>
  `).join('');
  $('floor-pills').querySelectorAll('.floor-pill').forEach(btn => {
    btn.addEventListener('click', () => {
      state.activeFloorIdx = +btn.dataset.fi;
      state.selectedRoomId = null;
      renderStudio();
    });
  });

  // Layer Bar
  const layerMeta = [
    ['dims', 'layerDims'], ['furn', 'layerFurn'], ['vastu', 'layerVastu'],
    ['setback', 'layerSetback'], ['columns', 'layerColumns'], ['sun', 'layerSun']
  ];
  $('layer-bar').style.display = state.studioSubmode === '2d' ? 'flex' : 'none';
  $('layer-bar').innerHTML = layerMeta.map(([k, lk]) => `
    <button class="layer-chip ${state.layers[k] ? 'active' : ''}" data-layer="${k}">${t(state.lang, lk)}</button>
  `).join('');
  $('layer-bar').querySelectorAll('.layer-chip').forEach(btn => {
    btn.addEventListener('click', () => {
      const k = btn.dataset.layer;
      state.layers[k] = !state.layers[k];
      btn.classList.toggle('active', state.layers[k]);
      renderStudioCanvas();
    });
  });

  // Inspector & Room List
  const floor = plan.floors[state.activeFloorIdx] || plan.floors[0];
  $('studio-vastu-pill').textContent = `Vastu ${plan.vastuScore}/100`;
  $('studio-vastu-pill').className = `pill-status tabular ${plan.vastuScore >= 82 ? 'pill-good' : plan.vastuScore >= 70 ? 'pill-warn' : 'pill-risk'}`;
  $('studio-floor-area').textContent = formatArea(floor.builtUpArea, state.unit);

  const est = computeCostEstimate(plan.totalBuiltUp, plan.brief);
  $('studio-cost-mini').textContent = formatINR(est.grandTotal);
  $('studio-nbc-summary').textContent = `NBC 2026: ${plan.nbcPass}/${plan.nbcTotal} spaces compliant (${plan.nbcScore}%)`;

  const dotMap = { living: '#10b981', master: '#3b82f6', bedroom: '#6366f1', kitchen: '#f59e0b', bath: '#06b6d4', pooja: '#eab308', stair: '#64748b', parking: '#475569', garden: '#22c55e', courtyard: '#84cc16' };
  $('room-list').innerHTML = floor.rooms.map(r => {
    const vClass = r.vastu.status === 'good' ? 'pill-good' : r.vastu.status === 'risk' ? 'pill-risk' : 'pill-warn';
    const vLbl = r.vastu.status === 'good' ? t(state.lang, 'statusGood') : r.vastu.status === 'risk' ? t(state.lang, 'statusRisk') : t(state.lang, 'statusWarn');
    return `<button class="room-row ${state.selectedRoomId === r.id ? 'selected' : ''}" data-rid="${r.id}">
      <span class="room-dot" style="background:${dotMap[r.type] || '#94a3b8'}"></span>
      <div class="room-row-info">
        <strong>${tRoom(state.lang, r.type)}</strong>
        <small class="tabular">${formatDim(r.w, state.unit)} × ${formatDim(r.h, state.unit)} · ${formatArea(r.area, state.unit)}</small>
      </div>
      <span class="pill-status ${vClass}">${vLbl}</span>
    </button>`;
  }).join('');

  $('room-list').querySelectorAll('.room-row').forEach(row => {
    row.addEventListener('click', () => selectRoom(row.dataset.rid));
  });

  renderInspectorDetail();
  renderStudioCanvas();
}

function selectRoom(roomId) {
  state.selectedRoomId = roomId;
  renderInspectorDetail();
  document.querySelectorAll('.room-row').forEach(el => el.classList.toggle('selected', el.dataset.rid === roomId));
  renderStudioCanvas();
}

function renderInspectorDetail() {
  const plan = activePlan();
  const floor = plan.floors[state.activeFloorIdx] || plan.floors[0];
  const room = floor.rooms.find(r => r.id === state.selectedRoomId);
  if (!room) {
    $('inspector-detail').innerHTML = t(state.lang, 'clickRoomHint');
    return;
  }
  const vClass = room.vastu.status === 'good' ? 'pill-good' : room.vastu.status === 'risk' ? 'pill-risk' : 'pill-warn';
  $('inspector-detail').innerHTML = `
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px">
      <strong style="font-size:0.96rem;color:var(--text)">${tRoom(state.lang, room.type)}</strong>
      <span class="pill-status ${vClass}">${room.vastu.zone} · ${room.vastu.deity}</span>
    </div>
    <div class="tabular" style="font-size:0.84rem;color:var(--text-secondary);margin-bottom:8px">
      ${formatDim(room.w, state.unit)} × ${formatDim(room.h, state.unit)} · <strong>${formatArea(room.area, state.unit)}</strong>
    </div>
    <div style="font-size:0.8rem;margin-bottom:6px;color:var(--text)">${room.vastu.note}</div>
    <div style="font-size:0.76rem;color:${room.nbc.ok ? 'var(--status-good)' : 'var(--status-warn)'};font-weight:600">✓ ${room.nbc.label}</div>
  `;
}

function renderStudioCanvas() {
  const plan = activePlan();
  if (!plan) return;
  const stage = $('svg-stage');
  const canvas3d = $('canvas-3d');
  const ctrl3d = $('controls-3d');

  if (state.studioSubmode === '3d') {
    stage.style.display = 'none';
    canvas3d.style.display = 'block';
    ctrl3d.style.display = 'flex';
    if (!viewer3D) viewer3D = new House3DViewer(canvas3d);
    viewer3D.setPlan(plan, state.mode);
    return;
  }

  canvas3d.style.display = 'none';
  ctrl3d.style.display = 'none';
  stage.style.display = 'flex';

  if (state.studioSubmode === 'elev') {
    stage.innerHTML = renderElevationSVG(plan, state.mode);
  } else {
    stage.innerHTML = renderNakshaSVG(plan, state.activeFloorIdx, {
      lang: state.lang,
      unit: state.unit,
      mode: state.mode,
      selectedRoomId: state.selectedRoomId,
      layers: state.layers,
      interactive: true,
      showTitleBlock: true
    });
    stage.querySelectorAll('.room-node').forEach(node => {
      node.addEventListener('click', () => selectRoom(node.dataset.roomId));
    });
  }
  const svgEl = stage.querySelector('svg');
  if (svgEl) svgEl.style.transform = `scale(${state.zoom})`;
}

// ── Cost & BOQ View ──
function renderCostView() {
  const plan = activePlan();
  if (!plan) return;
  const est = computeCostEstimate(plan.totalBuiltUp, state.brief);

  $('cost-band-display').textContent = `${formatINR(est.bandLow)} – ${formatINR(est.bandHigh)}`;
  $('cost-city-spec').textContent = `${est.city.name} · ${state.brief.quality.toUpperCase()} Finish · ${est.area.toLocaleString('en-IN')} sq ft · ${est.grade.finishingSpec}`;
  $('kpi-rate').textContent = `₹${est.ratePerSqFt.toLocaleString('en-IN')}/sf`;
  $('kpi-area').textContent = formatArea(est.area, state.unit);
  $('kpi-timeline').textContent = `${est.totalMonths} ${t(state.lang, 'months')}`;
  $('boq-masonry-pill').textContent = est.masonryType === 'aac'
    ? `AAC (saves ~${formatINR(est.aacVsBrickSavings)})`
    : 'Red Clay Bricks';
  $('phases-total-months').textContent = `${est.totalMonths} mo`;

  // Donut Chart
  const parts = [
    { label: t(state.lang, 'coreMaterials'), val: est.materialsAmt, color: 'var(--accent)' },
    { label: t(state.lang, 'labour'), val: est.labourAmt, color: 'var(--accent-2)' },
    { label: t(state.lang, 'overheadExtras'), val: est.extrasBuffer + est.addOnsCost, color: 'hsl(34 74% 52%)' }
  ].filter(p => p.val > 0);
  const sum = parts.reduce((a, p) => a + p.val, 0);
  const r = 46, circ = 2 * Math.PI * r;
  let offset = 0;
  const arcs = parts.map(p => {
    const len = (p.val / sum) * circ;
    const svgArc = `<circle cx="62" cy="62" r="${r}" fill="none" stroke="${p.color}" stroke-width="18" stroke-dasharray="${len} ${circ - len}" stroke-dashoffset="${-offset}" transform="rotate(-90 62 62)"/>`;
    offset += len;
    return svgArc;
  }).join('');

  $('cost-donut-wrap').innerHTML = `
    <svg width="124" height="124" viewBox="0 0 124 124" style="flex-shrink:0">
      ${arcs}
      <text x="62" y="59" text-anchor="middle" font-size="13" font-weight="800" fill="var(--text)">${formatINR(est.grandTotal)}</text>
      <text x="62" y="73" text-anchor="middle" font-size="9" font-weight="600" fill="var(--text-muted)">TOTAL</text>
    </svg>
    <div class="donut-legend">
      ${parts.map(p => `<div class="legend-row">
        <span class="legend-label"><span class="legend-swatch" style="background:${p.color}"></span>${p.label}</span>
        <strong class="tabular">${formatINR(p.val)} (${Math.round((p.val / sum) * 100)}%)</strong>
      </div>`).join('')}
    </div>
  `;

  // BOQ Table
  $('boq-tbody').innerHTML = est.boq.map(row => `
    <tr>
      <td><strong>${tMat(state.lang, row.key)}</strong><br><small style="color:var(--text-muted)">${row.rate}</small></td>
      <td class="tabular" style="color:var(--text-secondary)">${row.qty}</td>
      <td class="tabular"><strong>${formatINR(row.amount)}</strong></td>
    </tr>
  `).join('') + (est.addOnsCost > 0 ? `<tr><td><strong>Lift / Solar Add-ons</strong></td><td style="color:var(--text-muted)">Configured</td><td class="tabular"><strong>${formatINR(est.addOnsCost)}</strong></td></tr>` : '');

  // Phases
  $('phases-list').innerHTML = est.phases.map(p => `
    <div>
      <div style="display:flex;justify-content:space-between;font-size:0.83rem;margin-bottom:2px">
        <span><strong>${tPhase(state.lang, p.id)}</strong> <small style="color:var(--text-muted)">· ${p.weeks}w</small></span>
        <strong class="tabular">${formatINR(p.amount)} (${Math.round(p.pct * 100)}%)</strong>
      </div>
      <div class="progress-track"><div class="progress-fill" style="width:${Math.round(p.pct * 100 * 4.5)}%"></div></div>
    </div>
  `).join('');

  // Contract Comparison
  const modes = [
    [t(state.lang, 'turnkey'), est.contracts.turnkey, 'Zero-hassle, single agreement'],
    [t(state.lang, 'labourOnly'), est.contracts.labourOnly, 'Save ~11% by buying materials directly'],
    [t(state.lang, 'selfManaged'), est.contracts.selfManaged, 'Max savings (~17%), requires daily supervision']
  ];
  $('contract-list').innerHTML = modes.map(([lbl, amt, note]) => `
    <div style="display:flex;justify-content:space-between;align-items:center;padding:10px 12px;border-radius:var(--radius-sm);background:var(--bg-subtle)">
      <div><strong style="font-size:0.86rem">${lbl}</strong><div style="font-size:0.74rem;color:var(--text-muted)">${note}</div></div>
      <strong class="tabular" style="font-size:0.96rem">${formatINR(amt)}</strong>
    </div>
  `).join('');

  updateEMI(est.grandTotal);
}

function updateEMI(totalBudget) {
  const plan = activePlan();
  const baseTotal = totalBudget || (plan ? computeCostEstimate(plan.totalBuiltUp, state.brief).grandTotal : 4500000);
  const dpPct = +$('emi-dp').value;
  const rate = +$('emi-rate').value;
  const tenure = +$('emi-tenure').value;
  const loanAmt = baseTotal * (1 - dpPct / 100);
  const res = computeLoanEMI(loanAmt, rate, tenure);

  $('emi-dp-val').textContent = `${dpPct}% (${formatINR(baseTotal * dpPct / 100)})`;
  $('emi-rate-val').textContent = `${rate.toFixed(1)}%`;
  $('emi-tenure-val').textContent = `${tenure} ${t(state.lang, 'years')}`;
  $('emi-monthly').textContent = `${formatINRExact(res.emi)}/mo`;
  $('emi-principal').textContent = formatINR(loanAmt);
  $('emi-interest').textContent = formatINR(res.totalInterest);
}

// ── Vastu & AI Advisor View ──
function renderVastuView() {
  const plan = activePlan();
  if (!plan) return;
  const score = plan.vastuScore;
  const r = 52, circ = 2 * Math.PI * r;
  const dash = (score / 100) * circ;
  const ringColor = score >= 82 ? 'var(--status-good)' : score >= 70 ? 'var(--status-warn)' : 'var(--status-risk)';

  $('vastu-score-ring').innerHTML = `<svg width="136" height="136" viewBox="0 0 136 136">
    <circle cx="68" cy="68" r="${r}" fill="none" stroke="var(--bg-subtle)" stroke-width="12"/>
    <circle cx="68" cy="68" r="${r}" fill="none" stroke="${ringColor}" stroke-width="12" stroke-linecap="round" stroke-dasharray="${dash} ${circ - dash}" transform="rotate(-90 68 68)"/>
    <text x="68" y="66" text-anchor="middle" font-size="28" font-weight="800" fill="var(--text)">${score}</text>
    <text x="68" y="84" text-anchor="middle" font-size="11" font-weight="600" fill="var(--text-muted)">/ 100</text>
  </svg>`;
  $('vastu-facing-caption').textContent = `${tDir(state.lang, plan.brief.facing)} Facing · ${plan.brief.width}×${plan.brief.length} ft`;

  // 3×3 Vastu grid
  const allRooms = plan.floors.flatMap(f => f.rooms);
  $('vastu-grid').innerHTML = VASTU_ZONES.map(z => {
    const occupants = [...new Set(allRooms.filter(rm => rm.vastu?.zone === z.key).map(rm => tRoom(state.lang, rm.type)))];
    return `<div class="vastu-cell">
      <div class="vastu-cell-dir">${z.key} · ${z.deity}</div>
      <strong>${occupants.slice(0, 2).join(', ') || 'Open / Light'}</strong>
      <small>Ideal: ${z.ideal.slice(0, 2).join(', ')}</small>
    </div>`;
  }).join('');

  // AI Suggestions with one-click fixes
  const tips = buildAiSuggestions(plan, state.brief);
  $('ai-tips-list').innerHTML = tips.length ? tips.map(tip => `
    <div class="ai-tip-card">
      <div>
        <strong style="display:block;font-size:0.88rem;margin-bottom:3px">${tip.title}</strong>
        <small style="color:var(--text-secondary);font-size:0.79rem;line-height:1.4;display:block">${tip.desc}</small>
      </div>
      <button class="btn btn-primary btn-sm" data-tip-type="${tip.actionType}" data-tip-val="${tip.actionValue}">${t(state.lang, 'applyFix')}</button>
    </div>
  `).join('') : `<div class="card-sub">Your plan is well-optimized across Vastu, NBC 2026 &amp; material efficiency.</div>`;

  $('ai-tips-list').querySelectorAll('button[data-tip-type]').forEach(btn => {
    btn.addEventListener('click', () => {
      const type = btn.dataset.tipType;
      const val = btn.dataset.tipVal;
      if (type === 'variant') {
        const idx = state.variants.findIndex(v => v.id === val);
        if (idx >= 0) state.activeVariantIdx = idx;
      } else if (type === 'extra') {
        state.brief.extras[val] = true;
        syncBriefUI();
      } else if (type === 'masonry') {
        state.brief.masonry = val;
        syncBriefUI();
      } else if (type === 'floors') {
        state.brief.floors = +val;
        syncBriefUI();
      }
      renderVastuView();
      renderCostView();
      showToast(t(state.lang, 'applied'));
    });
  });

  // Room-by-room remedies
  $('vastu-remedies-list').innerHTML = plan.floors[0].rooms.map(rm => {
    const cls = rm.vastu.status === 'good' ? 'pill-good' : rm.vastu.status === 'risk' ? 'pill-risk' : 'pill-warn';
    const lbl = rm.vastu.status === 'good' ? t(state.lang, 'statusGood') : rm.vastu.status === 'risk' ? t(state.lang, 'statusRisk') : t(state.lang, 'statusWarn');
    return `<div style="display:flex;justify-content:space-between;align-items:flex-start;gap:10px;padding:10px 12px;border-radius:var(--radius-sm);background:var(--bg-subtle)">
      <div>
        <strong style="font-size:0.84rem">${tRoom(state.lang, rm.type)} · ${rm.vastu.zone}</strong>
        <div style="font-size:0.76rem;color:var(--text-secondary)">${rm.vastu.note}</div>
      </div>
      <span class="pill-status ${cls}">${lbl}</span>
    </div>`;
  }).join('');
}

// ── Saved Plans Vault ──
function saveCurrentPlan() {
  const plan = activePlan();
  if (!plan) return;
  const est = computeCostEstimate(plan.totalBuiltUp, plan.brief);
  const entry = {
    id: `plan_${Date.now()}`,
    name: `${plan.brief.width}×${plan.brief.length} ${plan.brief.bhk}BHK ${plan.brief.facing}`,
    savedAt: new Date().toLocaleDateString('en-IN'),
    variantId: plan.id,
    vastuScore: plan.vastuScore,
    totalBuiltUp: plan.totalBuiltUp,
    cost: est.grandTotal,
    brief: JSON.parse(JSON.stringify(plan.brief))
  };
  state.vault.unshift(entry);
  saveVault();
  updateTopbarMeta();
  showToast('Plan saved to Vault');
}

function renderVault() {
  const grid = $('vault-grid');
  $('compare-count').textContent = state.compareIds.length;
  $('btn-vault-compare').disabled = state.compareIds.length !== 2;

  if (!state.vault.length) {
    grid.innerHTML = `<div class="card card-lg" style="grid-column:1/-1;text-align:center;color:var(--text-secondary)">${t(state.lang, 'vaultEmpty')}</div>`;
    return;
  }

  grid.innerHTML = state.vault.map(item => {
    const previewPlan = generateAllVariants(item.brief).find(v => v.id === item.variantId) || generateAllVariants(item.brief)[0];
    const thumbSvg = renderNakshaSVG(previewPlan, 0, { lang: state.lang, mode: state.mode, interactive: false, showTitleBlock: false, layers: { dims: false, furn: true, setback: true, columns: false, vastu: false, sun: false } });
    const checked = state.compareIds.includes(item.id);
    return `<div class="project-card">
      <div class="project-thumb">${thumbSvg}</div>
      <div>
        <div style="display:flex;justify-content:space-between;align-items:center;gap:8px">
          <strong style="font-size:0.95rem">${item.name}</strong>
          <label style="font-size:0.74rem;display:flex;align-items:center;gap:4px;cursor:pointer;color:var(--text-muted)">
            <input type="checkbox" data-cmp="${item.id}" ${checked ? 'checked' : ''} style="accent-color:var(--accent)"/> Compare
          </label>
        </div>
        <div class="card-sub tabular" style="margin-top:3px">${formatINR(item.cost)} · ${formatArea(item.totalBuiltUp, state.unit)} · Vastu ${item.vastuScore}/100</div>
        <div style="font-size:0.72rem;color:var(--text-muted);margin-top:2px">${item.brief.city.toUpperCase()} · ${item.savedAt}</div>
      </div>
      <div class="project-actions">
        <button class="btn btn-primary btn-sm" style="flex:1" data-open="${item.id}">${t(state.lang, 'open')}</button>
        <button class="btn btn-secondary btn-sm" data-dup="${item.id}">${t(state.lang, 'duplicate')}</button>
        <button class="btn btn-ghost btn-sm" data-del="${item.id}">${t(state.lang, 'delete')}</button>
      </div>
    </div>`;
  }).join('');

  grid.querySelectorAll('[data-open]').forEach(b => b.addEventListener('click', () => {
    const item = state.vault.find(x => x.id === b.dataset.open);
    if (!item) return;
    state.brief = JSON.parse(JSON.stringify(item.brief));
    state.variants = generateAllVariants(state.brief);
    state.activeVariantIdx = Math.max(0, state.variants.findIndex(v => v.id === item.variantId));
    state.activeFloorIdx = 0;
    renderBriefControls();
    switchView('studio');
  }));
  grid.querySelectorAll('[data-dup]').forEach(b => b.addEventListener('click', () => {
    const item = state.vault.find(x => x.id === b.dataset.dup);
    if (!item) return;
    state.vault.unshift({ ...JSON.parse(JSON.stringify(item)), id: `plan_${Date.now()}`, name: `${item.name} (Copy)` });
    saveVault(); renderVault(); updateTopbarMeta();
  }));
  grid.querySelectorAll('[data-del]').forEach(b => b.addEventListener('click', () => {
    state.vault = state.vault.filter(x => x.id !== b.dataset.del);
    state.compareIds = state.compareIds.filter(id => id !== b.dataset.del);
    saveVault(); renderVault(); updateTopbarMeta();
  }));
  grid.querySelectorAll('[data-cmp]').forEach(chk => chk.addEventListener('change', () => {
    const id = chk.dataset.cmp;
    if (chk.checked) {
      if (state.compareIds.length >= 2) state.compareIds.shift();
      state.compareIds.push(id);
    } else {
      state.compareIds = state.compareIds.filter(x => x !== id);
    }
    renderVault();
  }));
}

function openCompareModal() {
  const items = state.compareIds.map(id => state.vault.find(v => v.id === id)).filter(Boolean);
  if (items.length !== 2) return;
  $('compare-body').innerHTML = items.map(it => `
    <div style="padding:14px;border-radius:var(--radius-md);background:var(--bg-subtle);border:1px solid var(--border)">
      <strong style="font-size:1rem">${it.name}</strong>
      <div class="stat-pair" style="margin:10px 0 0;border-bottom:none">
        <div class="stat-mini"><strong class="tabular">${formatINR(it.cost)}</strong><span>Budget</span></div>
        <div class="stat-mini"><strong class="tabular">${it.vastuScore}/100</strong><span>Vastu</span></div>
        <div class="stat-mini"><strong class="tabular">${formatArea(it.totalBuiltUp, state.unit)}</strong><span>Built-up</span></div>
        <div class="stat-mini"><strong>${it.brief.quality.toUpperCase()}</strong><span>Grade</span></div>
      </div>
    </div>
  `).join('');
  $('compare-modal').classList.add('open');
}

// ── Export Suite (SVG, PNG, Print PDF Dossier, WhatsApp Text) ──
function getExportSVG() {
  const plan = activePlan();
  return renderNakshaSVG(plan, state.activeFloorIdx, {
    lang: state.lang, unit: state.unit, mode: 'light',
    layers: state.layers, interactive: false, showTitleBlock: true
  });
}

function downloadSVG() {
  const svgStr = getExportSVG();
  const blob = new Blob([svgStr], { type: 'image/svg+xml;charset=utf-8' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = `AavaasAI_ARDCorp_${state.brief.width}x${state.brief.length}.svg`;
  a.click();
  showToast('SVG Blueprint downloaded');
}

function downloadPNG() {
  const svgStr = getExportSVG();
  const img = new Image();
  const blob = new Blob([svgStr], { type: 'image/svg+xml;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  img.onload = () => {
    const c = document.createElement('canvas');
    c.width = img.width * 2;
    c.height = img.height * 2;
    const ctx = c.getContext('2d');
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, c.width, c.height);
    ctx.drawImage(img, 0, 0, c.width, c.height);
    URL.revokeObjectURL(url);
    const a = document.createElement('a');
    a.href = c.toDataURL('image/png');
    a.download = `AavaasAI_ARDCorp_${state.brief.width}x${state.brief.length}.png`;
    a.click();
    showToast('High-res PNG downloaded');
  };
  img.src = url;
}

function printPDFDossier() {
  const plan = activePlan();
  const est = computeCostEstimate(plan.totalBuiltUp, state.brief);
  const svgStr = getExportSVG();
  $('print-dossier').innerHTML = `
    <div class="print-header">
      <div>
        <h1 style="font-size:22px;margin-bottom:2px">Aavaas AI — Architectural &amp; Cost Dossier</h1>
        <div style="font-size:12px;color:#475569">${plan.brief.width}×${plan.brief.length} ft · ${plan.brief.facing} Facing · ${plan.brief.bhk}BHK · ${plan.brief.floors === 1 ? 'G' : 'G+' + (plan.brief.floors - 1)} · ${est.city.name}</div>
      </div>
      <div style="text-align:right">
        <strong style="font-size:16px">ARD Corp</strong>
        <div style="font-size:11px;color:#475569">${new Date().toLocaleDateString('en-IN')}</div>
      </div>
    </div>
    <div class="print-svg-box">${svgStr}</div>
    <div class="print-grid">
      <div>
        <h3 style="margin-bottom:6px;font-size:13px">Summary Metrics</h3>
        <table class="print-table">
          <tr><td>Plot Area</td><td>${plan.plotArea} sq ft</td></tr>
          <tr><td>Total Built-up Area</td><td>${plan.totalBuiltUp} sq ft</td></tr>
          <tr><td>Ground Coverage</td><td>${plan.groundCoverage}%</td></tr>
          <tr><td>Vastu Score</td><td>${plan.vastuScore} / 100</td></tr>
          <tr><td>NBC 2026 Compliance</td><td>${plan.nbcScore}%</td></tr>
          <tr><td>Estimated Total Budget</td><td><strong>${formatINR(est.grandTotal)}</strong></td></tr>
          <tr><td>Budget Band</td><td>${formatINR(est.bandLow)} – ${formatINR(est.bandHigh)}</td></tr>
          <tr><td>Est. Construction Time</td><td>${est.totalMonths} months</td></tr>
        </table>
      </div>
      <div>
        <h3 style="margin-bottom:6px;font-size:13px">Bill of Quantities (BOQ)</h3>
        <table class="print-table">
          ${est.boq.map(r => `<tr><td>${tMat('en', r.key)} (${r.qty})</td><td>${formatINR(r.amount)}</td></tr>`).join('')}
        </table>
      </div>
    </div>
    <div class="print-footer">
      <span>Concept blueprint &amp; 2026 preliminary estimate. Confirm structural/setback rules with a licensed architect before sanction.</span>
      <strong>Developed by ARD Corp · Aavaas AI</strong>
    </div>
  `;
  $('export-modal').classList.remove('open');
  window.print();
}

function copyWhatsAppSummary() {
  const plan = activePlan();
  const est = computeCostEstimate(plan.totalBuiltUp, state.brief);
  const txt = `🏠 *Aavaas AI — Home Plan Summary*\n` +
    `Plot: ${plan.brief.width}×${plan.brief.length} ft (${plan.plotArea} sq ft)\n` +
    `Config: ${plan.brief.bhk}BHK · ${plan.brief.floors === 1 ? 'Ground' : 'G+' + (plan.brief.floors - 1)} · ${plan.brief.facing} Facing\n` +
    `City: ${est.city.name} (${plan.brief.quality.toUpperCase()})\n` +
    `Built-up: ${plan.totalBuiltUp} sq ft | Vastu: ${plan.vastuScore}/100 | NBC: ${plan.nbcScore}%\n` +
    `Est. Budget (2026): ${formatINR(est.bandLow)} – ${formatINR(est.bandHigh)}\n` +
    `Timeline: ~${est.totalMonths} months\n\n` +
    `_Generated with Aavaas AI · Developed by ARD Corp_`;
  navigator.clipboard?.writeText(txt).then(
    () => showToast('Summary copied for WhatsApp'),
    () => showToast('Copy ready')
  );
}

// ── Event Wiring ──
function bindEvents() {
  // Nav buttons (sidebar + mobile bottom nav)
  document.querySelectorAll('[data-nav]').forEach(btn => {
    btn.addEventListener('click', () => switchView(btn.dataset.nav));
  });

  // Topbar controls
  $('unit-select').value = state.unit;
  $('unit-select').addEventListener('change', e => {
    state.unit = e.target.value; savePrefs();
    renderBriefControls(); renderStudio(); renderCostView(); renderVault();
  });

  $('lang-select').value = state.lang;
  $('lang-select').addEventListener('change', e => {
    state.lang = e.target.value; savePrefs(); applyTranslations();
  });

  // Theme popover
  $('btn-theme-toggle').addEventListener('click', e => {
    e.stopPropagation();
    $('theme-popover').classList.toggle('open');
  });
  document.addEventListener('click', e => {
    if (!e.target.closest('.theme-popover-wrap')) $('theme-popover').classList.remove('open');
  });
  $('mode-light-btn').addEventListener('click', () => { state.mode = 'light'; savePrefs(); applyTheme(); });
  $('mode-dark-btn').addEventListener('click', () => { state.mode = 'dark'; savePrefs(); applyTheme(); });

  // Plot numeric inputs
  $('inp-width').addEventListener('input', e => {
    const v = Math.max(15, Math.min(120, +e.target.value || 30));
    state.brief.width = v;
    state.variants = generateAllVariants(state.brief);
    updateLiveRail();
  });
  $('inp-length').addEventListener('input', e => {
    const v = Math.max(20, Math.min(150, +e.target.value || 45));
    state.brief.length = v;
    state.variants = generateAllVariants(state.brief);
    updateLiveRail();
  });
  $('inp-city').addEventListener('change', e => {
    state.brief.city = e.target.value;
    updateLiveRail();
    if (state.view === 'cost') renderCostView();
  });

  // AI Prompt Bar & Quick Presets
  const handlePrompt = () => {
    const raw = $('ai-prompt-input').value;
    const { patch, parsedTags } = parseBriefPrompt(raw, state.brief);
    if (Object.keys(patch).length) {
      state.brief = { ...state.brief, ...patch, extras: { ...state.brief.extras, ...(patch.extras || {}) } };
      renderBriefControls();
      showToast(`AI understood: ${parsedTags.join(' · ')}`);
    }
    runSynthesisAndOpen();
  };
  $('btn-prompt-generate').addEventListener('click', handlePrompt);
  $('ai-prompt-input').addEventListener('keydown', e => { if (e.key === 'Enter') handlePrompt(); });
  $('btn-generate-main').addEventListener('click', runSynthesisAndOpen);

  document.querySelectorAll('.chip[data-preset]').forEach(ch => {
    ch.addEventListener('click', () => {
      $('ai-prompt-input').value = ch.dataset.preset;
      const { patch } = parseBriefPrompt(ch.dataset.preset, state.brief);
      state.brief = { ...state.brief, ...patch, extras: { ...state.brief.extras, ...(patch.extras || {}) } };
      renderBriefControls();
      updateLiveRail();
      showToast('Preset applied — click Generate AI Plan!');
    });
  });

  // Studio submodes
  $('studio-submodes').querySelectorAll('button').forEach(btn => {
    btn.addEventListener('click', () => {
      state.studioSubmode = btn.dataset.submode;
      $('studio-submodes').querySelectorAll('button').forEach(b => b.classList.toggle('active', b === btn));
      renderStudio();
      setTimeout(() => { if (viewer3D && state.studioSubmode === '3d') viewer3D.render(); }, 40);
    });
  });

  // HUD zoom controls
  $('hud-zoom-in').addEventListener('click', () => {
    if (state.studioSubmode === '3d' && viewer3D) viewer3D.zoomBy(0.15);
    else { state.zoom = Math.min(1.9, +(state.zoom + 0.15).toFixed(2)); renderStudioCanvas(); }
  });
  $('hud-zoom-out').addEventListener('click', () => {
    if (state.studioSubmode === '3d' && viewer3D) viewer3D.zoomBy(-0.15);
    else { state.zoom = Math.max(0.65, +(state.zoom - 0.15).toFixed(2)); renderStudioCanvas(); }
  });
  $('hud-zoom-reset').addEventListener('click', () => {
    if (state.studioSubmode === '3d' && viewer3D) viewer3D.resetView();
    else { state.zoom = 1; renderStudioCanvas(); }
  });

  // 3D sliders
  $('range-explode').addEventListener('input', e => { if (viewer3D) viewer3D.setExplode(e.target.value); });
  $('range-sun').addEventListener('input', e => { if (viewer3D) viewer3D.setSun(e.target.value); });

  // Jump to cost
  $('btn-jump-cost').addEventListener('click', () => switchView('cost'));

  // Extras toggle on Cost view
  $('chk-extras').addEventListener('change', e => {
    state.brief.includeExtras = e.target.checked;
    $('toggle-include-extras').classList.toggle('active', e.target.checked);
    updateLiveRail();
    renderCostView();
  });

  // EMI sliders
  ['emi-dp', 'emi-rate', 'emi-tenure'].forEach(id => {
    $(id).addEventListener('input', () => updateEMI());
  });

  // Save & Export
  $('btn-save-plan').addEventListener('click', saveCurrentPlan);
  const openExport = () => $('export-modal').classList.add('open');
  $('btn-topbar-export').addEventListener('click', openExport);
  $('btn-sidebar-export').addEventListener('click', openExport);
  $('btn-studio-export').addEventListener('click', openExport);
  $('close-export-modal').addEventListener('click', () => $('export-modal').classList.remove('open'));
  $('export-modal').addEventListener('click', e => { if (e.target === $('export-modal')) $('export-modal').classList.remove('open'); });
  $('exp-svg').addEventListener('click', downloadSVG);
  $('exp-png').addEventListener('click', downloadPNG);
  $('exp-pdf').addEventListener('click', printPDFDossier);
  $('exp-text').addEventListener('click', copyWhatsAppSummary);

  // Compare modal
  $('btn-vault-compare').addEventListener('click', openCompareModal);
  $('close-compare-modal').addEventListener('click', () => $('compare-modal').classList.remove('open'));
  $('compare-modal').addEventListener('click', e => { if (e.target === $('compare-modal')) $('compare-modal').classList.remove('open'); });

  // Vault JSON backup
  $('btn-vault-backup').addEventListener('click', () => {
    const blob = new Blob([JSON.stringify(state.vault, null, 2)], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'AavaasAI_ARDCorp_SavedPlans.json';
    a.click();
    showToast('Backup JSON exported');
  });

  window.addEventListener('resize', () => {
    if (viewer3D && state.view === 'studio' && state.studioSubmode === '3d') viewer3D.render();
  });
}

// ── Init ──
function init() {
  loadPrefsAndVault();
  state.variants = generateAllVariants(state.brief);
  renderThemeSwatches();
  applyTheme();
  bindEvents();
  applyTranslations();
  updateTopbarMeta();
}

init();
