import 'dart:math';
import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../engines/naksha_engine.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

class _RingPainter extends CustomPainter {
  _RingPainter(this.score, this.color, this.bg);
  final int score;
  final Color color;
  final Color bg;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(8);
    final pBg = Paint()..color = bg..style = PaintingStyle.stroke..strokeWidth = 11;
    final pFg = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 11..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * pi, false, pBg);
    canvas.drawArc(r, -pi / 2, (score / 100.0) * 2 * pi, false, pFg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.score != score;
}

class VastuScreen extends StatelessWidget {
  const VastuScreen({
    super.key,
    required this.plan,
    required this.brief,
    required this.lang,
    required this.onApplyTip,
  });

  final HousePlan plan;
  final HouseBrief brief;
  final String lang;
  final void Function(String actionType, String actionValue) onApplyTip;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final ringColor = plan.vastuScore >= 82 ? c.good : (plan.vastuScore >= 70 ? c.warn : c.risk);
    final allRooms = plan.floors.expand((f) => f.rooms).toList();
    final tips = buildAiTips(plan, brief);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        // Score ring card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(size: const Size(96, 96), painter: _RingPainter(plan.vastuScore, ringColor, c.subtle)),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${plan.vastuScore}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: c.textPrimary)),
                          Text('/100', style: TextStyle(fontSize: 10, color: c.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(lang, 'vastuTitle'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      const SizedBox(height: 4),
                      Text('${brief.facing} Facing · ${brief.width.toInt()}×${brief.length.toInt()} ft', style: TextStyle(fontSize: 12.5, color: c.textSecondary)),
                      const SizedBox(height: 6),
                      Text('NBC 2026: ${plan.nbcPass}/${plan.nbcTotal} compliant (${plan.nbcScore}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.accent)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 3x3 Vastu Grid
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.15,
          children: kVastuZones.map((z) {
            final names = allRooms
                .where((r) => r.vastu?.zone == z.key)
                .map((r) => trRoom(lang, r.type))
                .toSet()
                .take(2)
                .join(', ');
            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${z.key} · ${z.deity}', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: c.accent)),
                  const SizedBox(height: 3),
                  Text(names.isEmpty ? 'Open / Light' : names, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.textPrimary)),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // AI Architect Advisor
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(lang, 'aiAdvisor'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                const SizedBox(height: 10),
                if (tips.isEmpty)
                  Text('Well optimized across Vastu, NBC 2026 & materials.', style: TextStyle(fontSize: 12.5, color: c.textSecondary))
                else
                  ...tips.map((tip) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(14)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(tip.title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                                  const SizedBox(height: 2),
                                  Text(tip.desc, style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () => onApplyTip(tip.actionType, tip.actionValue),
                              style: FilledButton.styleFrom(
                                backgroundColor: c.accent,
                                foregroundColor: c.accentInk,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              child: Text(tr(lang, 'applyFix'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Room remedies
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(lang, 'remedies'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.textPrimary)),
                const SizedBox(height: 8),
                ...plan.floors.first.rooms.map((r) {
                  final st = r.vastu?.status ?? 'warn';
                  final bg = st == 'good' ? c.goodSoft : (st == 'risk' ? c.riskSoft : c.warnSoft);
                  final fg = st == 'good' ? c.good : (st == 'risk' ? c.risk : c.warn);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${trRoom(lang, r.type)} · ${r.vastu?.zone ?? ""}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
                              Text(r.vastu?.note ?? '', style: TextStyle(fontSize: 11.5, color: c.textSecondary)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
                          child: Text(
                            tr(lang, st == 'good' ? 'statusGood' : (st == 'risk' ? 'statusRisk' : 'statusWarn')),
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
                          ),
                        ),
                      ],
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
}
