import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
import '../engines/naksha_engine.dart';
import '../engines/native_bridge.dart';
import '../models/house_models.dart';
import '../painters/house_3d_painter.dart';
import '../painters/naksha_painter.dart';
import '../theme/app_themes.dart';

class SketchAnalysis {
  const SketchAnalysis({
    required this.imgW,
    required this.imgH,
    required this.detectedRatio,
    required this.wallDensityPct,
    required this.openZoneHint,
    required this.suggestedSize,
    required this.brightZones,
  });

  final int imgW;
  final int imgH;
  final double detectedRatio;
  final int wallDensityPct;
  final String openZoneHint;
  final String suggestedSize;
  final List<bool> brightZones; // 9 cells (3x3)
}

class SketchScreen extends StatefulWidget {
  const SketchScreen({
    super.key,
    required this.lang,
    required this.isDark,
    required this.onLoadIntoStudio,
  });

  final String lang;
  final bool isDark;
  final void Function(HouseBrief brief) onLoadIntoStudio;

  @override
  State<SketchScreen> createState() => _SketchScreenState();
}

class _SketchScreenState extends State<SketchScreen> {
  Uint8List? _imageBytes;
  String? _fileName;
  bool _analyzing = false;
  SketchAnalysis? _analysis;
  HouseBrief _brief = HouseBrief(width: 21, length: 30, facing: 'W', bhk: 2, floors: 2, washroomMode: 'separate')
    ..extras['shop'] = true
    ..extras['ots'] = true
    ..extras['parking'] = true
    ..extras['pooja'] = true;
  String _previewTab = 'material'; // 'material' | 'technical' | '3d'
  double _yaw = -0.62, _pitch = 0.54;

  Future<void> _pickAndAnalyze() async {
    final res = await NativeBridge.pickImage();
    if (res == null) return;
    setState(() {
      _imageBytes = res.bytes;
      _fileName = res.name;
      _analyzing = true;
    });
    await _analyzeBytes(res.bytes);
  }

  Future<void> _analyzeBytes(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final w = img.width, h = img.height;
      final ratio = w / (h == 0 ? 1 : h);

      var darkPx = 0, totalPx = 0;
      final cellDark = List<int>.filled(9, 0);
      final cellTot = List<int>.filled(9, 0);
      if (byteData != null) {
        final stepX = (w / 45).ceil().clamp(1, 30);
        final stepY = (h / 45).ceil().clamp(1, 30);
        for (var y = 0; y < h; y += stepY) {
          for (var x = 0; x < w; x += stepX) {
            final idx = (y * w + x) * 4;
            final lum = byteData.getUint8(idx) * 0.3 + byteData.getUint8(idx + 1) * 0.59 + byteData.getUint8(idx + 2) * 0.11;
            final cx = ((x * 3) ~/ w).clamp(0, 2);
            final cy = ((y * 3) ~/ h).clamp(0, 2);
            final cell = cy * 3 + cx;
            cellTot[cell]++;
            totalPx++;
            if (lum < 150) {
              darkPx++;
              cellDark[cell]++;
            }
          }
        }
      }
      final density = totalPx > 0 ? ((darkPx / totalPx) * 100).round().clamp(6, 78) : 22;
      final bright = List.generate(9, (i) => cellTot[i] > 0 && (cellDark[i] / cellTot[i]) < 0.22);
      final openHint = bright[2] || bright[1]
          ? 'Rear/North-East appears open — ideal for OTS & Kitchen vent'
          : (bright[6] || bright[7] ? 'Front zone open — suited for Car/Bike Porch' : 'Compact layout — add OTS shaft for airflow');

      // Map image aspect ratio to closest middle-class plot
      double pw = 21, pl = 30;
      String szLabel = '21×30 ft (630 sf)';
      if (ratio < 0.58) { pw = 15; pl = 30; szLabel = '15×30 ft (450 sf)'; }
      else if (ratio > 0.85) { pw = 30; pl = 30; szLabel = '30×30 ft (900 sf)'; }
      else if (ratio >= 0.72) { pw = 25; pl = 35; szLabel = '25×35 ft (875 sf)'; }

      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() {
        _brief.width = pw;
        _brief.length = pl;
        _brief.extras['ots'] = true;
        _brief.washroomMode = density > 28 ? 'separate' : 'combined';
        _analysis = SketchAnalysis(
          imgW: w,
          imgH: h,
          detectedRatio: ratio,
          wallDensityPct: density,
          openZoneHint: openHint,
          suggestedSize: szLabel,
          brightZones: bright,
        );
        _analyzing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not decode image — try a JPG or PNG photo'), behavior: SnackBarBehavior.floating),
      );
    }
  }

  void _loadDemoSketch() {
    setState(() {
      _fileName = 'sample_21x30_west_shop.jpg';
      _brief = HouseBrief(width: 21, length: 30, facing: 'W', bhk: 2, floors: 2, washroomMode: 'separate')
        ..extras['shop'] = true
        ..extras['ots'] = true
        ..extras['parking'] = true
        ..extras['pooja'] = true;
      _analysis = const SketchAnalysis(
        imgW: 1080,
        imgH: 1440,
        detectedRatio: 0.75,
        wallDensityPct: 31,
        openZoneHint: 'East rear open shaft detected — ideal for OTS + Kitchen ventilation',
        suggestedSize: '21×30 ft (630 sf)',
        brightZones: [false, false, true, false, false, false, true, false, false],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final plan = generateAllVariants(_brief).first;
    final gfEst = computeCost(plan.floors.first.builtUpArea, _brief.copy()..floors = 1);
    final duplexEst = computeCost(plan.totalBuiltUp, _brief.copy()..floors = 2);

    return Scaffold(
      appBar: AppBar(title: const Text('Sketch / JPG → AI 2D & 3D')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Upload Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(13)),
                        child: Icon(Icons.document_scanner_rounded, color: c.accent, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Upload Hand-Drawn Paper Plan', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.textPrimary)),
                            Text('JPG / PNG sketch → AI audits lines, builds 2D Material + CAD + 3D + Future Plans', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_imageBytes != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(_imageBytes!, height: 170, width: double.infinity, fit: BoxFit.contain),
                    ),
                    const SizedBox(height: 6),
                    Text('Loaded: ${_fileName ?? "sketch.jpg"}', style: TextStyle(fontSize: 11, color: c.textMuted)),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _pickAndAnalyze,
                          style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, padding: const EdgeInsets.symmetric(vertical: 11)),
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Pick JPG / Photo', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _loadDemoSketch,
                        style: OutlinedButton.styleFrom(side: BorderSide(color: c.border), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11)),
                        child: const Text('Try Sample', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_analyzing) ...[
            const SizedBox(height: 16),
            Center(child: Column(children: [
              CircularProgressIndicator(color: c.accent),
              const SizedBox(height: 8),
              Text('Scanning walls, openings & proportions…', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
            ])),
          ],

          if (_analysis != null && !_analyzing) ...[
            const SizedBox(height: 14),
            // AI Scan Diagnostics
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('AI Structural Audit', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: c.goodSoft, borderRadius: BorderRadius.circular(99)),
                          child: Text('Vastu ${plan.vastuScore}/100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c.good)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _kv(c, 'Detected Image / Ratio', '${_analysis!.imgW}×${_analysis!.imgH}px (${_analysis!.detectedRatio.toStringAsFixed(2)})'),
                    _kv(c, 'Matched Plot Size', _analysis!.suggestedSize),
                    _kv(c, 'Line / Wall Density', '${_analysis!.wallDensityPct}% (${_analysis!.wallDensityPct > 28 ? "High — Sep WC fit" : "Open"})'),
                    const SizedBox(height: 6),
                    Text('💡 ${_analysis!.openZoneHint}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.accent)),
                    const SizedBox(height: 10),
                    // Quick overrides right here
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _chip(c, 'Shop', _brief.extras['shop'] == true, () => setState(() => _brief.extras['shop'] = !(_brief.extras['shop'] == true))),
                        _chip(c, 'Sep WC', _brief.washroomMode == 'separate', () => setState(() => _brief.washroomMode = _brief.washroomMode == 'separate' ? 'combined' : 'separate')),
                        _chip(c, 'OTS', _brief.extras['ots'] == true, () => setState(() => _brief.extras['ots'] = !(_brief.extras['ots'] == true))),
                        _chip(c, '1st Floor', _brief.floors >= 2, () => setState(() => _brief.floors = _brief.floors >= 2 ? 1 : 2)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Generated 2D Material / Technical CAD / 3D Live Preview!
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        _modeTab(c, 'material', '2D Material'),
                        _modeTab(c, 'technical', 'Tech CAD'),
                        _modeTab(c, '3d', '3D Model'),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 360,
                    width: double.infinity,
                    child: _previewTab == '3d'
                        ? GestureDetector(
                            onPanUpdate: (d) => setState(() {
                              _yaw += d.delta.dx * 0.01;
                              _pitch = (_pitch + d.delta.dy * 0.008).clamp(0.24, 1.15);
                            }),
                            child: CustomPaint(
                              painter: House3DPainter(plan: plan, yaw: _yaw, pitch: _pitch, zoom: 1.0, explode: 0, sunAngle: 0.85, isDark: widget.isDark),
                            ),
                          )
                        : CustomPaint(
                            painter: NakshaPainter(
                              plan: plan,
                              floorIdx: 0,
                              colors: c,
                              lang: widget.lang,
                              isDark: widget.isDark,
                              renderStyle: _previewTab,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Possibilities & Future Expansion Roadmap
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Possibilities & Future Expansion Plans', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    const SizedBox(height: 8),
                    _phaseBox(c, 'Phase 1 · Ground Floor Now', '${formatInr(gfEst.grandTotal)} · ${_brief.extras["shop"] == true ? "Shop earns ~₹8k–15k/mo" : "Comfortable family ground living"}'),
                    _phaseBox(c, 'Phase 2 · Future 1st Floor (Independent Stair)', '${formatInr(duplexEst.grandTotal)} total · Add rental 2BHK earning ~₹12k–20k/mo'),
                    _phaseBox(c, 'Phase 3 · Rooftop Solar + Terrace Lounge', '+₹2.45L solar (3 kW) saves ~₹30k/yr + heat-reflective roof coat'),
                    const SizedBox(height: 8),
                    Text('Best Layout Suggestions:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    const SizedBox(height: 4),
                    Text('• Keep external 3\'0" staircase in front porch for independent tenant access.\n'
                        '• Place OTS (3\'×4\') between Kitchen & Bath/WC to share plumbing shaft & kill dampness.\n'
                        '• Separate Toilet & Bath lets 2 family members get ready simultaneously during mornings.\n'
                        '• Use 9" outer brick walls + 4.5" inner partitions for strength with max carpet area.',
                        style: TextStyle(fontSize: 11.8, color: c.textSecondary, height: 1.45)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          widget.onLoadIntoStudio(_brief.copy());
                          Navigator.pop(context);
                        },
                        style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.accentInk, padding: const EdgeInsets.symmetric(vertical: 12)),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Open Full 2D/3D Plan in Studio', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kv(AppColors c, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: TextStyle(fontSize: 12, color: c.textSecondary)),
            Flexible(child: Text(v, textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.textPrimary))),
          ],
        ),
      );

  Widget _chip(AppColors c, String l, bool on, VoidCallback tap) => FilterChip(
        label: Text(l, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? c.accent : c.textSecondary)),
        selected: on,
        selectedColor: c.accentSoft,
        backgroundColor: c.subtle,
        side: BorderSide(color: on ? c.accent : c.border),
        onSelected: (_) => tap(),
      );

  Widget _modeTab(AppColors c, String id, String lbl) {
    final on = _previewTab == id;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _previewTab = id),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: on ? c.accent : c.subtle, borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.center,
          child: Text(lbl, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
        ),
      ),
    );
  }

  Widget _phaseBox(AppColors c, String title, String sub) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(11)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w800, color: c.accent)),
            Text(sub, style: TextStyle(fontSize: 11.3, color: c.textSecondary)),
          ],
        ),
      );
}
