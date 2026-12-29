import 'dart:math';
import 'package:flutter/material.dart';
import '../engines/cost_engine.dart';
import '../engines/export_engine.dart';
import '../engines/native_bridge.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.total);
  final List<(Color, double)> parts;
  final double total;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.butt;
    var start = -pi / 2;
    for (final p in parts) {
      final sweep = (p.$2 / max(1, total)) * 2 * pi;
      stroke.color = p.$1;
      canvas.drawArc(rect.deflate(8), start, sweep, false, stroke);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}

class CostScreen extends StatefulWidget {
  const CostScreen({
    super.key,
    required this.plan,
    required this.brief,
    required this.lang,
    required this.onToggleExtras,
  });

  final HousePlan plan;
  final HouseBrief brief;
  final String lang;
  final ValueChanged<bool> onToggleExtras;

  @override
  State<CostScreen> createState() => _CostScreenState();
}

class _CostScreenState extends State<CostScreen> {
  double _dpPct = 20;
  double _rate = 8.5;
  double _tenure = 15;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final est = computeCost(widget.plan.totalBuiltUp, widget.brief);
    final loanAmt = est.grandTotal * (1 - _dpPct / 100);
    final emi = computeEmi(loanAmt, _rate, _tenure.round());

    final parts = <(String, Color, double)>[
      (tr(widget.lang, 'materials'), c.accent, est.materialsAmt),
      (tr(widget.lang, 'labour'), c.accent2, est.labourAmt),
      if (est.extrasBuffer + est.addOnsCost > 0) ('Extras', const Color(0xFFD98B2B), est.extrasBuffer + est.addOnsCost),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Hero Budget Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(widget.lang, 'costTitle'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.textMuted)),
                const SizedBox(height: 4),
                Text('${formatInr(est.bandLow)} – ${formatInr(est.bandHigh)}',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.textPrimary, letterSpacing: -0.6)),
                const SizedBox(height: 4),
                Text('${est.cityName} · ${widget.brief.quality.toUpperCase()} · ${est.area} sq ft', style: TextStyle(fontSize: 12, color: c.textSecondary)),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr(widget.lang, 'extrasBuffer'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textPrimary)),
                  value: widget.brief.includeExtras,
                  activeThumbColor: c.accent,
                  onChanged: widget.onToggleExtras,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 108,
                      height: 108,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(size: const Size(108, 108), painter: _DonutPainter(parts.map((e) => (e.$2, e.$3)).toList(), est.grandTotal)),
                          Text(formatInr(est.grandTotal), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c.textPrimary)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: parts.map((p) {
                          final pct = (p.$3 / est.grandTotal * 100).round();
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Container(width: 10, height: 10, decoration: BoxDecoration(color: p.$2, borderRadius: BorderRadius.circular(3))),
                                const SizedBox(width: 8),
                                Expanded(child: Text(p.$1, style: TextStyle(fontSize: 12, color: c.textSecondary))),
                                Text('${formatInr(p.$3)} ($pct%)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Contract Mode Comparison Card (Turnkey vs Labour-Only vs Self-Managed)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Contract Mode Comparison', style: TextStyle(fontSize: 14.8, fontWeight: FontWeight.w800, color: c.textPrimary)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _contractTile(c, 'Turnkey', est.turnkey, 'All-in', true),
                    const SizedBox(width: 8),
                    _contractTile(c, 'Labour-Only', est.labourOnly, '−11%', false),
                    const SizedBox(width: 8),
                    _contractTile(c, 'Self-Managed', est.selfManaged, '−17%', false),
                  ],
                ),
                if (est.masonryType == 'brick') ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(color: c.goodSoft, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      'Tip: Switching red bricks to AAC blocks saves ~${formatInr(est.aacSavings)} on steel & mortar.',
                      style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: c.good),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // BOQ Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr(widget.lang, 'boqTitle'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: c.goodSoft, borderRadius: BorderRadius.circular(99)),
                          child: Text(est.masonryType == 'aac' ? 'AAC' : 'Bricks', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.good)),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(99),
                          onTap: () async {
                            final csv = generateBoqCsv(widget.plan);
                            final name = 'AavaasAI_BOQ_${widget.brief.width.toInt()}x${widget.brief.length.toInt()}.csv';
                            await NativeBridge.saveLocalFile(name, csv);
                            await NativeBridge.shareText(csv, title: 'Export BOQ CSV');
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Exported $name to share sheet'), behavior: SnackBarBehavior.floating),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                            child: Row(
                              children: [
                                Icon(Icons.download_rounded, size: 13, color: c.accent),
                                const SizedBox(width: 3),
                                Text('CSV', style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w800, color: c.accent)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...est.boq.map((r) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(trMat(r.key), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textPrimary)),
                                Text(r.rate, style: TextStyle(fontSize: 11, color: c.textMuted)),
                              ],
                            ),
                          ),
                          Expanded(flex: 3, child: Text(r.qty, style: TextStyle(fontSize: 11.5, color: c.textSecondary))),
                          Text(formatInr(r.amount), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Phase Schedule
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tr(widget.lang, 'phasesTitle'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                    Text('${est.totalMonths} ${tr(widget.lang, 'months')}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.accent)),
                  ],
                ),
                const SizedBox(height: 10),
                ...est.phases.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text('${trPhase(p.id)} · ${p.weeks}w', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textPrimary))),
                              Text('${formatInr(p.amount)} (${(p.pct * 100).round()}%)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: (p.pct * 4.5).clamp(0.08, 1.0),
                              minHeight: 6,
                              backgroundColor: c.subtle,
                              color: c.accent,
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Home Loan EMI Planner
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(widget.lang, 'emiTitle'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                const SizedBox(height: 10),
                _emiSlider(c, tr(widget.lang, 'downPayment'), '${_dpPct.round()}%', _dpPct, 10, 60, (v) => setState(() => _dpPct = v)),
                _emiSlider(c, tr(widget.lang, 'interestRate'), '${_rate.toStringAsFixed(1)}%', _rate, 7, 12.5, (v) => setState(() => _rate = v)),
                _emiSlider(c, tr(widget.lang, 'tenure'), '${_tenure.round()} yrs', _tenure, 5, 30, (v) => setState(() => _tenure = v)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(widget.lang, 'monthlyEmi'), style: TextStyle(fontSize: 11.5, color: c.textMuted)),
                          Text('${formatInrExact(emi.emi)}/mo', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: c.accent)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${tr(widget.lang, 'loanAmount')}: ${formatInr(loanAmt)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textPrimary)),
                          Text('${tr(widget.lang, 'totalInterest')}: ${formatInr(emi.totalInterest)}', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _contractTile(AppColors c, String title, double amount, String badge, bool active) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: active ? c.accentSoft : c.subtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? c.accent.withValues(alpha: 0.45) : c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.6, fontWeight: FontWeight.w700, color: c.textSecondary)),
              const SizedBox(height: 3),
              Text(formatInr(amount), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.6, fontWeight: FontWeight.w800, color: active ? c.accent : c.textPrimary)),
              Text(badge, style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w700, color: active ? c.accent : c.good)),
            ],
          ),
        ),
      );

  Widget _emiSlider(AppColors c, String label, String val, double cur, double min, double max, ValueChanged<double> onChanged) => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: c.textSecondary)),
              Text(val, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
            ],
          ),
          Slider(value: cur, min: min, max: max, onChanged: onChanged),
        ],
      );
}
