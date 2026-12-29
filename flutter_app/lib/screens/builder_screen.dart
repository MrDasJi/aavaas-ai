import 'dart:math';
import 'package:flutter/material.dart';
import '../engines/naksha_engine.dart';
import '../engines/wall_math.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../painters/naksha_painter.dart';
import '../theme/app_themes.dart';

class _BuilderRoomSpec {
  const _BuilderRoomSpec(this.type, this.label, this.defW, this.defH, this.color, {this.groundOnly = false});
  final String type;
  final String label;
  final double defW;
  final double defH;
  final Color color;
  final bool groundOnly;
}

const List<_BuilderRoomSpec> _kRoomCatalog = [
  _BuilderRoomSpec('master', 'Master Bed', 10.0, 11.0, Color(0xFF93C5FD)),
  _BuilderRoomSpec('bedroom', 'Bedroom', 9.0, 10.0, Color(0xFFA5B4FC)),
  _BuilderRoomSpec('guest', 'Guest Room', 8.5, 9.5, Color(0xFF7DD3FC)),
  _BuilderRoomSpec('living', 'Living / Hall', 10.0, 11.0, Color(0xFF8BD8BF)),
  _BuilderRoomSpec('drawing', 'Drawing Room', 9.5, 10.0, Color(0xFF5EEAD4)),
  _BuilderRoomSpec('dining', 'Dining Area', 8.0, 6.5, Color(0xFFFDBA74)),
  _BuilderRoomSpec('kitchen', 'Open Kitchen', 7.0, 6.5, Color(0xFFFCD34D)),
  _BuilderRoomSpec('bath', 'Bath + WC', 4.5, 6.5, Color(0xFF67E8F9)),
  _BuilderRoomSpec('wc', 'Toilet (Sep)', 4.0, 3.5, Color(0xFF38BDF8)),
  _BuilderRoomSpec('shop', 'Small Shop', 9.0, 9.0, Color(0xFFFB923C), groundOnly: true),
  _BuilderRoomSpec('parking', 'Car Parking', 9.5, 14.0, Color(0xFF94A3B8), groundOnly: true),
  _BuilderRoomSpec('bike', 'Bike Porch', 5.0, 8.0, Color(0xFFCBD5E1), groundOnly: true),
  _BuilderRoomSpec('ots', 'OTS Shaft', 3.0, 4.0, Color(0xFFFEF08A)),
  _BuilderRoomSpec('pooja', 'Pooja Room', 4.0, 4.5, Color(0xFFFDE047)),
  _BuilderRoomSpec('stair', 'Staircase', 3.5, 10.0, Color(0xFFE2E8F0)),
  _BuilderRoomSpec('utility', 'Wash / Utility', 4.0, 4.5, Color(0xFFA5F3FC)),
  _BuilderRoomSpec('store', 'Store Room', 4.0, 5.0, Color(0xFFD6D3D1)),
  _BuilderRoomSpec('study', 'Study / WFH', 7.0, 8.0, Color(0xFFD8B4FE)),
  _BuilderRoomSpec('balcony', 'Front Balcony', 10.0, 4.0, Color(0xFFBAE6FD)),
  _BuilderRoomSpec('garden', 'Garden / Lawn', 6.0, 6.0, Color(0xFF86EFAC)),
  _BuilderRoomSpec('lift', 'Home Lift', 4.5, 4.5, Color(0xFF94A3B8)),
];

class BuilderScreen extends StatefulWidget {
  const BuilderScreen({
    super.key,
    required this.brief,
    required this.initialPlan,
    required this.lang,
    required this.isDark,
    required this.onConvertToStudio,
  });

  final HouseBrief brief;
  final HousePlan initialPlan;
  final String lang;
  final bool isDark;
  final void Function(List<List<RoomRect>> customFloors) onConvertToStudio;

  @override
  State<BuilderScreen> createState() => _BuilderScreenState();
}

class _BuilderScreenState extends State<BuilderScreen> {
  late List<List<RoomRect>> _floors;
  final List<List<List<RoomRect>>> _undoStack = [];
  final List<List<List<RoomRect>>> _redoStack = [];
  final Set<String> _lockedIds = {};
  int _floorIdx = 0;
  String? _selectedId;
  String _dragMode = 'none'; // 'move' | 'tl' | 'tr' | 'bl' | 'br'
  double _snapFt = 0.5;
  bool _showMeasure = true;
  bool _snapEnabled = true;

  void _cycleSnap() {
    setState(() {
      if (_snapFt <= 0.25) {
        _snapFt = 0.5;
      } else if (_snapFt <= 0.5) {
        _snapFt = 1.0;
      } else {
        _snapFt = 0.25;
      }
    });
  }

  void _autoTidyOverlaps() {
    _pushUndo();
    setState(() {
      final rooms = _curRooms;
      final plotW = widget.brief.width;
      final plotL = widget.brief.length;
      for (var pass = 0; pass < 4; pass++) {
        for (var i = 0; i < rooms.length; i++) {
          final a = rooms[i];
          if (_lockedIds.contains(a.id)) continue;
          for (var j = 0; j < rooms.length; j++) {
            if (i == j) continue;
            final b = rooms[j];
            final ra = Rect.fromLTWH(a.x, a.y, a.w, a.h);
            final rb = Rect.fromLTWH(b.x, b.y, b.w, b.h);
            if (ra.overlaps(rb)) {
              final ix = ra.intersect(rb);
              if (ix.width < ix.height) {
                a.x = _snap((a.x >= b.x ? b.x + b.w : b.x - a.w).clamp(0.0, max(0.0, plotW - a.w)));
              } else {
                a.y = _snap((a.y >= b.y ? b.y + b.h : b.y - a.h).clamp(0.0, max(0.0, plotL - a.h)));
              }
            }
          }
        }
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Auto-tidy shifted unlocked overlapping rooms.'), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void initState() {
    super.initState();
    _floors = widget.initialPlan.floors.map((fl) => fl.rooms.map((r) => r.copy()).toList()).toList();
    if (_floors.isEmpty) _floors = [[]];
    _sanitizeUpperFloors();
  }

  void _sanitizeUpperFloors() {
    for (var fi = 1; fi < _floors.length; fi++) {
      for (final r in _floors[fi]) {
        if (r.type == 'parking' || r.type == 'bike') {
          r.type = 'balcony';
          r.labelOverride = 'Front Balcony';
        } else if (r.type == 'shop') {
          r.type = 'bedroom';
          r.labelOverride = 'Front Room';
        }
      }
    }
  }

  List<RoomRect> get _curRooms => _floors[_floorIdx.clamp(0, _floors.length - 1)];
  RoomRect? get _selected => _curRooms.where((r) => r.id == _selectedId).firstOrNull;

  void _pushUndo() {
    _undoStack.add(_floors.map((fl) => fl.map((r) => r.copy()).toList()).toList());
    if (_undoStack.length > 25) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_floors.map((fl) => fl.map((r) => r.copy()).toList()).toList());
    setState(() {
      _floors = _undoStack.removeLast();
      _floorIdx = _floorIdx.clamp(0, _floors.length - 1);
      _selectedId = null;
    });
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_floors.map((fl) => fl.map((r) => r.copy()).toList()).toList());
    setState(() {
      _floors = _redoStack.removeLast();
      _floorIdx = _floorIdx.clamp(0, _floors.length - 1);
      _selectedId = null;
    });
  }

  double _snap(double v) => _snapEnabled ? (v / _snapFt).round() * _snapFt : v;

  bool _hasOverlap(RoomRect target) {
    final a = Rect.fromLTWH(target.x + 0.15, target.y + 0.15, max(0.2, target.w - 0.3), max(0.2, target.h - 0.3));
    for (final other in _curRooms) {
      if (other.id == target.id) continue;
      final b = Rect.fromLTWH(other.x + 0.15, other.y + 0.15, max(0.2, other.w - 0.3), max(0.2, other.h - 0.3));
      if (a.overlaps(b)) return true;
    }
    return false;
  }

  void _addFirstFloorOrCopy() {
    _pushUndo();
    setState(() {
      if (_floors.length >= 4) return;
      final src = _floors.first;
      final fi = _floors.length;
      final copied = src.map((r) {
        final c = r.copy();
        final nr = RoomRect(
          id: 'c_f${fi}_${DateTime.now().microsecondsSinceEpoch}_${c.id}',
          type: (c.type == 'parking' || c.type == 'bike') ? 'balcony' : (c.type == 'shop' ? 'bedroom' : c.type),
          x: c.x,
          y: c.y,
          w: c.w,
          h: c.h,
          floor: fi,
          doorWall: (c.type == 'parking' || c.type == 'bike' || c.type == 'shop') ? 'top' : c.doorWall,
          winWalls: List<String>.from(c.winWalls),
          labelOverride: (c.type == 'parking' || c.type == 'bike') ? 'Front Balcony' : (c.type == 'shop' ? 'Front Room' : c.labelOverride),
        );
        return nr;
      }).toList();
      _floors.add(copied);
      _floorIdx = fi;
      _selectedId = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added floor! Parking/Shop auto-converted to Balcony/Room.'), behavior: SnackBarBehavior.floating),
    );
  }

  void _openAddRoomSheet() {
    final c = AppColors.of(context);
    final allowed = _kRoomCatalog.where((s) => !(_floorIdx > 0 && s.groundOnly)).toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text('Add Room / Space (${_floorIdx == 0 ? "Ground Floor" : "Floor $_floorIdx"})',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.45),
              itemCount: allowed.length,
              itemBuilder: (_, i) {
                final sp = allowed[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    _pushUndo();
                    final tO = widget.brief.finishedOuterWallFt;
                    final nw = min(sp.defW, widget.brief.width - 2 * tO);
                    final nh = min(sp.defH, widget.brief.length - 2 * tO);
                    final room = RoomRect(
                      id: 'u_${DateTime.now().millisecondsSinceEpoch}_$i',
                      type: sp.type,
                      x: tO,
                      y: tO,
                      w: max(2.5, nw),
                      h: max(2.5, nh),
                      floor: _floorIdx,
                      doorWall: 'bottom',
                      winWalls: const ['top'],
                      labelOverride: sp.label,
                    );
                    setState(() {
                      _curRooms.add(room);
                      _selectedId = room.id;
                    });
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: sp.color.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(sp.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        Text('${sp.defW.toStringAsFixed(0)}×${sp.defH.toStringAsFixed(0)} ft', style: TextStyle(fontSize: 9.5, color: c.textSecondary)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openEditRoomDialog(RoomRect r) {
    final c = AppColors.of(context);
    final nameCtrl = TextEditingController(text: r.labelOverride ?? trRoom(widget.lang, r.type));
    final wCtrl = TextEditingController(text: r.w.toStringAsFixed(1));
    final hCtrl = TextEditingController(text: r.h.toStringAsFixed(1));
    var door = r.doorWall;
    var flip = r.doorFlip;
    var mainD = r.isMainEntrance;
    var type = r.type;
    final wins = Set<String>.from(r.winWalls);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setLocal) => Padding(
          padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Edit Room Properties', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: 'Room Name', filled: true, fillColor: c.subtle, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11))),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: wCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Clear Width (ft)', filled: true, fillColor: c.subtle, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: hCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: 'Clear Length (ft)', filled: true, fillColor: c.subtle, border: OutlineInputBorder(borderRadius: BorderRadius.circular(11))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Replace Type', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textSecondary)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _kRoomCatalog.any((s) => s.type == type) ? type : 'bedroom',
                  decoration: InputDecoration(filled: true, fillColor: c.subtle, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(11))),
                  items: _kRoomCatalog
                      .where((s) => !(_floorIdx > 0 && s.groundOnly))
                      .map((s) => DropdownMenuItem(value: s.type, child: Text(s.label)))
                      .toList(),
                  onChanged: (v) { if (v != null) setLocal(() => type = v); },
                ),
                const SizedBox(height: 10),
                Text('Door Wall Edge', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textSecondary)),
                Wrap(
                  spacing: 6,
                  children: ['top', 'bottom', 'left', 'right', 'none'].map((d) => ChoiceChip(
                        label: Text(d.toUpperCase(), style: const TextStyle(fontSize: 10.5)),
                        selected: door == d,
                        onSelected: (_) => setLocal(() => door = d),
                      )).toList(),
                ),
                Row(
                  children: [
                    FilterChip(label: const Text('Main Door', style: TextStyle(fontSize: 11)), selected: mainD, onSelected: (v) => setLocal(() => mainD = v)),
                    const SizedBox(width: 8),
                    FilterChip(label: const Text('Flip Swing', style: TextStyle(fontSize: 11)), selected: flip, onSelected: (v) => setLocal(() => flip = v)),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Windows / Ventilators', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textSecondary)),
                Wrap(
                  spacing: 6,
                  children: ['top', 'bottom', 'left', 'right'].map((d) => FilterChip(
                        label: Text(d.toUpperCase(), style: const TextStyle(fontSize: 10.5)),
                        selected: wins.contains(d),
                        onSelected: (v) => setLocal(() => v ? wins.add(d) : wins.remove(d)),
                      )).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, padding: const EdgeInsets.symmetric(vertical: 12)),
                    onPressed: () {
                      _pushUndo();
                      setState(() {
                        r.labelOverride = nameCtrl.text.trim().isEmpty ? null : nameCtrl.text.trim();
                        r.type = type;
                        r.w = (double.tryParse(wCtrl.text) ?? r.w).clamp(2.0, widget.brief.width);
                        r.h = (double.tryParse(hCtrl.text) ?? r.h).clamp(2.0, widget.brief.length);
                        r.doorWall = door;
                        r.doorFlip = flip;
                        r.isMainEntrance = mainD;
                        r.winWalls = wins.toList();
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text('Apply Changes', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final b = widget.brief;
    final sel = _selected;
    final wallMath = computeExactWallDeduction(
      plotWidthFt: b.width,
      plotLengthFt: b.length,
      outerWallIn: b.outerWallIn,
      innerWallIn: b.innerWallIn,
      plasterPerSideIn: b.plasterSideIn,
      verticalPartitions: _curRooms.length >= 4 ? 2 : 1,
      horizontalPartitions: 2,
    );
    final conflicts = _curRooms.where(_hasOverlap).length;

    return Column(
      children: [
        // Top Editor Bar: Floors + Undo/Redo + Snap + Measure
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          color: c.surface,
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var fi = 0; fi < _floors.length; fi++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(fi == 0 ? 'Ground' : 'Floor $fi', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _floorIdx == fi ? c.accentInk : c.textSecondary)),
                          selected: _floorIdx == fi,
                          selectedColor: c.accent,
                          showCheckmark: false,
                          onSelected: (_) => setState(() { _floorIdx = fi; _selectedId = null; }),
                        ),
                      ),
                    if (_floors.length < 4)
                      ActionChip(
                        avatar: Icon(Icons.add_rounded, size: 15, color: c.accent),
                        label: Text('+ Floor', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.accent)),
                        backgroundColor: c.accentSoft,
                        onPressed: _addFirstFloorOrCopy,
                      ),
                    const SizedBox(width: 6),
                    IconButton(tooltip: 'Undo', icon: Icon(Icons.undo_rounded, size: 19, color: _undoStack.isEmpty ? c.textMuted : c.textPrimary), onPressed: _undo),
                    IconButton(tooltip: 'Redo', icon: Icon(Icons.redo_rounded, size: 19, color: _redoStack.isEmpty ? c.textMuted : c.textPrimary), onPressed: _redo),
                    IconButton(tooltip: 'Measure Lines', icon: Icon(Icons.straighten_rounded, size: 19, color: _showMeasure ? c.accent : c.textMuted), onPressed: () => setState(() => _showMeasure = !_showMeasure)),
                    IconButton(tooltip: 'Snap Grid', icon: Icon(Icons.grid_4x4_rounded, size: 19, color: _snapEnabled ? c.accent : c.textMuted), onPressed: () => setState(() => _snapEnabled = !_snapEnabled)),
                  ],
                ),
              ),
              // Live Wall+Plaster Exact Deduction Banner!
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: conflicts > 0 ? c.riskSoft : c.accentSoft, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  conflicts > 0
                      ? '⚠ $conflicts overlapping room(s) — drag or resize to fix'
                      : '${wallMath.summaryLine}  (${b.outerWallIn.toStringAsFixed(1)}" brick + ${(b.plasterSideIn * 2).toStringAsFixed(1)}" plaster = ${b.finishedOuterWallIn.toStringAsFixed(1)}")',
                  style: TextStyle(fontSize: 10.2, fontWeight: FontWeight.w700, color: conflicts > 0 ? c.risk : c.accent),
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),

        // Interactive Drag & Resize Plot Canvas
        Expanded(
          child: Container(
            width: double.infinity,
            color: c.blueprintBg,
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (ctx, box) {
                final plotW = b.width;
                final plotL = b.length;
                final scale = min((box.maxWidth - 28) / plotW, (box.maxHeight - 28) / plotL);
                final drawW = plotW * scale;
                final drawH = plotL * scale;
                final ox = (box.maxWidth - drawW) / 2;
                final oy = (box.maxHeight - drawH) / 2;

                RoomRect? hitBody(Offset p) {
                  for (final r in _curRooms.reversed) {
                    if (Rect.fromLTWH(ox + r.x * scale, oy + r.y * scale, r.w * scale, r.h * scale).contains(p)) return r;
                  }
                  return null;
                }

                String hitHandle(RoomRect r, Offset p) {
                  final rect = Rect.fromLTWH(ox + r.x * scale, oy + r.y * scale, r.w * scale, r.h * scale);
                  const rad = 18.0;
                  if ((p - rect.bottomRight).distance < rad) return 'br';
                  if ((p - rect.topLeft).distance < rad) return 'tl';
                  if ((p - rect.topRight).distance < rad) return 'tr';
                  if ((p - rect.bottomLeft).distance < rad) return 'bl';
                  return 'move';
                }

                return GestureDetector(
                  onTapUp: (d) {
                    final h = hitBody(d.localPosition);
                    setState(() => _selectedId = h?.id);
                  },
                  onPanStart: (d) {
                    final s = _selected;
                    if (s != null && !_lockedIds.contains(s.id)) {
                      final h = hitHandle(s, d.localPosition);
                      if (h != 'move') {
                        _pushUndo();
                        _dragMode = h;
                        return;
                      }
                    }
                    final bHit = hitBody(d.localPosition);
                    if (bHit != null) {
                      setState(() => _selectedId = bHit.id);
                      if (!_lockedIds.contains(bHit.id)) {
                        _pushUndo();
                        _dragMode = 'move';
                      }
                    }
                  },
                  onPanUpdate: (d) {
                    final s = _selected;
                    if (s == null || _lockedIds.contains(s.id) || _dragMode == 'none') return;
                    final dx = d.delta.dx / scale;
                    final dy = d.delta.dy / scale;
                    setState(() {
                      if (_dragMode == 'move') {
                        s.x = _snap((s.x + dx).clamp(0.0, max(0.0, plotW - s.w)));
                        s.y = _snap((s.y + dy).clamp(0.0, max(0.0, plotL - s.h)));
                      } else if (_dragMode == 'br') {
                        s.w = _snap((s.w + dx).clamp(2.0, plotW - s.x));
                        s.h = _snap((s.h + dy).clamp(2.0, plotL - s.y));
                      } else if (_dragMode == 'tl') {
                        final nx = _snap((s.x + dx).clamp(0.0, s.x + s.w - 2.0));
                        final ny = _snap((s.y + dy).clamp(0.0, s.y + s.h - 2.0));
                        s.w += s.x - nx;
                        s.h += s.y - ny;
                        s.x = nx;
                        s.y = ny;
                      } else if (_dragMode == 'tr') {
                        final ny = _snap((s.y + dy).clamp(0.0, s.y + s.h - 2.0));
                        s.w = _snap((s.w + dx).clamp(2.0, plotW - s.x));
                        s.h += s.y - ny;
                        s.y = ny;
                      } else if (_dragMode == 'bl') {
                        final nx = _snap((s.x + dx).clamp(0.0, s.x + s.w - 2.0));
                        s.w += s.x - nx;
                        s.x = nx;
                        s.h = _snap((s.h + dy).clamp(2.0, plotL - s.y));
                      }
                    });
                  },
                  onPanEnd: (_) => _dragMode = 'none',
                  child: CustomPaint(
                    size: Size(box.maxWidth, box.maxHeight),
                    painter: _CreatorCanvasPainter(
                      brief: b,
                      rooms: _curRooms,
                      ox: ox,
                      oy: oy,
                      scale: scale,
                      drawW: drawW,
                      drawH: drawH,
                      selectedId: _selectedId,
                      lockedIds: _lockedIds,
                      showMeasure: _showMeasure,
                      overlapCheck: _hasOverlap,
                      colors: c,
                      isDark: widget.isDark,
                      floorIdx: _floorIdx,
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Bottom Creator Action Dock
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _dockBtn(c, Icons.add_box_outlined, 'Add Room', _openAddRoomSheet),
                    if (sel != null) ...[
                      _dockBtn(c, Icons.tune_rounded, 'Edit / Door', () => _openEditRoomDialog(sel)),
                      _dockBtn(c, _lockedIds.contains(sel.id) ? Icons.lock_rounded : Icons.lock_open_rounded, _lockedIds.contains(sel.id) ? 'Unlock' : 'Lock', () {
                        setState(() => _lockedIds.contains(sel.id) ? _lockedIds.remove(sel.id) : _lockedIds.add(sel.id));
                      }),
                      _dockBtn(c, Icons.copy_rounded, 'Clone', () {
                        _pushUndo();
                        final copy = RoomRect(
                          id: 'cl_${DateTime.now().millisecondsSinceEpoch}',
                          type: sel.type,
                          x: (sel.x + 1.0).clamp(0, max(0, b.width - sel.w)),
                          y: (sel.y + 1.0).clamp(0, max(0, b.length - sel.h)),
                          w: sel.w,
                          h: sel.h,
                          floor: _floorIdx,
                          doorWall: sel.doorWall,
                          winWalls: List<String>.from(sel.winWalls),
                          labelOverride: sel.labelOverride,
                        );
                        setState(() { _curRooms.add(copy); _selectedId = copy.id; });
                      }),
                      _dockBtn(c, Icons.delete_outline_rounded, 'Delete', () {
                        _pushUndo();
                        setState(() { _curRooms.removeWhere((x) => x.id == sel.id); _selectedId = null; });
                      }, danger: true),
                    ],
                    _dockBtn(c, Icons.grid_4x4_rounded, _snapFt == 0.25 ? 'Snap 3"' : (_snapFt == 0.5 ? 'Snap 6"' : 'Snap 1\''), _cycleSnap),
                    if (conflicts > 0) _dockBtn(c, Icons.cleaning_services_rounded, 'Auto-Tidy', _autoTidyOverlaps),
                    _dockBtn(c, Icons.auto_fix_high_rounded, 'AI Reset', () {
                      _pushUndo();
                      final fresh = generateAllVariants(b).first;
                      setState(() {
                        _floors = fresh.floors.map((fl) => fl.rooms.map((r) => r.copy()).toList()).toList();
                        _floorIdx = 0;
                        _selectedId = null;
                      });
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  onPressed: () => widget.onConvertToStudio(_floors.map((fl) => fl.map((r) => r.copy()).toList()).toList()),
                  icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                  label: const Text('Convert to 2D Material, CAD & 3D + AI Options', style: TextStyle(fontSize: 12.8, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dockBtn(AppColors c, IconData icon, String lbl, VoidCallback tap, {bool danger = false}) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: OutlinedButton.icon(
          onPressed: tap,
          style: OutlinedButton.styleFrom(
            foregroundColor: danger ? c.risk : c.textPrimary,
            side: BorderSide(color: danger ? c.risk.withValues(alpha: 0.4) : c.border),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: Icon(icon, size: 16),
          label: Text(lbl, style: const TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700)),
        ),
      );
}

class _CreatorCanvasPainter extends CustomPainter {
  _CreatorCanvasPainter({
    required this.brief,
    required this.rooms,
    required this.ox,
    required this.oy,
    required this.scale,
    required this.drawW,
    required this.drawH,
    required this.selectedId,
    required this.lockedIds,
    required this.showMeasure,
    required this.overlapCheck,
    required this.colors,
    required this.isDark,
    required this.floorIdx,
  });

  final HouseBrief brief;
  final List<RoomRect> rooms;
  final double ox, oy, scale, drawW, drawH;
  final String? selectedId;
  final Set<String> lockedIds;
  final bool showMeasure, isDark;
  final bool Function(RoomRect) overlapCheck;
  final AppColors colors;
  final int floorIdx;

  void _drawChain(Canvas canvas, Offset a, Offset b, String label, Color col) {
    if ((b - a).distance < 10) return;
    final lp = Paint()..color = col..strokeWidth = 1.2;
    canvas.drawLine(a, b, lp);
    final isHoriz = (b.dy - a.dy).abs() < (b.dx - a.dx).abs();
    if (isHoriz) {
      canvas.drawLine(Offset(a.dx, a.dy - 4), Offset(a.dx, a.dy + 4), lp);
      canvas.drawLine(Offset(b.dx, b.dy - 4), Offset(b.dx, b.dy + 4), lp);
    } else {
      canvas.drawLine(Offset(a.dx - 4, a.dy), Offset(a.dx + 4, a.dy), lp);
      canvas.drawLine(Offset(b.dx - 4, b.dy), Offset(b.dx + 4, b.dy), lp);
    }
    final tp = TextPainter(
      text: TextSpan(text: label, style: TextStyle(fontSize: 7.4, fontWeight: FontWeight.w900, color: col)),
      textDirection: TextDirection.ltr,
    )..layout();
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final bg = Rect.fromCenter(center: mid, width: tp.width + 6, height: tp.height + 2);
    canvas.drawRRect(RRect.fromRectAndRadius(bg, const Radius.circular(3)), Paint()..color = isDark ? const Color(0xEE101716) : const Color(0xEEFFFFFF));
    tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final plotRect = Rect.fromLTWH(ox, oy, drawW, drawH);
    canvas.drawRect(plotRect, Paint()..color = isDark ? const Color(0xFF141D1B) : Colors.white);

    // 1-ft CAD Snap Grid
    final gp = Paint()..color = colors.accent.withValues(alpha: isDark ? 0.12 : 0.09)..strokeWidth = 0.6;
    for (var x = 0.0; x <= brief.width; x += 1.0) {
      canvas.drawLine(Offset(ox + x * scale, oy), Offset(ox + x * scale, oy + drawH), gp);
    }
    for (var y = 0.0; y <= brief.length; y += 1.0) {
      canvas.drawLine(Offset(ox, oy + y * scale), Offset(ox + drawW, oy + y * scale), gp);
    }

    // Thick outer finished wall preview
    final tO = brief.finishedOuterWallFt * scale;
    canvas.drawRect(plotRect, Paint()..color = isDark ? const Color(0xFF475569) : const Color(0xFF8C8C88)..style = PaintingStyle.stroke..strokeWidth = max(4.0, tO));
    canvas.drawRect(plotRect, Paint()..color = colors.blueprintWall..style = PaintingStyle.stroke..strokeWidth = 1.2);

    RoomRect? selRoom;
    // Rooms
    for (final r in rooms) {
      final sp = _kRoomCatalog.firstWhere((e) => e.type == r.type, orElse: () => _kRoomCatalog.first);
      final rect = Rect.fromLTWH(ox + r.x * scale, oy + r.y * scale, r.w * scale, r.h * scale);
      final sel = r.id == selectedId;
      if (sel) selRoom = r;
      final bad = overlapCheck(r);
      final locked = lockedIds.contains(r.id);

      canvas.drawRect(rect, Paint()..color = sp.color.withValues(alpha: isDark ? 0.34 : 0.42));
      canvas.drawRect(
        rect,
        Paint()
          ..color = bad ? colors.risk : (sel ? colors.accent : colors.blueprintWall)
          ..style = PaintingStyle.stroke
          ..strokeWidth = sel ? 2.6 : 1.4,
      );

      // Live Window blue double-bars on Creator canvas!
      final wp = Paint()..color = const Color(0xFF0284C7)..strokeWidth = 2.6;
      for (final wSide in r.winWalls) {
        if (wSide == 'top' && rect.width > 18) canvas.drawLine(Offset(rect.center.dx - 10, rect.top), Offset(rect.center.dx + 10, rect.top), wp);
        if (wSide == 'bottom' && rect.width > 18) canvas.drawLine(Offset(rect.center.dx - 10, rect.bottom), Offset(rect.center.dx + 10, rect.bottom), wp);
        if (wSide == 'left' && rect.height > 18) canvas.drawLine(Offset(rect.left, rect.center.dy - 10), Offset(rect.left, rect.center.dy + 10), wp);
        if (wSide == 'right' && rect.height > 18) canvas.drawLine(Offset(rect.right, rect.center.dy - 10), Offset(rect.right, rect.center.dy + 10), wp);
      }

      // Door indicator bar
      if (r.doorWall != 'none') {
        final dp = Paint()..color = r.isMainEntrance ? const Color(0xFFB45309) : const Color(0xFF0F172A)..strokeWidth = 3.2;
        if (r.doorWall == 'bottom') canvas.drawLine(Offset(rect.left + 6, rect.bottom), Offset(rect.left + min(22, rect.width - 4), rect.bottom), dp);
        if (r.doorWall == 'top') canvas.drawLine(Offset(rect.left + 6, rect.top), Offset(rect.left + min(22, rect.width - 4), rect.top), dp);
        if (r.doorWall == 'left') canvas.drawLine(Offset(rect.left, rect.top + 6), Offset(rect.left, rect.top + min(22, rect.height - 4)), dp);
        if (r.doorWall == 'right') canvas.drawLine(Offset(rect.right, rect.top + 6), Offset(rect.right, rect.top + min(22, rect.height - 4)), dp);
      }

      // Label + clear carpet dimensions
      final txt = '${r.labelOverride ?? sp.label}\n${formatDimFt(r.w)}×${formatDimFt(r.h)}${locked ? " 🔒" : ""}';
      final tp = TextPainter(
        text: TextSpan(text: txt, style: TextStyle(fontSize: min(9.5, max(6.8, min(rect.width, rect.height) * 0.17)), fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF141E22), height: 1.15)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: max(18, rect.width - 4));
      tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2));

      // 4-Corner Resize Handles on Selected Room!
      if (sel && !locked) {
        for (final pt in [rect.topLeft, rect.topRight, rect.bottomLeft, rect.bottomRight]) {
          canvas.drawCircle(pt, 7.5, Paint()..color = colors.accent);
          canvas.drawCircle(pt, 7.5, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.8);
        }
      }
    }

    // Live 4-Way Multi-Room Clearance Dimension Chains for selected room!
    if (showMeasure && selRoom != null) {
      final sr = selRoom;
      var leftEdge = 0.0;
      var rightEdge = brief.width;
      var topEdge = 0.0;
      var botEdge = brief.length;
      for (final o in rooms) {
        if (o.id == sr.id) continue;
        final overlapY = o.y < sr.y + sr.h - 0.1 && o.y + o.h > sr.y + 0.1;
        final overlapX = o.x < sr.x + sr.w - 0.1 && o.x + o.w > sr.x + 0.1;
        if (overlapY) {
          if (o.x + o.w <= sr.x + 0.1 && o.x + o.w > leftEdge) leftEdge = o.x + o.w;
          if (o.x >= sr.x + sr.w - 0.1 && o.x < rightEdge) rightEdge = o.x;
        }
        if (overlapX) {
          if (o.y + o.h <= sr.y + 0.1 && o.y + o.h > topEdge) topEdge = o.y + o.h;
          if (o.y >= sr.y + sr.h - 0.1 && o.y < botEdge) botEdge = o.y;
        }
      }
      final midY = oy + (sr.y + sr.h / 2) * scale;
      final midX = ox + (sr.x + sr.w / 2) * scale;
      final chainCol = const Color(0xFFD97706);
      if (sr.x - leftEdge >= 0.3) _drawChain(canvas, Offset(ox + leftEdge * scale, midY), Offset(ox + sr.x * scale, midY), formatDimFt(sr.x - leftEdge), chainCol);
      if (rightEdge - (sr.x + sr.w) >= 0.3) _drawChain(canvas, Offset(ox + (sr.x + sr.w) * scale, midY), Offset(ox + rightEdge * scale, midY), formatDimFt(rightEdge - (sr.x + sr.w)), chainCol);
      if (sr.y - topEdge >= 0.3) _drawChain(canvas, Offset(midX, oy + topEdge * scale), Offset(midX, oy + sr.y * scale), formatDimFt(sr.y - topEdge), chainCol);
      if (botEdge - (sr.y + sr.h) >= 0.3) _drawChain(canvas, Offset(midX, oy + (sr.y + sr.h) * scale), Offset(midX, oy + botEdge * scale), formatDimFt(botEdge - (sr.y + sr.h)), chainCol);
    }

    // Exterior dimension labels
    if (showMeasure) {
      final dt = TextPainter(
        text: TextSpan(text: 'PLOT ${brief.width.toInt()}\'-0" (${(brief.width * 12).toInt()}") · ${floorIdx == 0 ? "GROUND" : "FLOOR $floorIdx"}', style: TextStyle(fontSize: 9.2, fontWeight: FontWeight.w800, color: colors.accent)),
        textDirection: TextDirection.ltr,
      )..layout();
      dt.paint(canvas, Offset(ox + drawW / 2 - dt.width / 2, oy - 16));
      final lb = TextPainter(
        text: TextSpan(text: floorIdx == 0 ? 'ROAD (${brief.facing}) · ${brief.roadWidthFt.toInt()} FT' : 'UPPER BALCONY OVERHANG (${brief.facing})', style: TextStyle(fontSize: 8.2, fontWeight: FontWeight.w800, color: colors.textSecondary)),
        textDirection: TextDirection.ltr,
      )..layout();
      lb.paint(canvas, Offset(ox + drawW / 2 - lb.width / 2, oy + drawH + 5));
    }
  }

  @override
  bool shouldRepaint(covariant _CreatorCanvasPainter old) => true;
}
