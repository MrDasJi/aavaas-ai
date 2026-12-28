import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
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
    required this.lang,
    required this.isDark,
    required this.onSave,
    required this.onShare,
  });

  final List<HousePlan> variants;
  final int activeVariantIdx;
  final ValueChanged<int> onVariantChanged;
  final String lang;
  final bool isDark;
  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  String _submode = '2d'; // 2d, elev, 3d
  int _floorIdx = 0;
  String? _selectedRoomId;
  bool _dims = true, _furn = true, _vastu = false, _cols = true, _sun = false;

  // 3D state
  double _yaw = -0.62, _pitch = 0.56, _zoom = 1.0, _explode = 0.0, _sunAngle = 0.8;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final plan = widget.variants[widget.activeVariantIdx.clamp(0, widget.variants.length - 1)];
    final safeFloor = _floorIdx.clamp(0, plan.floors.length - 1);
    final fl = plan.floors[safeFloor];
    final est = computeCost(plan.totalBuiltUp, plan.brief);
    final selRoom = fl.rooms.where((r) => r.id == _selectedRoomId).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // Variant tabs + Save/Share
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(widget.variants.length, (i) {
              final v = widget.variants[i];
              final on = i == widget.activeVariantIdx;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('${tr(widget.lang, v.labelKey)} · ${v.vastuScore}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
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
        const SizedBox(height: 10),

        // Canvas Card
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Submode + Floor pills
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(11)),
                        child: Row(
                          children: [
                            _subBtn(c, '2d', tr(widget.lang, 'mode2D')),
                            _subBtn(c, 'elev', tr(widget.lang, 'modeElev')),
                            _subBtn(c, '3d', tr(widget.lang, 'mode3D')),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_submode == '2d' && plan.floors.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: Row(
                    children: List.generate(plan.floors.length, (fi) {
                      final on = fi == safeFloor;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(99),
                          onTap: () => setState(() { _floorIdx = fi; _selectedRoomId = null; }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: on ? c.accentSoft : c.subtle,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: on ? c.accent : Colors.transparent),
                            ),
                            child: Text(fi == 0 ? 'Ground' : 'Floor $fi', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? c.accent : c.textSecondary)),
                          ),
                        ),
                      );
                    }),
                  ),
                ),

              // Main Visual Viewport
              Container(
                height: 360,
                width: double.infinity,
                color: c.blueprintBg,
                padding: const EdgeInsets.all(8),
                child: _submode == '2d'
                    ? LayoutBuilder(
                        builder: (ctx, box) {
                          final sz = Size(box.maxWidth, box.maxHeight);
                          return GestureDetector(
                            onTapUp: (d) {
                              final hit = hitTestRoom(d.localPosition, sz, plan, safeFloor);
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
                                showFurn: _furn,
                                showVastu: _vastu,
                                showColumns: _cols,
                                showSun: _sun,
                              ),
                            ),
                          );
                        },
                      )
                    : _submode == 'elev'
                        ? CustomPaint(
                            size: Size.infinite,
                            painter: ElevationPainter(plan: plan, isDark: widget.isDark),
                          )
                        : GestureDetector(
                            onPanUpdate: (d) => setState(() {
                              _yaw += d.delta.dx * 0.01;
                              _pitch = (_pitch + d.delta.dy * 0.008).clamp(0.24, 1.18);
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
                              ),
                            ),
                          ),
              ),

              // Bottom contextual layer bar / 3D sliders
              if (_submode == '2d')
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    children: [
                      _layerChip(c, 'Dims', _dims, () => setState(() => _dims = !_dims)),
                      _layerChip(c, 'Furniture', _furn, () => setState(() => _furn = !_furn)),
                      _layerChip(c, 'Vastu Grid', _vastu, () => setState(() => _vastu = !_vastu)),
                      _layerChip(c, 'Columns', _cols, () => setState(() => _cols = !_cols)),
                      _layerChip(c, 'Sun Path', _sun, () => setState(() => _sun = !_sun)),
                    ],
                  ),
                ),
              if (_submode == '3d')
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                  child: Row(
                    children: [
                      Text(tr(widget.lang, 'explode'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary)),
                      Expanded(child: Slider(value: _explode, onChanged: (v) => setState(() => _explode = v))),
                      Text(tr(widget.lang, 'sun'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.textSecondary)),
                      Expanded(child: Slider(value: _sunAngle, min: 0, max: 6.28, onChanged: (v) => setState(() => _sunAngle = v))),
                      IconButton(
                        icon: Icon(Icons.refresh_rounded, size: 18, color: c.textSecondary),
                        onPressed: () => setState(() { _yaw = -0.62; _pitch = 0.56; _zoom = 1.0; _explode = 0; }),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Quick Actions Row
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onSave,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                label: Text(tr(widget.lang, 'savePlan'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: widget.onShare,
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.accentInk,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(tr(widget.lang, 'share'), style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Room Inspector Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr(widget.lang, 'inspector'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: c.goodSoft, borderRadius: BorderRadius.circular(99)),
                      child: Text('Vastu ${plan.vastuScore}/100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.good)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (selRoom == null)
                  Text(tr(widget.lang, 'tapRoom'), style: TextStyle(fontSize: 12.5, color: c.textSecondary))
                else ...[
                  Text('${trRoom(widget.lang, selRoom.type)} · ${selRoom.vastu?.zone ?? ""} (${selRoom.vastu?.deity ?? ""})',
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                  const SizedBox(height: 3),
                  Text('${formatDimFt(selRoom.w)} × ${formatDimFt(selRoom.h)} · ${selRoom.area} sq ft',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.accent)),
                  const SizedBox(height: 4),
                  Text(selRoom.vastu?.note ?? '', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                  const SizedBox(height: 4),
                  Text('✓ ${selRoom.nbcLabel}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: selRoom.nbcOk ? c.good : c.warn)),
                ],
                const SizedBox(height: 10),
                Divider(color: c.border),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${fl.builtUpArea} sf (this floor) · ${plan.totalBuiltUp} sf total', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                    Text(formatInr(est.grandTotal), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _subBtn(AppColors c, String id, String label) {
    final on = _submode == id;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _submode = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: on ? c.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? c.textPrimary : c.textSecondary)),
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
