import 'dart:math';
import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../models/house_models.dart';

class ElevationPainter extends CustomPainter {
  ElevationPainter({required this.plan, required this.isDark});
  final HousePlan plan;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final st = kArchStyles[plan.brief.style] ?? kArchStyles['modern']!;
    final floors = plan.brief.floors.clamp(1, 4);
    final groundY = size.height * 0.84;
    final houseW = min(size.width * 0.68, max(160.0, plan.brief.width * 7.2));
    final houseX = (size.width - houseW) / 2;
    final floorH = min((groundY - 72) / floors, floors >= 4 ? 54.0 : 72.0);
    final totalH = floors * floorH;
    final roofY = groundY - totalH;

    // Sky gradient
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [const Color(0xFF0E1622), const Color(0xFF1D293A)]
            : [const Color(0xFFDBEAFE), const Color(0xFFF6FAFC)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)), sky);

    // Sun / moon glow
    canvas.drawCircle(
      Offset(size.width - 54, 48),
      20,
      Paint()..color = isDark ? const Color(0x44E2E8F0) : const Color(0xCCFDE68A),
    );

    // Ground & street
    canvas.drawRect(Rect.fromLTWH(0, groundY, size.width, size.height - groundY), Paint()..color = isDark ? const Color(0xFF1E2827) : const Color(0xFFD5DED9));
    canvas.drawRect(Rect.fromLTWH(0, groundY, size.width, 6), Paint()..color = isDark ? const Color(0xFF2D3C39) : const Color(0xFFB3C0BA));

    // Drop shadow
    canvas.drawRect(Rect.fromLTWH(houseX + 8, roofY + 6, houseW, totalH), Paint()..color = Colors.black.withValues(alpha: 0.14));

    final glassPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          (isDark ? const Color(0xFF38BDF8) : const Color(0xFF7DD3FC)).withValues(alpha: 0.72),
          (isDark ? const Color(0xFF0C2A44) : const Color(0xFF0284C7)).withValues(alpha: 0.48),
        ],
      ).createShader(Rect.fromLTWH(houseX, roofY, houseW, totalH));

    for (var f = 0; f < floors; f++) {
      final fy = groundY - (f + 1) * floorH;
      final inset = f > 0 && st.id == 'contemporary' && f % 2 == 1 ? -9.0 : 0.0;
      final fx = houseX + inset;
      final fw = houseW - inset * 2;
      final wallCol = isDark ? (f % 2 == 0 ? const Color(0xFF283238) : const Color(0xFF323E46)) : (f % 2 == 0 ? st.wall : Colors.white);
      canvas.drawRect(Rect.fromLTWH(fx, fy, fw, floorH), Paint()..color = wallCol);
      canvas.drawRect(Rect.fromLTWH(fx, fy, fw, floorH), Paint()..color = const Color(0x3364748B)..style = PaintingStyle.stroke..strokeWidth = 1);
      // Slab band
      canvas.drawRect(Rect.fromLTWH(fx - 4, fy, fw + 8, 6.5), Paint()..color = st.parapet);

      if (st.id == 'modern' || st.id == 'contemporary') {
        canvas.drawRect(Rect.fromLTWH(fx + 10, fy + 6.5, 8, floorH - 6.5), Paint()..color = st.accent);
      }
      if (f == 0) {
        if (plan.brief.extras['parking'] == true) {
          final pw = fw * 0.34;
          canvas.drawRect(Rect.fromLTWH(fx + 18, fy + 16, pw, floorH - 16), Paint()..color = const Color(0xFF2B3642));
          for (var s = 1; s < 5; s++) {
            final sy = fy + 16 + (floorH - 16) * s / 5;
            canvas.drawLine(Offset(fx + 18, sy), Offset(fx + 18 + pw, sy), Paint()..color = const Color(0xFF64748B)..strokeWidth = 0.8);
          }
        }
        final dx = fx + fw * 0.56;
        canvas.drawRect(Rect.fromLTWH(dx, fy + 16, 26, floorH - 16), Paint()..color = const Color(0xFF7C4A21));
        canvas.drawRect(Rect.fromLTWH(dx + 36, fy + 18, max(20, fx + fw - dx - 50), floorH * 0.45), glassPaint);
      } else {
        final cnt = fw > 220 ? 3 : 2;
        for (var i = 0; i < cnt; i++) {
          final ww = min(46.0, (fw - 54) / cnt - 10);
          final wx = fx + 28 + i * ((fw - 48) / cnt);
          final wr = Rect.fromLTWH(wx, fy + 14, ww, floorH - 26);
          canvas.drawRect(wr, glassPaint);
          canvas.drawRect(wr, Paint()..color = st.windowFrame..style = PaintingStyle.stroke..strokeWidth = 1.6);
        }
        if (plan.brief.extras['balcony'] == true || f == 1) {
          canvas.drawRect(
            Rect.fromLTWH(fx + 12, fy + floorH - 18, fw - 24, 16),
            Paint()..color = st.rail == 'glass' ? const Color(0x407DD3FC) : Colors.transparent,
          );
          canvas.drawRect(
            Rect.fromLTWH(fx + 12, fy + floorH - 18, fw - 24, 16),
            Paint()..color = st.trim..style = PaintingStyle.stroke..strokeWidth = 1.5,
          );
        }
      }
    }

    // Roof profile
    if (st.roof == 'sloped') {
      final path = Path()
        ..moveTo(houseX - 16, roofY + 2)
        ..lineTo(houseX + houseW / 2, roofY - 38)
        ..lineTo(houseX + houseW + 16, roofY + 2)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF7C3E26));
    } else if (st.roof == 'cornice') {
      canvas.drawRect(Rect.fromLTWH(houseX - 12, roofY - 9, houseW + 24, 10), Paint()..color = st.trim);
      canvas.drawRect(Rect.fromLTWH(houseX + 12, roofY - 19, houseW - 24, 10), Paint()..color = st.parapet);
    } else {
      canvas.drawRect(Rect.fromLTWH(houseX - 7, roofY - 13, houseW + 14, 13), Paint()..color = st.parapet);
      canvas.drawRect(Rect.fromLTWH(houseX + houseW * 0.14, roofY - 28, houseW * 0.24, 15), Paint()..color = isDark ? const Color(0xFF334155) : st.wall);
    }

    // Solar panels
    if (plan.brief.extras['solar'] == true) {
      for (var i = 0; i < 3; i++) {
        final px = houseX + houseW * 0.48 + i * 20;
        final path = Path()
          ..moveTo(px, roofY - 13)
          ..lineTo(px + 16, roofY - 13)
          ..lineTo(px + 20, roofY - 24)
          ..lineTo(px + 4, roofY - 24)
          ..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFF0F3460));
        canvas.drawPath(path, Paint()..color = const Color(0xFF93C5FD)..style = PaintingStyle.stroke..strokeWidth = 0.8);
      }
    }

    // Flanking trees
    void drawTree(double tx, double s) {
      canvas.drawRect(Rect.fromLTWH(tx - 2.5 * s, groundY - 20 * s, 5 * s, 20 * s), Paint()..color = const Color(0xFF5C4033));
      canvas.drawCircle(Offset(tx, groundY - 30 * s), 16 * s, Paint()..color = const Color(0xFF15803D));
      canvas.drawCircle(Offset(tx + 9 * s, groundY - 23 * s), 11 * s, Paint()..color = const Color(0xFF22C55E));
    }
    drawTree(houseX - 30, 0.92);
    drawTree(houseX + houseW + 30, 0.85);

    // Caption
    final tp = TextPainter(
      text: TextSpan(
        text: 'FRONT ELEVATION · ${st.id.toUpperCase()} · ${floors == 1 ? "G" : "G+${floors - 1}"}',
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E293B)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(16, 16));
    final tp2 = TextPainter(
      text: TextSpan(
        text: 'Aavaas AI · ARD Corp',
        style: TextStyle(fontSize: 9, color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp2.paint(canvas, const Offset(16, 31));
  }

  @override
  bool shouldRepaint(covariant ElevationPainter old) => true;
}
