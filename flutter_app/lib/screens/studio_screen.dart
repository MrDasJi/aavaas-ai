import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
import '../engines/export_engine.dart';
import '../engines/native_bridge.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../painters/elevation_painter.dart';
import '../painters/house_3d_painter.dart';
import '../painters/naksha_painter.dart';
import '../theme/app_themes.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({
    super.key,
    required this.variants,
    required this.activeVariantIdx,
    required this.onVariantChanged,
    required this.onQuickTweak,
    required this.lang,
    required this.isDark,
    required this.onSave,
    required this.onShare,
    this.onEditInCreator,
  });

  final List<HousePlan> variants;
  final int activeVariantIdx;
  final ValueChanged<int> onVariantChanged;
  final void Function(String action, String value) onQuickTweak;
  final String lang;
  final bool isDark;
  final VoidCallback onSave;
  final VoidCallback onShare;
  final VoidCallback? onEditInCreator;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  String _submode = '2d'; // 2d, elev, 3d
  String _mode3d = 'exterior'; // exterior, dollhouse, frame, under
  String _renderStyle = 'material'; // 'material' | 'technical'
  bool _nightElev = false;
  int _floorIdx = 0;
  String? _selectedRoomId;
  bool _dims = true, _area = true, _furn = true, _vastu = false, _cols = true, _sun = false, _mep = false;
  double _yaw = -0.62, _pitch = 0.54, _zoom = 1.0, _explode = 0.0, _sunAngle = 0.85;

  @override
  void didUpdateWidget(covariant StudioScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final plan = widget.variants[widget.activeVariantIdx.clamp(0, widget.variants.length - 1)];
    if (_floorIdx >= plan.floors.length) {
      _floorIdx = 0;
      _selectedRoomId = null;
    }
  }

  void _openFullscreen(HousePlan plan, int safeFloor, AppColors c) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: widget.isDark ? const Color(0xFF0E1413) : const Color(0xFFF3F6F5),
          appBar: AppBar(
            title: Text('${plan.brief.width.toInt()}×${plan.brief.length.toInt()} ft · ${safeFloor == 0 ? "Ground" : "Floor $safeFloor"}'),
          ),
          body: InteractiveViewer(
            minScale: 1.0,
            maxScale: 5.0,
            child: Center(
              child: AspectRatio(
                aspectRatio: 0.78,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: CustomPaint(
                    painter: NakshaPainter(
                      plan: plan,
                      floorIdx: safeFloor,
                      colors: c,
                      lang: widget.lang,
                      isDark: widget.isDark,
                      showDims: true,
                      showAreaSqFt: true,
                      showFurn: _furn,
                      showVastu: _vastu,
                      showColumns: _cols,
                      showSun: _sun,
                      showMep: _mep,
                      renderStyle: _renderStyle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final plan = widget.variants[widget.activeVariantIdx.clamp(0, widget.variants.length - 1)];
    final safeFloor = _floorIdx.clamp(0, plan.floors.length - 1);
    final fl = plan.floors[safeFloor];
    final est = computeCost(plan.totalBuiltUp, plan.brief);
    final selRoom = fl.rooms.where((r) => r.id == _selectedRoomId).firstOrNull;
    final b = plan.brief;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Variant tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(widget.variants.length, (i) {
              final v = widget.variants[i];
              final on = i == widget.activeVariantIdx;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${tr(widget.lang, v.labelKey)} · ${v.vastuScore}', style: TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
                  selected: on,
                  selectedColor: c.accent,
                  backgroundColor: c.surface,
                  showCheckmark: false,
                  side: BorderSide(color: on ? c.accent : c.border),
                  onSelected: (_) => setState(() { widget.onVariantChanged(i); _selectedRoomId = null; }),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),

        // Live AI Copilot Quick-Tweak Bar
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _tweakChip(c, b.extras['shop'] == true ? '✓ Shop' : '+ Shop', b.extras['shop'] == true, () => widget.onQuickTweak('shop', '')),
              _tweakChip(c, b.washroomMode == 'separate' ? '✓ Sep WC' : 'Sep WC', b.washroomMode == 'separate', () => widget.onQuickTweak('wc', 'separate')),
              _tweakChip(c, b.extras['ots'] == true ? '✓ OTS' : '+ OTS', b.extras['ots'] == true, () => widget.onQuickTweak('ots', '')),
              _tweakChip(c, b.floors >= 2 ? '✓ 1st Flr' : '+ 1st Flr', b.floors >= 2, () => widget.onQuickTweak('floor1', '')),
              _tweakChip(c, '${b.outerWallIn}"+${(b.plasterSideIn * 2).toStringAsFixed(1)}"W', b.outerWallIn >= 9, () => widget.onQuickTweak('wall', '')),
              _tweakChip(c, '⇄ Stair', false, () => widget.onQuickTweak('stair', '')),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Main Canvas Card
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(11)),
                        child: Row(
                          children: [
                            _subBtn(c, '2d', '2D Naksha'),
                            _subBtn(c, 'elev', 'Elevation'),
                            _subBtn(c, '3d', '3D & X-Ray'),
                          ],
                        ),
                      ),
                    ),
                    if (_submode == '2d')
                      IconButton(
                        tooltip: 'Fullscreen Zoom',
                        icon: Icon(Icons.fullscreen_rounded, color: c.textSecondary, size: 22),
                        onPressed: () => _openFullscreen(plan, safeFloor, c),
                      ),
                    if (_submode == 'elev')
                      IconButton(
                        tooltip: 'Day/Night',
                        icon: Icon(_nightElev ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: c.textSecondary, size: 20),
                        onPressed: () => setState(() => _nightElev = !_nightElev),
                      ),
                  ],
                ),
              ),

              if (_submode == '2d')
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final rs in const [('material', 'Material'), ('technical', 'Tech CAD')])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: () => setState(() => _renderStyle = rs.$1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: _renderStyle == rs.$1 ? c.accent : c.subtle,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(rs.$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _renderStyle == rs.$1 ? c.accentInk : c.textSecondary)),
                              ),
                            ),
                          ),
                        if (plan.floors.length > 1)
                          for (var fi = 0; fi < plan.floors.length; fi++)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(99),
                                onTap: () => setState(() { _floorIdx = fi; _selectedRoomId = null; }),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                  decoration: BoxDecoration(color: fi == safeFloor ? c.accentSoft : c.subtle, borderRadius: BorderRadius.circular(99), border: Border.all(color: fi == safeFloor ? c.accent : Colors.transparent)),
                                  child: Text(fi == 0 ? 'Ground' : 'Floor $fi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fi == safeFloor ? c.accent : c.textSecondary)),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),

              if (_submode == '3d')
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: const [
                        ('exterior', 'Exterior'), ('dollhouse', 'Dollhouse'), ('frame', 'RCC Frame'), ('under', 'Under House'),
                      ].map((m) {
                        final on = _mode3d == m.$1;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(m.$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
                            selected: on,
                            selectedColor: c.accent,
                            backgroundColor: c.subtle,
                            showCheckmark: false,
                            side: BorderSide(color: on ? c.accent : Colors.transparent),
                            onSelected: (_) => setState(() => _mode3d = m.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

              // Viewport (Pinch-to-zoom enabled for 2D!)
              Container(
                height: 430,
                width: double.infinity,
                color: c.blueprintBg,
                padding: const EdgeInsets.all(6),
                child: _submode == '2d'
                    ? InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.5,
                        child: LayoutBuilder(
                          builder: (ctx, box) {
                            final sz = Size(box.maxWidth, box.maxHeight);
                            return GestureDetector(
                              onTapUp: (d) {
                                final hit = hitTestRoom(d.localPosition, sz, plan, safeFloor, techMode: _renderStyle == 'technical');
                                if (hit != null) setState(() => _selectedRoomId = hit.id);
                              },
                              child: CustomPaint(
                                size: sz,
                                painter: NakshaPainter(
                                  plan: plan,
                                  floorIdx: safeFloor,
                                  colors: c,
                                  lang: widget.lang,
                                  isDark: widget.isDark,
                                  selectedRoomId: _selectedRoomId,
                                  showDims: _dims,
                                  showAreaSqFt: _area,
                                  showFurn: _furn,
                                  showVastu: _vastu,
                                  showColumns: _cols,
                                  showSun: _sun,
                                  showMep: _mep,
                                  renderStyle: _renderStyle,
                                ),
                              ),
                            );
                          },
                        ),
                      )
                    : _submode == 'elev'
                        ? CustomPaint(size: Size.infinite, painter: ElevationPainter(plan: plan, isDark: widget.isDark, nightMode: _nightElev))
                        : GestureDetector(
                            onPanUpdate: (d) => setState(() {
                              _yaw += d.delta.dx * 0.01;
                              _pitch = (_pitch + d.delta.dy * 0.008).clamp(0.22, 1.18);
                            }),
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: House3DPainter(
                                plan: plan,
                                yaw: _yaw,
                                pitch: _pitch,
                                zoom: _zoom,
                                explode: _explode,
                                sunAngle: _sunAngle,
                                isDark: widget.isDark,
                                viewMode: _mode3d,
                              ),
                            ),
                          ),
              ),

              if (_submode == '2d')
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      _layerChip(c, 'Dims', _dims, () => setState(() => _dims = !_dims)),
                      _layerChip(c, 'sq ft', _area, () => setState(() => _area = !_area)),
                      _layerChip(c, 'Furniture', _furn, () => setState(() => _furn = !_furn)),
                      _layerChip(c, 'Vastu', _vastu, () => setState(() => _vastu = !_vastu)),
                      _layerChip(c, 'Columns', _cols, () => setState(() => _cols = !_cols)),
                      _layerChip(c, 'MEP', _mep, () => setState(() => _mep = !_mep)),
                      _layerChip(c, 'Sun', _sun, () => setState(() => _sun = !_sun)),
                    ],
                  ),
                ),
              if (_submode == '3d')
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 10, 8),
                  child: Row(
                    children: [
                      Text('Explode', style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w600, color: c.textSecondary)),
                      Expanded(child: Slider(value: _explode, onChanged: (v) => setState(() => _explode = v))),
                      Text('Sun', style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w600, color: c.textSecondary)),
                      Expanded(child: Slider(value: _sunAngle, min: 0, max: 6.28, onChanged: (v) => setState(() => _sunAngle = v))),
                      IconButton(icon: Icon(Icons.refresh_rounded, size: 18, color: c.textSecondary), onPressed: () => setState(() { _yaw = -0.62; _pitch = 0.54; _zoom = 1.0; _explode = 0; })),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        Row(
          children: [
            if (widget.onEditInCreator != null) ...[
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: widget.onEditInCreator,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accentSoft,
                    foregroundColor: c.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.design_services_rounded, size: 17),
                  label: const Text('Edit', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onSave,
                style: OutlinedButton.styleFrom(foregroundColor: c.textPrimary, side: BorderSide(color: c.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 11)),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(tr(widget.lang, 'savePlan'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.onShare,
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 11)),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(tr(widget.lang, 'share'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final payload = buildPdfPayloadJson(plan, widget.lang);
                  final ok = await NativeBridge.printBlueprintPdf(payload);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok ? 'Opening A4 Blueprint PDF / Print dialog…' : 'PDF print is available on Android device.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.accent,
                  side: BorderSide(color: c.accent.withValues(alpha: 0.45)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Print / Save PDF', style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final svg = generateBlueprintSvg(plan, safeFloor, widget.lang);
                  final fname = 'AavaasAI_${plan.brief.width.toInt()}x${plan.brief.length.toInt()}_F$safeFloor.svg';
                  final saved = await NativeBridge.saveLocalFile(fname, svg);
                  await NativeBridge.shareText(svg, title: 'Export SVG Blueprint');
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(saved != null ? 'Saved $fname & opened share sheet' : 'Shared SVG blueprint vector'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                icon: const Icon(Icons.polyline_rounded, size: 18),
                label: const Text('Export SVG', style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Room Inspector + Full Room List
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Room Inspector · ${fl.rooms.length} spaces', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Text(formatInr(est.grandTotal), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.accent)),
                  ],
                ),
                const SizedBox(height: 8),
                if (selRoom != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${selRoom.labelOverride ?? trRoom(widget.lang, selRoom.type)} · ${formatDimFt(selRoom.w)} × ${formatDimFt(selRoom.h)} (${selRoom.area} sf)',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        Text('${selRoom.vastu?.zone ?? ""} (${selRoom.vastu?.deity ?? ""}) · ${selRoom.vastu?.note ?? ""}',
                            style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                        Text('✓ ${selRoom.nbcLabel}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: selRoom.nbcOk ? c.good : c.warn)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                ...fl.rooms.map((r) {
                  final sel = r.id == _selectedRoomId;
                  return InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => setState(() => _selectedRoomId = r.id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(color: sel ? c.accentSoft : c.subtle, borderRadius: BorderRadius.circular(9)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(r.labelOverride ?? trRoom(widget.lang, r.type), style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: c.textPrimary)),
                          Text('${formatDimFt(r.w)} × ${formatDimFt(r.h)} · ${r.area} sf', style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w600, color: c.textSecondary)),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tweakChip(AppColors c, String lbl, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ActionChip(
          label: Text(lbl, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? c.accent : c.textSecondary)),
          backgroundColor: on ? c.accentSoft : c.surface,
          side: BorderSide(color: on ? c.accent : c.border),
          onPressed: tap,
        ),
      );

  Widget _subBtn(AppColors c, String id, String label) {
    final on = _submode == id;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _submode = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: on ? c.surface : Colors.transparent, borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w700, color: on ? c.textPrimary : c.textSecondary)),
        ),
      ),
    );
  }

  Widget _layerChip(AppColors c, String label, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: FilterChip(
          label: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: on ? c.accent : c.textSecondary)),
          selected: on,
          selectedColor: c.accentSoft,
          backgroundColor: c.subtle,
          showCheckmark: false,
          side: BorderSide(color: on ? c.accent : Colors.transparent),
          onSelected: (_) => onTap(),
        ),
      );
}
