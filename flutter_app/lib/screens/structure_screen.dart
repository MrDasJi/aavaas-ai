import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
import '../engines/engineering_engine.dart';
import '../engines/wall_math.dart';
import '../models/house_models.dart';
import '../painters/house_3d_painter.dart';
import '../theme/app_themes.dart';

class StructureScreen extends StatefulWidget {
  const StructureScreen({
    super.key,
    required this.plan,
    required this.isDark,
  });

  final HousePlan plan;
  final bool isDark;

  @override
  State<StructureScreen> createState() => _StructureScreenState();
}

class _StructureScreenState extends State<StructureScreen> {
  double _yaw = -0.68, _pitch = 0.50;
  final Set<int> _checked = {0, 1};

  static const _checklist = [
    'Soil bearing test & plot boundary marking',
    'Anti-termite soil treatment before PCC',
    'Excavation & PCC 1:4:8 bed leveling',
    'Isolated footing rebar cage & cover blocks',
    'Plinth beam, water sump & septic chambers',
    'Damp-Proof Course (DPC) + waterproofing',
    'Brick/AAC soaking & plumb-line masonry',
    'Staircase shuttering & M20 slab pour + curing (14d)',
    'Concealed electrical conduit & CPVC pressure test',
    'External putty, primer & heat-reflective roof coat',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final wall = computeWallBrickReport(widget.plan);
    final sub = computeSubstructure(widget.plan);
    final doors = buildDoorWindowSchedule(widget.plan);
    final stair = computeStaircase(widget.plan.brief.ceilingHeightFt);
    final power = computePowerPlan(widget.plan);
    final rain = computeRainwater(widget.plan);
    final b = widget.plan.brief;
    final gfRooms = widget.plan.floors.first.rooms;
    final vParts = (b.width >= 15 || gfRooms.any((r) => r.type == 'shop')) ? 1 : 0;
    final wd = computeExactWallDeduction(
      plotWidthFt: b.width,
      plotLengthFt: b.length,
      outerWallIn: b.outerWallIn,
      innerWallIn: b.innerWallIn,
      plasterPerSideIn: b.plasterSideIn,
      verticalPartitions: vParts,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        // 0. Exact Wall + Plaster Deduction Breakdown Card!
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Exact Wall + Plaster Deduction', style: TextStyle(fontSize: 15.2, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                      child: Text('${wd.efficiencyPct}% Carpet', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.accent)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(wd.summaryLine, style: TextStyle(fontSize: 11.4, fontWeight: FontWeight.w600, color: c.accent)),
                const SizedBox(height: 10),
                _kv(c, 'Gross Plot Width × Length', '${b.width.toStringAsFixed(0)} ft (${wd.totalPlotWidthIn.toInt()}") × ${b.length.toStringAsFixed(0)} ft (${wd.totalPlotLengthIn.toInt()}")'),
                _kv(c, 'Outer Wall (Brick + Plaster)', '${b.outerWallIn}" + ${(b.plasterSideIn * 2).toStringAsFixed(1)}" = ${wd.outerFinishedIn.toStringAsFixed(1)}" fin.'),
                _kv(c, 'Inner Wall (Brick + Plaster)', '${b.innerWallIn}" + ${(b.plasterSideIn * 2).toStringAsFixed(1)}" = ${wd.innerFinishedIn.toStringAsFixed(1)}" fin.'),
                _kv(c, 'Walls Across Width / Length', '${wd.wallCountX} walls X · ${wd.wallCountY} walls Y'),
                _kv(c, 'Total Width Wall Deduction', '−${wd.totalWallWidthIn.toStringAsFixed(1)}" (${fmtInchesToFtIn(wd.totalWallWidthIn)})', highlight: true),
                _kv(c, 'Clear Usable Carpet Width', '${wd.netClearWidthIn.toStringAsFixed(1)}" (${fmtInchesToFtIn(wd.netClearWidthIn)})', highlight: true),
                _kv(c, 'Clear Usable Carpet Length', '${wd.netClearLengthIn.toStringAsFixed(1)}" (${fmtInchesToFtIn(wd.netClearLengthIn)})'),
                _kv(c, 'Gross Plot vs Net Carpet Area', '${wd.grossPlotSqFt.round()} sf vs ${wd.netCarpetSqFt.round()} sf'),
                _kv(c, 'Area Occupied by Walls', '${wd.wallFootprintSqFt.round()} sq ft (${100 - wd.efficiencyPct}%)'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 1. Explore Under the House (Interactive 3D Foundation X-Ray!)
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Explore Under the House', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                      child: Text('X-Ray 3D', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.accent)),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 250,
                width: double.infinity,
                child: GestureDetector(
                  onPanUpdate: (d) => setState(() {
                    _yaw += d.delta.dx * 0.01;
                    _pitch = (_pitch + d.delta.dy * 0.008).clamp(0.22, 1.15);
                  }),
                  child: CustomPaint(
                    painter: House3DPainter(
                      plan: widget.plan,
                      yaw: _yaw,
                      pitch: _pitch,
                      zoom: 1.08,
                      explode: 0,
                      sunAngle: 0.9,
                      isDark: widget.isDark,
                      viewMode: 'under',
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _kv(c, 'Isolated RCC Footings', '${sub.footingCount} nos · ${sub.footingSizeFt}'),
                    _kv(c, 'Excavation Depth & Vol', '${sub.footingDepthFt.toStringAsFixed(1)} ft · ${sub.excavationCft} cft'),
                    _kv(c, 'PCC 1:4:8 Bed Volume', '${sub.pccCft} cft'),
                    _kv(c, 'RCC Column Size', '${sub.columnSizeStr} (${sub.columnRebarStr})'),
                    _kv(c, 'Plinth Beam & Height', '${sub.plinthBeamLenFt} rft · ${sub.plinthHeightFt} ft high'),
                    _kv(c, 'Roof Slab Thickness', '${sub.slabThicknessIn}" M20 RCC'),
                    _kv(c, 'Underground Water Sump', '${sub.sumpCapacityL} L (Blue tank in 3D)'),
                    _kv(c, '3-Chamber Septic Tank', '${sub.septicSizeStr} (Amber in 3D)'),
                    _kv(c, 'Anti-Termite & DPC', '${sub.antiTermiteSqFt} sf · DPC ${sub.dpcSqFt} sf'),
                    _kv(c, 'Substructure Steel / Cement', '${sub.steelTotalKg} kg · ${sub.cementTotalBags} bags'),
                    _kv(c, 'Est. Foundation Budget', formatInr(sub.estimatedSubCost), highlight: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Bricks & Wall Width / Length / Volume Calculator
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bricks & Wall Dimension Report', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                const SizedBox(height: 2),
                Text('Unit: ${b.brickLenMm.toInt()}×${b.brickWidMm.toInt()}×${b.brickHgtMm.toInt()} mm · Mortar ${b.mortarRatio} · Wall ${b.outerWallIn}"+${(b.plasterSideIn * 2).toStringAsFixed(1)}" pl.',
                    style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                const SizedBox(height: 10),
                _kv(c, 'Outer Wall Length', '${wall.outerWallLenFt.toStringAsFixed(1)} rft (${wd.outerFinishedIn.toStringAsFixed(1)}" fin.)'),
                _kv(c, 'Inner Partition Length', '${wall.innerWallLenFt.toStringAsFixed(1)} rft (${wd.innerFinishedIn.toStringAsFixed(1)}" fin.)'),
                _kv(c, 'Gross / Net Wall Area', '${wall.grossWallAreaSqFt.round()} / ${wall.netWallAreaSqFt.round()} sq ft'),
                _kv(c, 'Total Masonry Volume', '${wall.masonryVolCft.toStringAsFixed(0)} cft'),
                _kv(c, 'Bricks / Blocks (incl. 6%)', '${wall.totalBricks} nos (+${wall.wastageCount} wastage)', highlight: true),
                _kv(c, 'Brick Courses per Floor', '${wall.coursesCount} courses (${b.ceilingHeightFt.toInt()} ft)'),
                _kv(c, 'Mortar + Plaster Cement/Sand', '${wall.cementBagsMortar} bags · ${wall.sandCftMortar} cft'),
                _kv(c, 'Plaster Area (${b.plasterSideIn}"/side)', '${wall.plasterAreaSqFt} sq ft'),
                _kv(c, 'Wall Putty & Paint', '${wall.puttyKg} kg · ${wall.paintLitres} L'),
                _kv(c, 'Est. Wall + Plaster Cost', formatInr(wall.estimatedWallCost), highlight: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Door, Window & Shop Shutter Schedule
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Door, Window & Shutter Schedule', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.textPrimary)),
                const SizedBox(height: 8),
                ...doors.map((d) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(6)),
                            child: Text(d.code, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: c.accent)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${d.label} (${d.sizeFt})', style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700, color: c.textPrimary)),
                                Text('${d.material} · Sill ${d.sillFt}', style: TextStyle(fontSize: 10.8, color: c.textMuted)),
                              ],
                            ),
                          ),
                          Text('×${d.qty}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.accent)),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. Staircase, Solar & Rainwater Smart Calculators
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Staircase Check', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      const SizedBox(height: 6),
                      Text('${stair.risers} Risers × ${stair.riserIn.toStringAsFixed(1)}"', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                      Text('Tread: ${stair.treadIn.toInt()}" · Run: ${stair.runFt.toStringAsFixed(1)} ft', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rainwater Pit', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      const SizedBox(height: 6),
                      Text('${rain.pitLitres} L capacity', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                      Text('Size: ${rain.pitSizeFt}', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Solar & Electrical Load', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Text('Meter: ${power.connLoadKw.toStringAsFixed(1)} kW · Rec. Solar: ${power.solarKw} kW (${power.dailyUnits} units/day)', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                  ],
                ),
                Text('Save\n${formatInr(power.annualSavingInr.toDouble())}/yr', textAlign: TextAlign.right, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c.good)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 5. Interactive Site Construction Checklist
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Site Quality Checklist', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Text('${_checked.length}/${_checklist.length}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.accent)),
                  ],
                ),
                const SizedBox(height: 4),
                ...List.generate(_checklist.length, (i) {
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: c.accent,
                    value: _checked.contains(i),
                    title: Text(_checklist[i], style: TextStyle(fontSize: 12, color: c.textPrimary)),
                    onChanged: (v) => setState(() => v == true ? _checked.add(i) : _checked.remove(i)),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kv(AppColors c, String k, String v, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(k, style: TextStyle(fontSize: 12, color: c.textSecondary))),
            const SizedBox(width: 8),
            Text(v, style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: highlight ? c.accent : c.textPrimary)),
          ],
        ),
      );
}
