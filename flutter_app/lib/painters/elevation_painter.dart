import 'dart:math';
import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../models/house_models.dart';

class ElevationPainter extends CustomPainter {
  ElevationPainter({required this.plan, required this.isDark, this.nightMode = false});
  final HousePlan plan;
  final bool isDark;
  final bool nightMode;

  @override
  void paint(Canvas canvas, Size size) {
    final st = kArchStyles[plan.brief.style] ?? kArchStyles['modern']!;
    final floors = plan.brief.floors.clamp(1, 4);
    final groundY = size.height * 0.84;
    final houseW = min(size.width * 0.62, max(145.0, plan.brief.width * 7.8));
    final houseX = (size.width - houseW) / 2;
    final floorH = min((groundY - 82) / floors, floors >= 4 ? 50.0 : 68.0);
    final plinthPx = 14.0;
    final totalH = floors * floorH + plinthPx;
    final roofY = groundY - totalH;
    final useDark = isDark || nightMode;

    // Sky
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: useDark
              ? [const Color(0xFF0A1220), const Color(0xFF1D2D44)]
              : [const Color(0xFFDBEAFE), const Color(0xFFF6FAFC)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(Offset(size.width - 48, 44), 18, Paint()..color = useDark ? const Color(0x55E2E8F0) : const Color(0xCCFDE68A));

    // Ground & plinth
    canvas.drawRect(Rect.fromLTWH(0, groundY, size.width, size.height - groundY), Paint()..color = useDark ? const Color(0xFF1E2827) : const Color(0xFFD5DED9));
    canvas.drawRect(Rect.fromLTWH(houseX - 6, groundY - plinthPx, houseW + 12, plinthPx), Paint()..color = const Color(0xFF64748B));

    final glassPaint = Paint()
      ..shader = LinearGradient(
        colors: nightMode
            ? [const Color(0xFFFDE68A), const Color(0xFFF59E0B)]
            : [(useDark ? const Color(0xFF38BDF8) : const Color(0xFF7DD3FC)).withValues(alpha: 0.78), const Color(0xFF0284C7).withValues(alpha: 0.55)],
      ).createShader(Rect.fromLTWH(houseX, roofY, houseW, totalH));

    for (var f = 0; f < floors; f++) {
      final fy = groundY - plinthPx - (f + 1) * floorH;
      final wallCol = useDark ? const Color(0xFF283238) : (f % 2 == 0 ? st.wall : Colors.white);
      canvas.drawRect(Rect.fromLTWH(houseX, fy, houseW, floorH), Paint()..color = wallCol);
      canvas.drawRect(Rect.fromLTWH(houseX, fy, houseW, floorH), Paint()..color = const Color(0x4464748B)..style = PaintingStyle.stroke..strokeWidth = 1);
      canvas.drawRect(Rect.fromLTWH(houseX - 4, fy, houseW + 8, 6), Paint()..color = st.parapet);

      if (f == 0) {
        final gfRooms = plan.floors.first.rooms;
        final hasGfShop = gfRooms.any((r) => r.type == 'shop');
        final hasGfCar = gfRooms.any((r) => r.type == 'parking' && r.w >= 7.0 && r.h >= 10.5);
        if (hasGfShop && hasGfCar) {
          final pw = houseW * 0.38;
          canvas.drawRect(Rect.fromLTWH(houseX + 8, fy + 16, pw, floorH - 16), Paint()..color = const Color(0xFF1F2937));
          final sw = houseW * 0.38;
          final sx = houseX + houseW - sw - 8;
          canvas.drawRect(Rect.fromLTWH(sx, fy + 16, sw, floorH - 16), Paint()..color = const Color(0xFF334155));
          for (var s = 1; s < 7; s++) {
            final sy = fy + 16 + (floorH - 16) * s / 7;
            canvas.drawLine(Offset(sx, sy), Offset(sx + sw, sy), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1);
          }
          canvas.drawRect(Rect.fromLTWH(sx - 2, fy + 6, sw + 4, 10), Paint()..color = const Color(0xFFEA580C));
        } else if (hasGfShop) {
          final sw = houseW * 0.52;
          canvas.drawRect(Rect.fromLTWH(houseX + 10, fy + 16, sw, floorH - 16), Paint()..color = const Color(0xFF334155));
          for (var s = 1; s < 7; s++) {
            final sy = fy + 16 + (floorH - 16) * s / 7;
            canvas.drawLine(Offset(houseX + 10, sy), Offset(houseX + 10 + sw, sy), Paint()..color = const Color(0xFF94A3B8)..strokeWidth = 1);
          }
          canvas.drawRect(Rect.fromLTWH(houseX + 8, fy + 6, sw + 4, 10), Paint()..color = const Color(0xFFEA580C));
        } else if (hasGfCar) {
          final pw = houseW * 0.38;
          canvas.drawRect(Rect.fromLTWH(houseX + 14, fy + 16, pw, floorH - 16), Paint()..color = const Color(0xFF1F2937));
        }
        if (!(hasGfShop && hasGfCar)) {
          final dx = houseX + houseW * 0.64;
          canvas.drawRect(Rect.fromLTWH(dx, fy + 15, 24, floorH - 15), Paint()..color = const Color(0xFF7C4A21));
          canvas.drawRect(Rect.fromLTWH(dx + 30, fy + 18, max(16, houseX + houseW - dx - 40), floorH * 0.42), glassPaint);
        }
      } else {
        final cnt = houseW > 200 ? 3 : 2;
        for (var i = 0; i < cnt; i++) {
          final ww = min(42.0, (houseW - 44) / cnt - 10);
          final wx = houseX + 22 + i * ((houseW - 38) / cnt);
          final wr = Rect.fromLTWH(wx, fy + 12, ww, floorH - 24);
          canvas.drawRect(wr, glassPaint);
          canvas.drawRect(wr, Paint()..color = st.windowFrame..style = PaintingStyle.stroke..strokeWidth = 1.6);
        }
        if (plan.brief.extras['balcony'] == true) {
          canvas.drawRect(Rect.fromLTWH(houseX + 10, fy + floorH - 17, houseW - 20, 15), Paint()..color = const Color(0x387DD3FC));
          canvas.drawRect(Rect.fromLTWH(houseX + 10, fy + floorH - 17, houseW - 20, 15), Paint()..color = st.trim..style = PaintingStyle.stroke..strokeWidth = 1.5);
        }
      }

      // Height dimension ticks on right side
      final rx = houseX + houseW + 18;
      canvas.drawLine(Offset(rx, fy), Offset(rx, fy + floorH), Paint()..color = const Color(0xFF64748B)..strokeWidth = 1);
      final ht = TextPainter(
        text: TextSpan(text: "${plan.brief.ceilingHeightFt.toInt()}'", style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: useDark ? Colors.white70 : const Color(0xFF334155))),
        textDirection: TextDirection.ltr,
      )..layout();
      ht.paint(canvas, Offset(rx + 4, fy + floorH / 2 - ht.height / 2));
    }

    // Parapet & roof
    if (st.roof == 'sloped') {
      final path = Path()..moveTo(houseX - 14, roofY + 2)..lineTo(houseX + houseW / 2, roofY - 34)..lineTo(houseX + houseW + 14, roofY + 2)..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFF7C3E26));
    } else {
      canvas.drawRect(Rect.fromLTWH(houseX - 7, roofY - 12, houseW + 14, 12), Paint()..color = st.parapet);
    }

    if (plan.brief.extras['solar'] == true) {
      for (var i = 0; i < 3; i++) {
        final px = houseX + houseW * 0.45 + i * 20;
        final path = Path()..moveTo(px, roofY - 12)..lineTo(px + 16, roofY - 12)..lineTo(px + 20, roofY - 22)..lineTo(px + 4, roofY - 22)..close();
        canvas.drawPath(path, Paint()..color = const Color(0xFF0F3460));
      }
    }

    final tp = TextPainter(
      text: TextSpan(
        text: 'ELEVATION · ${plan.brief.width.toInt()}ft · ${st.id.toUpperCase()} · ${floors == 1 ? "G" : "G+${floors - 1}"}',
        style: TextStyle(fontSize: 10.2, fontWeight: FontWeight.w800, color: useDark ? Colors.white : const Color(0xFF1E293B)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(14, 14));
  }

  @override
  bool shouldRepaint(covariant ElevationPainter old) => true;
}
