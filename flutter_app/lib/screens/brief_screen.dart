import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../engines/cost_engine.dart';
import '../engines/naksha_engine.dart';
import '../engines/prompt_parser.dart';
import '../engines/wall_math.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

class BriefScreen extends StatefulWidget {
  const BriefScreen({
    super.key,
    required this.brief,
    required this.lang,
    required this.onChanged,
    required this.onGenerate,
    required this.onOpenCatalog,
  });

  final HouseBrief brief;
  final String lang;
  final VoidCallback onChanged;
  final VoidCallback onGenerate;
  final VoidCallback onOpenCatalog;

  @override
  State<BriefScreen> createState() => _BriefScreenState();
}

class _BriefScreenState extends State<BriefScreen> {
  final _promptCtrl = TextEditingController();
  late final TextEditingController _wCtrl;
  late final TextEditingController _lCtrl;
  late final TextEditingController _roadCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _blCtrl;
  late final TextEditingController _bwCtrl;
  late final TextEditingController _bhCtrl;

  @override
  void initState() {
    super.initState();
    _wCtrl = TextEditingController(text: _fmt(widget.brief.width));
    _lCtrl = TextEditingController(text: _fmt(widget.brief.length));
    _roadCtrl = TextEditingController(text: _fmt(widget.brief.roadWidthFt));
    _nameCtrl = TextEditingController(text: widget.brief.customName);
    _blCtrl = TextEditingController(text: _fmt(widget.brief.brickLenMm));
    _bwCtrl = TextEditingController(text: _fmt(widget.brief.brickWidMm));
    _bhCtrl = TextEditingController(text: _fmt(widget.brief.brickHgtMm));
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  void _syncTextFromBrief() {
    _wCtrl.text = _fmt(widget.brief.width);
    _lCtrl.text = _fmt(widget.brief.length);
    _roadCtrl.text = _fmt(widget.brief.roadWidthFt);
    _blCtrl.text = _fmt(widget.brief.brickLenMm);
    _bwCtrl.text = _fmt(widget.brief.brickWidMm);
    _bhCtrl.text = _fmt(widget.brief.brickHgtMm);
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _wCtrl.dispose();
    _lCtrl.dispose();
    _roadCtrl.dispose();
    _nameCtrl.dispose();
    _blCtrl.dispose();
    _bwCtrl.dispose();
    _bhCtrl.dispose();
    super.dispose();
  }

  void _runPrompt([String? preset]) {
    final text = preset ?? _promptCtrl.text;
    if (preset != null) _promptCtrl.text = preset;
    final res = applyPromptToBrief(text, widget.brief);
    _syncTextFromBrief();
    widget.onChanged();
    if (res.tags.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI understood: ${res.tags.join(' · ')}'), behavior: SnackBarBehavior.floating),
      );
    }
    if (preset == null) widget.onGenerate();
  }

  void _setPlotSize(double w, double l) {
    widget.brief.width = w;
    widget.brief.length = l;
    _wCtrl.text = _fmt(w);
    _lCtrl.text = _fmt(l);
    widget.onChanged();
  }

  void _applyBrickPreset(String id) {
    final b = widget.brief;
    b.brickPreset = id;
    switch (id) {
      case 'red_std': b.masonry = 'brick'; b.brickLenMm = 230; b.brickWidMm = 115; b.brickHgtMm = 75; break;
      case 'red_mod': b.masonry = 'brick'; b.brickLenMm = 190; b.brickWidMm = 90; b.brickHgtMm = 90; break;
      case 'fly_ash': b.masonry = 'brick'; b.brickLenMm = 230; b.brickWidMm = 110; b.brickHgtMm = 70; break;
      case 'aac_150': b.masonry = 'aac'; b.brickLenMm = 600; b.brickWidMm = 150; b.brickHgtMm = 200; break;
      case 'aac_100': b.masonry = 'aac'; b.brickLenMm = 600; b.brickWidMm = 100; b.brickHgtMm = 200; break;
    }
    _syncTextFromBrief();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final b = widget.brief;
    final sb = getSetbacks(b);
    final built = ((b.width - sb.left - sb.right).clamp(8, 120) * (b.length - sb.front - sb.rear).clamp(10, 150) * b.floors * 0.96).round();
    final est = computeCost(built, b);
    final plotArea = (b.width * b.length).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Text(tr(widget.lang, 'heroTitle'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: c.textPrimary, letterSpacing: -0.6, height: 1.15)),
        const SizedBox(height: 4),
        Text('Enter ANY custom plot (even 12×18 ft), pick shop, OTS, WC type, brick size & generate live 2D, 3D & foundation X-Ray.',
            style: TextStyle(fontSize: 12.8, color: c.textSecondary, height: 1.38)),
        const SizedBox(height: 12),

        // AI Prompt Box
        Container(
          padding: const EdgeInsets.fromLTRB(12, 5, 5, 5),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.border, width: 1.2),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: c.accent, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  onSubmitted: (_) => _runPrompt(),
                  style: TextStyle(fontSize: 13, color: c.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'e.g. 21x30 east shop + 1st floor separate wc ots',
                    hintStyle: TextStyle(fontSize: 12, color: c.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => _runPrompt(),
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.accentInk,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                ),
                child: const Icon(Icons.arrow_forward_rounded, size: 18),
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),

        // Popular plot sizes + 100 Plans shortcut
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ActionChip(
                avatar: Icon(Icons.grid_view_rounded, size: 15, color: c.accent),
                label: Text('Browse 100 Plans', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.accent)),
                backgroundColor: c.accentSoft,
                side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                onPressed: widget.onOpenCatalog,
              ),
              const SizedBox(width: 7),
              for (final sz in const [(12.0, 18.0), (15.0, 30.0), (18.0, 45.0), (21.0, 30.0), (30.0, 45.0), (40.0, 60.0)])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text('${sz.$1.toInt()}×${sz.$2.toInt()}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                    backgroundColor: c.surface,
                    side: BorderSide(color: c.border),
                    onPressed: () => _setPlotSize(sz.$1, sz.$2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Live Budget Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(widget.lang, 'liveBudget'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textMuted)),
                      Text(formatInr(est.grandTotal), style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: c.textPrimary, letterSpacing: -0.8)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                    child: Text('₹${est.ratePerSqFt}/sf', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _miniStat(c, '$plotArea sf (${(plotArea / 9).round()} gaj)', 'Plot Area'),
                  _miniStat(c, '$built sf', 'Built-up'),
                  _miniStat(c, '${est.totalMonths} mo', 'Timeline'),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: widget.onGenerate,
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(tr(widget.lang, 'generate'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 1. Custom Plot Size (NUMERIC + SLIDER down to 10×12 ft!)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sec(c, 'Custom Plot Size (10×12 to 120×150 ft)'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _numField(c, 'Width (ft)', _wCtrl, (v) { b.width = v.clamp(10, 120); widget.onChanged(); })),
                    const SizedBox(width: 10),
                    Expanded(child: _numField(c, 'Length (ft)', _lCtrl, (v) { b.length = v.clamp(12, 150); widget.onChanged(); })),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: b.unit,
                        dropdownColor: c.surface,
                        decoration: InputDecoration(
                          labelText: 'Unit',
                          filled: true,
                          fillColor: c.subtle,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'ft', child: Text('ft')),
                          DropdownMenuItem(value: 'm', child: Text('m')),
                          DropdownMenuItem(value: 'gaj', child: Text('gaj')),
                        ],
                        onChanged: (v) { if (v != null) { b.unit = v; widget.onChanged(); } },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _nameCtrl,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Project Name (optional)',
                          hintText: 'e.g. Sharma Niwas',
                          labelStyle: TextStyle(fontSize: 11, color: c.textMuted),
                          filled: true,
                          fillColor: c.subtle,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
                        ),
                        onChanged: (txt) { b.customName = txt; widget.onChanged(); },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _numField(c, 'Road (ft)', _roadCtrl, (v) { b.roadWidthFt = v.clamp(8, 100); widget.onChanged(); }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: b.city,
                  dropdownColor: c.surface,
                  decoration: InputDecoration(
                    labelText: tr(widget.lang, 'city'),
                    filled: true,
                    fillColor: c.subtle,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
                  ),
                  items: kCityRates2026.values
                      .map((ct) => DropdownMenuItem(value: ct.id, child: Text('${ct.name} · ₹${ct.standard}/sf', style: TextStyle(fontSize: 13, color: c.textPrimary))))
                      .toList(),
                  onChanged: (v) { if (v != null) { b.city = v; widget.onChanged(); } },
                ),
                const SizedBox(height: 12),
                _sec(c, 'Main Road Facing'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'].map((d) {
                    final active = b.facing == d;
                    return ChoiceChip(
                      label: Text(d, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? c.accentInk : c.textSecondary)),
                      selected: active,
                      selectedColor: c.accent,
                      backgroundColor: c.subtle,
                      showCheckmark: false,
                      side: BorderSide(color: active ? c.accent : c.border),
                      onSelected: (_) { b.facing = d; widget.onChanged(); },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2. Room Layout & Floor Controls
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sec(c, 'Rooms, Washroom, Shop & Floors'),
                const SizedBox(height: 8),
                Text('Floors (Add 1st / 2nd / 3rd Floor)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('1', 'G Only'), ('2', 'G + 1st'), ('3', 'G + 2'), ('4', 'G + 3')], b.floors.toString(), (v) { b.floors = int.parse(v); widget.onChanged(); }),
                const SizedBox(height: 10),
                Text('Washroom / Toilet Type', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('separate', 'Separate WC+Bath'), ('combined', 'Combined'), ('both', 'Att. + Common')], b.washroomMode, (v) { b.washroomMode = v; widget.onChanged(); }),
                const SizedBox(height: 10),
                Text('Kitchen Layout', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('lshape', 'L-Shape'), ('open', 'Open'), ('standard', 'Std'), ('parallel', 'Parallel')], b.kitchenStyle, (v) { b.kitchenStyle = v; widget.onChanged(); }),
                const SizedBox(height: 10),
                Text('Drawing Room & Staircase', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(child: _segRow(c, const [('combined', 'Hall'), ('separate', 'Draw+Hall')], b.drawingHallMode, (v) { b.drawingHallMode = v; b.extras['drawing'] = v == 'separate'; widget.onChanged(); })),
                    const SizedBox(width: 8),
                    Expanded(child: _segRow(c, const [('left', 'Stair L'), ('right', 'Stair R')], b.stairSide, (v) { b.stairSide = v; widget.onChanged(); })),
                  ],
                ),
                const SizedBox(height: 10),
                _sec(c, 'Spaces & Amenities'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [
                    ('shop', 'Shop Shutter'), ('ots', 'OTS Shaft'), ('parking', 'Car Park'),
                    ('bikeParking', 'Bike Porch'), ('pooja', 'Pooja'), ('drawing', 'Drawing Room'),
                    ('courtyard', 'Courtyard'), ('balcony', 'Balcony'), ('garden', 'Garden'),
                    ('study', 'Study'), ('store', 'Store'), ('utility', 'Wash Area'),
                    ('lift', 'Lift'), ('solar', 'Solar'), ('rainwater', 'Rainwater'), ('terraceGarden', 'Terrace'),
                    ('wardrobe', 'Wardrobes'), ('tvUnit', 'TV Unit'), ('falseCeiling', 'False Ceiling'),
                    ('evCharger', 'EV Charger'), ('cctv', 'CCTV'), ('overheadTank', 'OH Tank'),
                  ].map((e) {
                    final on = b.extras[e.$1] == true;
                    return FilterChip(
                      label: Text(e.$2, style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w600, color: on ? c.accent : c.textSecondary)),
                      selected: on,
                      selectedColor: c.accentSoft,
                      backgroundColor: c.subtle,
                      checkmarkColor: c.accent,
                      side: BorderSide(color: on ? c.accent : c.border),
                      onSelected: (val) { b.extras[e.$1] = val; widget.onChanged(); },
                    );
                  }).toList(),
                ),
                if (b.extras['shop'] == true) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _miniSlider(c, 'Shop W: ${b.shopWidthFt.toInt()} ft', b.shopWidthFt, 6, 14, (v) { b.shopWidthFt = v.roundToDouble(); widget.onChanged(); })),
                      const SizedBox(width: 8),
                      Expanded(child: _miniSlider(c, 'Shop D: ${b.shopDepthFt.toInt()} ft', b.shopDepthFt, 7, 15, (v) { b.shopDepthFt = v.roundToDouble(); widget.onChanged(); })),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Wall Thickness, Plaster Deduction, Brick Size & Foundation Soil Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sec(c, 'Wall Width, Plaster Deduction & Brick Size'),
                const SizedBox(height: 8),
                Text('Outer Brick Wall Thickness', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('4.5', '4.5" Brick'), ('8', '8" Block'), ('9', '9" Brick')], b.outerWallIn == 9 ? '9' : (b.outerWallIn == 8 ? '8' : '4.5'), (v) { b.outerWallIn = double.parse(v); widget.onChanged(); }),
                const SizedBox(height: 8),
                Text('Inner Partition Brick Wall', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('4', '4" (100mm)'), ('4.5', '4.5" (115mm)'), ('6', '6" (150mm)')], b.innerWallIn == 4 ? '4' : (b.innerWallIn == 6 ? '6' : '4.5'), (v) { b.innerWallIn = double.parse(v); widget.onChanged(); }),
                const SizedBox(height: 8),
                Text('Plaster Thickness per Side (Both Sides Counted)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                _segRow(c, const [('0', '0" None'), ('0.5', '0.5" (1" tot)'), ('0.75', '0.75" (1.5")'), ('1', '1" (2" tot)')],
                    b.plasterSideIn == 0 ? '0' : (b.plasterSideIn == 0.5 ? '0.5' : (b.plasterSideIn == 1.0 ? '1' : '0.75')),
                    (v) { b.plasterSideIn = double.parse(v); widget.onChanged(); }),
                const SizedBox(height: 8),
                Builder(builder: (_) {
                  final vParts = (b.width >= 15 || b.extras['shop'] == true) ? 1 : 0;
                  final wd = computeExactWallDeduction(
                    plotWidthFt: b.width,
                    plotLengthFt: b.length,
                    outerWallIn: b.outerWallIn,
                    innerWallIn: b.innerWallIn,
                    plasterPerSideIn: b.plasterSideIn,
                    verticalPartitions: vParts,
                  );
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.accentSoft,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: c.accent.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LIVE WALL + PLASTER DEDUCTION (${wd.wallCountX} walls across width)',
                            style: TextStyle(fontSize: 10.2, fontWeight: FontWeight.w800, color: c.accent, letterSpacing: 0.4)),
                        const SizedBox(height: 3),
                        Text(
                          'Outer ${b.outerWallIn}" + ${(b.plasterSideIn * 2).toStringAsFixed(1)}" pl = ${wd.outerFinishedIn.toStringAsFixed(1)}"  ·  Inner = ${wd.innerFinishedIn.toStringAsFixed(1)}"',
                          style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w700, color: c.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${wd.totalPlotWidthIn.toInt()}" − ${wd.totalWallWidthIn.toStringAsFixed(1)}" = ${wd.netClearWidthIn.toStringAsFixed(1)}" (${fmtInchesToFtIn(wd.netClearWidthIn)} clear) · ${wd.efficiencyPct}% carpet',
                          style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600, color: c.textSecondary),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                Text('Brick / Block Preset', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [
                    ('red_std', 'Red 230×115×75'), ('red_mod', 'Modular 190×90×90'),
                    ('fly_ash', 'Fly Ash 230×110×70'), ('aac_150', 'AAC 600×150×200'), ('aac_100', 'AAC 600×100×200'),
                  ].map((p) {
                    final on = b.brickPreset == p.$1;
                    return ChoiceChip(
                      label: Text(p.$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: on ? c.accentInk : c.textSecondary)),
                      selected: on,
                      selectedColor: c.accent,
                      backgroundColor: c.subtle,
                      showCheckmark: false,
                      side: BorderSide(color: on ? c.accent : c.border),
                      onSelected: (_) => _applyBrickPreset(p.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _numField(c, 'Brick L(mm)', _blCtrl, (v) { b.brickLenMm = v.clamp(100, 700); widget.onChanged(); })),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(c, 'W(mm)', _bwCtrl, (v) { b.brickWidMm = v.clamp(60, 300); widget.onChanged(); })),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(c, 'H(mm)', _bhCtrl, (v) { b.brickHgtMm = v.clamp(50, 300); widget.onChanged(); })),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _segRow(c, const [('1:4', '1:4'), ('1:5', '1:5'), ('1:6', '1:6')], b.mortarRatio, (v) { b.mortarRatio = v; widget.onChanged(); })),
                    const SizedBox(width: 8),
                    Expanded(child: _segRow(c, const [('II', 'Z-II'), ('III', 'Z-III'), ('IV', 'Z-IV')], b.seismicZone, (v) { b.seismicZone = v; widget.onChanged(); })),
                  ],
                ),
                const SizedBox(height: 10),
                _segRow(c, const [('hard', 'Hard Soil'), ('medium', 'Medium'), ('soft', 'Soft'), ('black_cotton', 'Black')], b.soilType, (v) { b.soilType = v; widget.onChanged(); }),
                const SizedBox(height: 10),
                _segRow(c, const [('basic', 'Basic'), ('standard', 'Standard'), ('premium', 'Premium'), ('luxury', 'Luxury')], b.quality, (v) { b.quality = v; widget.onChanged(); }),
                const SizedBox(height: 10),
                _segRow(c, const [('modern', 'Modern'), ('contemporary', 'Contemp.'), ('tropical', 'Tropical'), ('neoclassical', 'Classic')], b.style, (v) { b.style = v; widget.onChanged(); }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(child: Text('Aavaas AI v4.0 PRO · Developed by ARD Corp', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textMuted))),
      ],
    );
  }

  Widget _numField(AppColors c, String label, TextEditingController ctrl, ValueChanged<double> onVal) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: c.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 11, color: c.textMuted),
        filled: true,
        fillColor: c.subtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: BorderSide(color: c.border)),
      ),
      onChanged: (txt) {
        final v = double.tryParse(txt);
        if (v != null && v > 0) onVal(v);
      },
    );
  }

  Widget _miniSlider(AppColors c, String lbl, double val, double min, double max, ValueChanged<double> onC) => Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(10), border: BorderSide(color: c.border) == BorderSide.none ? null : Border.all(color: c.border)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lbl, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textPrimary)),
            Slider(value: val.clamp(min, max), min: min, max: max, onChanged: onC),
          ],
        ),
      );

  Widget _sec(AppColors c, String t) => Text(t.toUpperCase(), style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w800, letterSpacing: 0.65, color: c.textMuted));

  Widget _miniStat(AppColors c, String val, String lbl) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(val, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
          Text(lbl, style: TextStyle(fontSize: 10.5, color: c.textMuted)),
        ],
      );

  Widget _segRow(AppColors c, List<(String, String)> items, String active, ValueChanged<String> onPick) => Row(
        children: items.map((it) {
          final on = it.$1 == active;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => onPick(it.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
                  decoration: BoxDecoration(
                    color: on ? c.accent : c.subtle,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: on ? c.accent : c.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(it.$2, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
                ),
              ),
            ),
          );
        }).toList(),
      );
}
