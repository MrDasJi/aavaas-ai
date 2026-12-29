import 'dart:math';
import 'package:flutter/material.dart';
import '../engines/engineering_engine.dart';
import '../engines/wall_math.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

String formatDimFt(double ft, [String unit = 'ft']) {
  if (unit == 'm') return '${(ft * 0.3048).toStringAsFixed(1)}m';
  final whole = ft.floor();
  final inches = ((ft - whole) * 12).round();
  if (inches == 12) return "${whole + 1}'-0\"";
  return inches > 0 ? "$whole'-$inches\"" : "$whole'-0\"";
}

String _oppDir(String d) {
  const m = {'N': 'SOUTH', 'S': 'NORTH', 'E': 'WEST', 'W': 'EAST', 'NE': 'SW', 'SW': 'NE', 'NW': 'SE', 'SE': 'NW'};
  return m[d] ?? 'EAST';
}

String _leftDir(String d) {
  const m = {'W': 'NORTH', 'E': 'SOUTH', 'N': 'EAST', 'S': 'WEST', 'NE': 'NW', 'NW': 'SW', 'SW': 'SE', 'SE': 'NE'};
  return m[d] ?? 'NORTH';
}

String _rightDir(String d) {
  const m = {'W': 'SOUTH', 'E': 'NORTH', 'N': 'WEST', 'S': 'EAST', 'NE': 'SE', 'SE': 'SW', 'SW': 'NW', 'NW': 'NE'};
  return m[d] ?? 'SOUTH';
}

String _fullDir(String d) {
  const m = {'N': 'NORTH', 'S': 'SOUTH', 'E': 'EAST', 'W': 'WEST', 'NE': 'NORTH-EAST', 'NW': 'NORTH-WEST', 'SE': 'SOUTH-EAST', 'SW': 'SOUTH-WEST'};
  return m[d] ?? d;
}

class NakshaMetrics {
  const NakshaMetrics({required this.ox, required this.oy, required this.scale, required this.drawW, required this.drawH});
  final double ox, oy, scale, drawW, drawH;
}

NakshaMetrics computeNakshaMetrics(Size size, HousePlan plan, {bool compact = false, bool techMode = false}) {
  final padL = compact ? 6.0 : 40.0;
  final padR = compact ? 6.0 : 46.0;
  final padT = compact ? 6.0 : 58.0;
  final padB = compact ? 6.0 : (techMode ? 88.0 : 62.0);
  final availW = max(36.0, size.width - padL - padR);
  final availH = max(36.0, size.height - padT - padB);
  final scale = min(availW / plan.brief.width, availH / plan.brief.length);
  final drawW = plan.brief.width * scale;
  final drawH = plan.brief.length * scale;
  final ox = padL + (availW - drawW) / 2;
  final oy = padT + (availH - drawH) / 2;
  return NakshaMetrics(ox: ox, oy: oy, scale: scale, drawW: drawW, drawH: drawH);
}

RoomRect? hitTestRoom(Offset localPos, Size size, HousePlan plan, int floorIdx, {bool techMode = false}) {
  final m = computeNakshaMetrics(size, plan, techMode: techMode);
  final fl = plan.floors[floorIdx.clamp(0, plan.floors.length - 1)];
  for (final r in fl.rooms) {
    final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
    if (rect.contains(localPos)) return r;
  }
  return null;
}

class NakshaPainter extends CustomPainter {
  NakshaPainter({
    required this.plan,
    required this.floorIdx,
    required this.colors,
    required this.lang,
    required this.isDark,
    this.selectedRoomId,
    this.showDims = true,
    this.showFurn = true,
    this.showVastu = false,
    this.showColumns = true,
    this.showSun = false,
    this.showMep = false,
    this.showAreaSqFt = true,
    this.renderStyle = 'material', // 'material' | 'technical'
    this.compact = false,
  });

  final HousePlan plan;
  final int floorIdx;
  final AppColors colors;
  final String lang;
  final bool isDark;
  final String? selectedRoomId;
  final bool showDims, showFurn, showVastu, showColumns, showSun, showMep, showAreaSqFt, compact;
  final String renderStyle;

  TextPainter _tp(String text, TextStyle style, {double maxW = 240, int maxLines = 2}) {
    return TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: maxLines,
    )..layout(maxWidth: maxW);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final tech = renderStyle == 'technical';
    final fl = plan.floors[floorIdx.clamp(0, plan.floors.length - 1)];
    final m = computeNakshaMetrics(size, plan, compact: compact, techMode: tech);
    // Warm architectural paper for Material Render, crisp technical white/blueprint for CAD
    final paper = tech
        ? (isDark ? const Color(0xFF0F1820) : const Color(0xFFFFFFFF))
        : (isDark ? const Color(0xFF151918) : const Color(0xFFF9F7F2));
    final ink = tech
        ? (isDark ? const Color(0xFFE5EEF5) : const Color(0xFF1A2530))
        : (isDark ? const Color(0xFFEDF2EF) : const Color(0xFF1E1E1E));
    final sub = tech
        ? (isDark ? const Color(0xFF94A8B8) : const Color(0xFF475569))
        : (isDark ? const Color(0xFFB5BEB9) : const Color(0xFF4A4742));
    final unit = plan.brief.unit;

    // Sheet background + crisp border
    final sheetR = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10));
    canvas.drawRRect(sheetR, Paint()..color = paper);
    if (!compact) {
      canvas.drawRRect(
        sheetR.deflate(2.5),
        Paint()
          ..color = tech ? const Color(0xFF3B6691).withValues(alpha: 0.45) : const Color(0xFFD6D0C4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = tech ? 1.3 : 1.0,
      );
    }

    // Technical CAD Graph Grid
    if (tech && !compact) {
      final gp = Paint()
        ..color = (isDark ? const Color(0xFF3B82F6) : const Color(0xFF6088AD)).withValues(alpha: isDark ? 0.14 : 0.11)
        ..strokeWidth = 0.6;
      for (var x = 8.0; x < size.width - 8; x += 12) {
        canvas.drawLine(Offset(x, 42), Offset(x, size.height - 6), gp);
      }
      for (var y = 42.0; y < size.height - 6; y += 12) {
        canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), gp);
      }
    }

    // Title Header Block with exact Wall+Plaster Deduction!
    final vParts = (plan.brief.width >= 15 || fl.rooms.any((r) => r.type == 'shop')) ? 1 : 0;
    final wd = computeExactWallDeduction(
      plotWidthFt: plan.brief.width,
      plotLengthFt: plan.brief.length,
      outerWallIn: plan.brief.outerWallIn,
      innerWallIn: plan.brief.innerWallIn,
      plasterPerSideIn: plan.brief.plasterSideIn,
      verticalPartitions: vParts,
    );
    if (!compact) {
      final floorTitle = floorIdx == 0 ? 'GROUND FLOOR PLAN' : (floorIdx == 1 ? 'FIRST FLOOR PLAN' : 'FLOOR $floorIdx PLAN');
      final title = _tp(
        'AAVAAS AI v4 · $floorTitle',
        TextStyle(fontSize: 10.4, fontWeight: FontWeight.w900, color: ink, letterSpacing: 0.35),
        maxW: size.width - 20,
        maxLines: 1,
      );
      title.paint(canvas, Offset(size.width / 2 - title.width / 2, 8));
      final subLine = _tp(
        'PLOT: ${plan.brief.width.toInt()}\'×${plan.brief.length.toInt()}\' (${plan.plotArea} SF) · WALLS ${wd.outerFinishedIn.toStringAsFixed(1)}" FIN. (−${wd.totalWallWidthIn.toStringAsFixed(0)}" / ${wd.wallCountX}W) · CLEAR ${fmtInchesToFtIn(wd.netClearWidthIn)}',
        TextStyle(fontSize: 6.4, fontWeight: FontWeight.w800, color: sub, letterSpacing: 0.15),
        maxW: size.width - 14,
        maxLines: 1,
      );
      subLine.paint(canvas, Offset(size.width / 2 - subLine.width / 2, 22));
    }

    // Asphalt Road + Sidewalk Curbs (Ground Floor ONLY — upper floors show Balcony / Slab Overhang!)
    if (!compact) {
      final curbY = m.oy + m.drawH + 2;
      if (floorIdx == 0) {
        if (!tech) {
          final swPaint = Paint()..color = const Color(0xFFC9C4BA);
          canvas.drawRect(Rect.fromLTWH(m.ox - 18, curbY, m.drawW + 36, 10), swPaint);
          final lineP = Paint()..color = const Color(0xFF9C968B)..strokeWidth = 0.6;
          for (var x = m.ox - 18; x < m.ox + m.drawW + 18; x += 7) {
            canvas.drawLine(Offset(x, curbY), Offset(x, curbY + 10), lineP);
          }
          canvas.drawRect(Rect.fromLTWH(m.ox - 18, curbY + 10, m.drawW + 36, 22), Paint()..color = const Color(0xFF5A5D60));
          final dash = Paint()..color = Colors.white.withValues(alpha: 0.85)..strokeWidth = 1.6;
          for (var x = m.ox - 10; x < m.ox + m.drawW + 12; x += 16) {
            canvas.drawLine(Offset(x, curbY + 21), Offset(min(x + 8, m.ox + m.drawW + 12), curbY + 21), dash);
          }
          final rd = _tp(
            '${_fullDir(plan.brief.facing)} - ${plan.brief.roadWidthFt.toInt()} FT ROAD (GROUND ACCESS)',
            const TextStyle(fontSize: 6.9, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.6),
            maxW: m.drawW + 36,
            maxLines: 1,
          );
          rd.paint(canvas, Offset(m.ox + m.drawW / 2 - rd.width / 2, curbY + 21 - rd.height / 2));
        } else {
          final rd = _tp(
            '${_fullDir(plan.brief.facing)} - ${plan.brief.roadWidthFt.toInt()} FT ROAD',
            TextStyle(fontSize: 7.4, fontWeight: FontWeight.w800, color: ink, letterSpacing: 0.6),
            maxW: m.drawW + 30,
            maxLines: 1,
          );
          rd.paint(canvas, Offset(m.ox + m.drawW / 2 - rd.width / 2, curbY + 13));
        }
      } else {
        // Upper floor balcony / overhang line (NO road, NO car parking!)
        final ohRect = Rect.fromLTWH(m.ox, curbY + 1, m.drawW, 18);
        canvas.drawRect(ohRect, Paint()..color = tech ? const Color(0x181D4ED8) : const Color(0xFFE0F2FE));
        canvas.drawRect(ohRect, Paint()..color = const Color(0xFF0284C7)..style = PaintingStyle.stroke..strokeWidth = 0.9);
        final oh = _tp(
          'UPPER FLOOR LEVEL · FRONT OVERHANG / BALCONY (NO GROUND PARKING OR SHOP)',
          TextStyle(fontSize: 6.2, fontWeight: FontWeight.w800, color: tech ? ink : const Color(0xFF0369A1), letterSpacing: 0.3),
          maxW: m.drawW + 24,
          maxLines: 1,
        );
        oh.paint(canvas, Offset(m.ox + m.drawW / 2 - oh.width / 2, curbY + 10 - oh.height / 2));
      }
    }

    // 1. Rooms — Textured Material Flooring + Detailed Top-Down Furniture!
    for (final r in fl.rooms) {
      final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
      final isSel = r.id == selectedRoomId;

      if (tech) {
        canvas.drawRect(rect, Paint()..color = isSel ? colors.accentSoft : paper);
      } else {
        _drawMaterialFloor(canvas, r, rect);
        if (isSel) canvas.drawRect(rect, Paint()..color = colors.accent.withValues(alpha: 0.16));
      }

      // OTS diagonal X vent lines
      if (r.type == 'ots') {
        final op = Paint()..color = sub.withValues(alpha: 0.65)..strokeWidth = 1.0;
        canvas.drawLine(rect.topLeft, rect.bottomRight, op);
        canvas.drawLine(rect.topRight, rect.bottomLeft, op);
      }
      // Upper-floor staircase slab cutout void indicator (shows opening above GF stair!)
      if (floorIdx > 0 && r.type == 'stair') {
        final vp = Paint()..color = const Color(0xFFDC2626).withValues(alpha: 0.72)..strokeWidth = 1.1..style = PaintingStyle.stroke;
        final inset = rect.deflate(3.5);
        canvas.drawRect(inset, vp);
        canvas.drawLine(inset.topLeft, inset.bottomRight, Paint()..color = const Color(0x55DC2626)..strokeWidth = 0.8);
        canvas.drawLine(inset.topRight, inset.bottomLeft, Paint()..color = const Color(0x55DC2626)..strokeWidth = 0.8);
      }

      if (showFurn && !compact) {
        _drawDetailedFurniture(canvas, r, rect, tech, ink);
      }

      if (showMep && !compact) {
        if (['master', 'bedroom', 'living', 'drawing', 'dining', 'shop'].contains(r.type)) {
          canvas.drawCircle(Offset(rect.center.dx, rect.top + 9), 2.8, Paint()..color = const Color(0xFFDC2626));
        }
        if (['bath', 'wc', 'kitchen', 'utility'].contains(r.type)) {
          canvas.drawCircle(Offset(rect.left + 7, rect.top + 7), 3.0, Paint()..color = const Color(0xFF0284C7));
        }
      }
    }

    // 2. Real Diagonally-Hatched Masonry Walls (brick + dual-side plaster finished thickness!)
    final outT = compact ? 2.4 : max(4.6, (plan.brief.finishedOuterWallIn / 12.0) * m.scale * 1.05).clamp(4.6, 10.5);
    final inT = compact ? 1.3 : max(2.8, (plan.brief.finishedInnerWallIn / 12.0) * m.scale * 1.05).clamp(2.8, 6.8);
    final wallFill = tech ? const Color(0xFFB8C4D0) : const Color(0xFFA0A09C);
    final wallEdge = tech ? const Color(0xFF283A4A) : const Color(0xFF3E3B37);

    // Draw interior partitions with hatched masonry look
    for (final r in fl.rooms) {
      final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
      if (r.type == 'parking' || r.type == 'bike') continue;
      canvas.drawRect(rect, Paint()..color = wallFill..style = PaintingStyle.stroke..strokeWidth = inT);
      canvas.drawRect(rect, Paint()..color = r.id == selectedRoomId ? colors.accent : wallEdge..style = PaintingStyle.stroke..strokeWidth = r.id == selectedRoomId ? 2.0 : 0.9);
    }

    // Thick outer perimeter wall ring with crisp diagonal hatch lines
    final buildRect = Rect.fromLTWH(m.ox + fl.bx * m.scale, m.oy + fl.by * m.scale, fl.bw * m.scale, fl.bh * m.scale);
    canvas.drawRect(buildRect, Paint()..color = wallFill..style = PaintingStyle.stroke..strokeWidth = outT);
    if (!compact) {
      _drawWallHatch(canvas, buildRect, outT, wallEdge.withValues(alpha: 0.55));
    }
    canvas.drawRect(buildRect.inflate(outT / 2), Paint()..color = wallEdge..style = PaintingStyle.stroke..strokeWidth = 1.0);
    canvas.drawRect(buildRect.deflate(outT / 2), Paint()..color = wallEdge..style = PaintingStyle.stroke..strokeWidth = 0.9);

    // 3. Door Swing Arcs, Double-Line Glazed Windows & Shop Rolling Shutter
    if (!compact) {
      for (final r in fl.rooms) {
        final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
        if (r.type == 'shop' && floorIdx == 0) {
          _drawShopShutter(canvas, rect, tech);
        } else {
          _drawDoorSwing(canvas, r, rect, paper, ink, r.isMainEntrance);
        }
        _drawWindow(canvas, r, rect, paper, tech);
      }
    }

    // 4. RCC Columns at structural grid intersections
    if (showColumns && !compact) {
      for (final col in fl.columns) {
        final cs = max(5.8, outT * 0.95).clamp(5.8, 9.5);
        final cr = Rect.fromCenter(center: Offset(m.ox + col.x * m.scale, m.oy + col.y * m.scale), width: cs, height: cs);
        canvas.drawRect(cr, Paint()..color = tech ? const Color(0xFF475569) : const Color(0xFF2D2A26));
        canvas.drawRect(cr, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 0.8);
      }
    }

    // 5. Vastu 3x3 overlay
    if (showVastu && !compact) {
      final vp = Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.72)..strokeWidth = 1.0;
      for (var i = 1; i <= 2; i++) {
        canvas.drawLine(Offset(m.ox + m.drawW * i / 3, m.oy), Offset(m.ox + m.drawW * i / 3, m.oy + m.drawH), vp);
        canvas.drawLine(Offset(m.ox, m.oy + m.drawH * i / 3), Offset(m.ox + m.drawW, m.oy + m.drawH * i / 3), vp);
      }
    }

    // 6. Crisp Architectural Room Labels (Name + Dimensions + Area — NEVER hidden!)
    if (!compact) {
      for (final r in fl.rooms) {
        final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
        if (rect.width < 18 || rect.height < 16) continue;
        final rawName = (r.labelOverride ?? trRoom(lang, r.type)).toUpperCase();
        final isTallNarrow = rect.height > rect.width * 2.1 && rect.width < 46;
        final avW = isTallNarrow ? rect.height - 8 : rect.width - 8;
        final avH = isTallNarrow ? rect.width - 6 : rect.height - 6;
        final fs = (min(avW, avH) * 0.17).clamp(6.0, 8.8);
        final dimTxt = '(${formatDimFt(r.w, unit)} × ${formatDimFt(r.h, unit)})';
        final areaTxt = showAreaSqFt ? '${r.area} sq ft' : '';

        final t1 = _tp(rawName, TextStyle(fontSize: fs, fontWeight: FontWeight.w900, color: tech ? ink : const Color(0xFF1F1F1D), height: 1.08), maxW: max(18, avW), maxLines: 2);
        final t2 = showDims && avH > fs * 2.3
            ? _tp(dimTxt, TextStyle(fontSize: max(5.4, fs - 1.2), fontWeight: FontWeight.w700, color: tech ? sub : const Color(0xFF3E3B37), height: 1.05), maxW: max(18, avW), maxLines: 1)
            : null;
        final t3 = showAreaSqFt && avH > fs * 3.8 && avW > 32
            ? _tp(areaTxt, TextStyle(fontSize: max(5.2, fs - 1.5), fontWeight: FontWeight.w800, color: colors.accent, height: 1.05), maxW: max(18, avW), maxLines: 1)
            : null;

        final totH = t1.height + (t2 != null ? t2.height + 1 : 0) + (t3 != null ? t3.height + 1 : 0);
        final pillW = min(avW + 2, max(t1.width, max(t2?.width ?? 0, t3?.width ?? 0)) + 6);
        final pillBg = tech ? paper.withValues(alpha: 0.88) : Colors.white.withValues(alpha: 0.72);

        canvas.save();
        canvas.translate(rect.center.dx, rect.center.dy);
        if (isTallNarrow) canvas.rotate(-pi / 2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: pillW, height: totH + 4), const Radius.circular(3)),
          Paint()..color = pillBg,
        );
        var yy = -totH / 2;
        t1.paint(canvas, Offset(-t1.width / 2, yy));
        yy += t1.height + 1;
        if (t2 != null) { t2.paint(canvas, Offset(-t2.width / 2, yy)); yy += t2.height + 1; }
        if (t3 != null) t3.paint(canvas, Offset(-t3.width / 2, yy));
        canvas.restore();
      }
    }

    // 7. All 4 Cardinal Exterior Dimension Labels + Ornate Compass Rose + Scale Bar!
    if (!compact) {
      final arrowP = Paint()..color = ink..strokeWidth = 0.9;
      final ty = m.oy - 13;
      canvas.drawLine(Offset(m.ox, ty), Offset(m.ox + m.drawW, ty), arrowP);
      canvas.drawLine(Offset(m.ox, ty - 4), Offset(m.ox, ty + 4), arrowP);
      canvas.drawLine(Offset(m.ox + m.drawW, ty - 4), Offset(m.ox + m.drawW, ty + 4), arrowP);
      final topLbl = _tp('${_oppDir(plan.brief.facing)} - ${plan.brief.width.toInt()} FT', TextStyle(fontSize: 7.4, fontWeight: FontWeight.w900, color: ink), maxLines: 1);
      topLbl.paint(canvas, Offset(m.ox + m.drawW / 2 - topLbl.width / 2, ty - topLbl.height - 2));

      // Left side label (vertical)
      final lx = m.ox - 13;
      canvas.drawLine(Offset(lx, m.oy), Offset(lx, m.oy + m.drawH), arrowP);
      canvas.save();
      canvas.translate(lx - 8, m.oy + m.drawH / 2);
      canvas.rotate(-pi / 2);
      final lLbl = _tp('${_leftDir(plan.brief.facing)} - ${plan.brief.length.toInt()} FT', TextStyle(fontSize: 7.4, fontWeight: FontWeight.w900, color: ink), maxLines: 1);
      lLbl.paint(canvas, Offset(-lLbl.width / 2, -lLbl.height / 2));
      canvas.restore();

      // Right side label (vertical)
      final rx = m.ox + m.drawW + 13;
      canvas.drawLine(Offset(rx, m.oy), Offset(rx, m.oy + m.drawH), arrowP);
      canvas.save();
      canvas.translate(rx + 8, m.oy + m.drawH / 2);
      canvas.rotate(pi / 2);
      final rLbl = _tp('${_rightDir(plan.brief.facing)} - ${plan.brief.length.toInt()} FT', TextStyle(fontSize: 7.4, fontWeight: FontWeight.w900, color: ink), maxLines: 1);
      rLbl.paint(canvas, Offset(-rLbl.width / 2, -rLbl.height / 2));
      canvas.restore();

      // Ornate 8-Point Compass Rose (top-right corner)
      _drawCompassRose(canvas, Offset(size.width - 24, 62), 16, ink, sub, plan.brief.facing);

      // Graphic Scale Bar under Compass
      final sbX = size.width - 42, sbY = 90.0;
      canvas.drawRect(Rect.fromLTWH(sbX, sbY, 12, 4), Paint()..color = ink);
      canvas.drawRect(Rect.fromLTWH(sbX + 12, sbY, 12, 4), Paint()..color = Colors.white);
      canvas.drawRect(Rect.fromLTWH(sbX + 24, sbY, 12, 4), Paint()..color = ink);
      canvas.drawRect(Rect.fromLTWH(sbX, sbY, 36, 4), Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 0.7);
      final scTxt = _tp('0  2  5 FT', TextStyle(fontSize: 5.5, fontWeight: FontWeight.w800, color: sub), maxLines: 1);
      scTxt.paint(canvas, Offset(sbX + 18 - scTxt.width / 2, sbY - 8));

      // Door & Window Schedule Table in Technical CAD mode (bottom strip like photo 1!)
      if (tech) {
        final dw = buildDoorWindowSchedule(plan).take(4).toList();
        final tblY = size.height - 54.0;
        final tblW = min(size.width - 24, 240.0);
        final tblRect = Rect.fromLTWH(12, tblY, tblW, 44);
        canvas.drawRect(tblRect, Paint()..color = paper);
        canvas.drawRect(tblRect, Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 0.9);
        final hdr = _tp(
          'DOOR/WIN · WALL ${plan.brief.outerWallIn}"+${(plan.brief.plasterSideIn * 2).toStringAsFixed(1)}"PL=${plan.brief.finishedOuterWallIn.toStringAsFixed(1)}"',
          TextStyle(fontSize: 5.8, fontWeight: FontWeight.w900, color: ink),
          maxW: tblW - 4,
          maxLines: 1,
        );
        hdr.paint(canvas, Offset(16, tblY + 2));
        canvas.drawLine(Offset(12, tblY + 12), Offset(12 + tblW, tblY + 12), Paint()..color = ink..strokeWidth = 0.7);
        for (var i = 0; i < dw.length; i++) {
          final rowY = tblY + 14 + i * 7.5;
          final txt = '${dw[i].code}: ${dw[i].sizeFt}  (×${dw[i].qty})  ${dw[i].label}';
          final rt = _tp(txt, TextStyle(fontSize: 5.6, fontWeight: FontWeight.w600, color: sub), maxW: tblW - 8, maxLines: 1);
          rt.paint(canvas, Offset(16, rowY));
        }
      } else {
        final wNote = _tp(
          'Wall: ${plan.brief.outerWallIn}"+${(plan.brief.plasterSideIn * 2).toStringAsFixed(1)}" pl. = ${plan.brief.finishedOuterWallIn.toStringAsFixed(1)}" fin. · Clear ${fmtInchesToFtIn(wd.netClearWidthIn)}',
          TextStyle(fontSize: 6.2, fontWeight: FontWeight.w700, color: sub),
          maxLines: 1,
        );
        wNote.paint(canvas, Offset(12, size.height - 13));
        final bTxt = _tp('AAVAAS AI v4 · ARD CORP', TextStyle(fontSize: 6.5, fontWeight: FontWeight.w900, color: colors.accent, letterSpacing: 0.6), maxLines: 1);
        bTxt.paint(canvas, Offset(size.width - bTxt.width - 12, size.height - 13));
      }
    }
  }

  void _drawMaterialFloor(Canvas canvas, RoomRect r, Rect rect) {
    canvas.save();
    canvas.clipRect(rect);
    if (r.type == 'master' || r.type == 'bedroom' || r.type == 'guest') {
      // Warm honey-oak wooden floor planks!
      canvas.drawRect(rect, Paint()..color = const Color(0xFFD6B083));
      final pDark = Paint()..color = const Color(0xFFB88F61)..strokeWidth = 0.7;
      for (var y = rect.top; y < rect.bottom; y += 6.5) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), pDark);
      }
      final alt = Paint()..color = const Color(0x33A47C4D);
      for (var row = 0; row * 6.5 < rect.height; row++) {
        if (row.isEven) canvas.drawRect(Rect.fromLTWH(rect.left, rect.top + row * 6.5, rect.width, 6.5), alt);
      }
    } else if (r.type == 'bath' || r.type == 'wc') {
      // Sky-blue ceramic bathroom tiles!
      canvas.drawRect(rect, Paint()..color = const Color(0xFFCDE5F0));
      final g = Paint()..color = const Color(0xFF9AC2D4)..strokeWidth = 0.6;
      for (var x = rect.left; x < rect.right; x += 8) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), g);
      }
      for (var y = rect.top; y < rect.bottom; y += 8) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), g);
      }
    } else if (r.type == 'parking' || r.type == 'bike') {
      // Cobblestone paver tiles!
      canvas.drawRect(rect, Paint()..color = r.type == 'bike' ? const Color(0xFFD5D1C8) : const Color(0xFFC7C3BB));
      final g = Paint()..color = const Color(0xFF9E998F)..strokeWidth = 0.6;
      var row = 0;
      for (var y = rect.top; y < rect.bottom; y += 7) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), g);
        final off = row.isEven ? 0.0 : 5.5;
        for (var x = rect.left + off; x < rect.right; x += 11) {
          canvas.drawLine(Offset(x, y), Offset(x, min(y + 7, rect.bottom)), g);
        }
        row++;
      }
    } else if (r.type == 'balcony') {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFDCEBF5));
      final g = Paint()..color = const Color(0xFF94BDD6)..strokeWidth = 0.6;
      for (var x = rect.left; x < rect.right; x += 10) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), g);
      }
      // Subtle glass railing stripe along front edge
      canvas.drawLine(Offset(rect.left + 2, rect.bottom - 2.5), Offset(rect.right - 2, rect.bottom - 2.5), Paint()..color = const Color(0xFF0284C7)..strokeWidth = 2.0);
    } else if (r.type == 'ots' || r.type == 'courtyard') {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFF0F4F5));
    } else if (r.type == 'garden') {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFC6E3BC));
    } else if (r.type == 'stair') {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFE3DFD6));
    } else {
      // Ivory vitrified tile grid (Living, Hall, Drawing, Kitchen, Shop, Pooja!)
      canvas.drawRect(rect, Paint()..color = const Color(0xFFF4EFE4));
      final g = Paint()..color = const Color(0xFFE1D9C8)..strokeWidth = 0.6;
      for (var x = rect.left; x < rect.right; x += 14) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), g);
      }
      for (var y = rect.top; y < rect.bottom; y += 14) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), g);
      }
    }
    canvas.restore();
  }

  void _drawWallHatch(Canvas canvas, Rect rect, double t, Color col) {
    final p = Paint()..color = col..strokeWidth = 0.7;
    // Top & bottom edges
    for (var x = rect.left - t / 2; x < rect.right + t / 2; x += 5) {
      canvas.drawLine(Offset(x, rect.top - t / 2), Offset(x + t, rect.top + t / 2), p);
      canvas.drawLine(Offset(x, rect.bottom - t / 2), Offset(x + t, rect.bottom + t / 2), p);
    }
    // Left & right edges
    for (var y = rect.top; y < rect.bottom; y += 5) {
      canvas.drawLine(Offset(rect.left - t / 2, y), Offset(rect.left + t / 2, y + t), p);
      canvas.drawLine(Offset(rect.right - t / 2, y), Offset(rect.right + t / 2, y + t), p);
    }
  }

  void _drawDetailedFurniture(Canvas canvas, RoomRect r, Rect rect, bool tech, Color ink) {
    final stroke = Paint()..color = tech ? ink.withValues(alpha: 0.75) : const Color(0xFF4B3D30)..style = PaintingStyle.stroke..strokeWidth = 0.9;
    if (r.type == 'master' || r.type == 'bedroom' || r.type == 'guest') {
      final bw = min(rect.width * 0.56, 54.0), bh = min(rect.height * 0.50, 56.0);
      if (bw < 18 || bh < 18) return;
      final rug = Rect.fromCenter(center: Offset(rect.right - bw / 2 - 4, rect.center.dy), width: bw + 8, height: bh + 10);
      if (!tech) canvas.drawRect(rug, Paint()..color = const Color(0x88F5EDE0));
      final bed = Rect.fromLTWH(rect.right - bw - 6, rect.center.dy - bh / 2, bw, bh);
      if (!tech) canvas.drawRRect(RRect.fromRectAndRadius(bed, const Radius.circular(3)), Paint()..color = const Color(0xFFE7D3B5));
      canvas.drawRRect(RRect.fromRectAndRadius(bed, const Radius.circular(3)), stroke);
      // 2 plump pillows on right/headboard side
      final p1 = RRect.fromRectAndRadius(Rect.fromLTWH(bed.right - 12, bed.top + 5, 9, bh * 0.36), const Radius.circular(2));
      final p2 = RRect.fromRectAndRadius(Rect.fromLTWH(bed.right - 12, bed.bottom - 5 - bh * 0.36, 9, bh * 0.36), const Radius.circular(2));
      if (!tech) {
        canvas.drawRRect(p1, Paint()..color = const Color(0xFFFCF9F2));
        canvas.drawRRect(p2, Paint()..color = const Color(0xFFFCF9F2));
      }
      canvas.drawRRect(p1, stroke);
      canvas.drawRRect(p2, stroke);
      // Wardrobe strip on top edge
      if (rect.height > 44) {
        final wr = Rect.fromLTWH(rect.left + 8, rect.top + 4, rect.width * 0.55, 8);
        if (!tech) canvas.drawRect(wr, Paint()..color = const Color(0xFF9C7853));
        canvas.drawRect(wr, stroke);
      }
    } else if (r.type == 'kitchen' && rect.width > 24 && rect.height > 24) {
      final cntCol = Paint()..color = tech ? const Color(0xFFE2E8F0) : const Color(0xFF6B655D);
      final topC = Rect.fromLTWH(rect.left + 3, rect.top + 3, rect.width - 6, 11);
      final sideC = Rect.fromLTWH(rect.right - 12, rect.top + 14, 9, max(8, rect.height - 20));
      canvas.drawRect(topC, cntCol);
      canvas.drawRect(sideC, cntCol);
      canvas.drawRect(topC, stroke);
      canvas.drawRect(sideC, stroke);
      // 4-burner stove
      for (final dx in [-3.0, 3.0]) {
        for (final dy in [-2.5, 2.5]) {
          canvas.drawCircle(Offset(topC.left + topC.width * 0.32 + dx, topC.center.dy + dy), 1.8, Paint()..color = Colors.black87);
        }
      }
      // Sink
      canvas.drawRect(Rect.fromLTWH(topC.right - 18, topC.top + 2, 12, 7), Paint()..color = const Color(0xFFD5DCE0));
    } else if (r.type == 'living' || r.type == 'drawing') {
      if (rect.width < 32 || rect.height < 28) return;
      final sofa = Rect.fromLTWH(rect.left + 5, rect.center.dy - 18, 12, min(36, rect.height * 0.56));
      final tbl = Rect.fromCenter(center: Offset(rect.left + 26, rect.center.dy), width: 14, height: 22);
      if (!tech) {
        canvas.drawRRect(RRect.fromRectAndRadius(sofa, const Radius.circular(3)), Paint()..color = const Color(0xFFD3C1A5));
        canvas.drawRRect(RRect.fromRectAndRadius(tbl, const Radius.circular(2)), Paint()..color = const Color(0xFFA9865D));
      }
      canvas.drawRRect(RRect.fromRectAndRadius(sofa, const Radius.circular(3)), stroke);
      canvas.drawRRect(RRect.fromRectAndRadius(tbl, const Radius.circular(2)), stroke);
    } else if (r.type == 'shop') {
      final cnt = Rect.fromLTWH(rect.right - 12, rect.top + 8, 9, max(12, rect.height - 20));
      final top = Rect.fromLTWH(rect.left + rect.width * 0.35, rect.top + 5, rect.width * 0.55, 8);
      if (!tech) {
        canvas.drawRect(cnt, Paint()..color = const Color(0xFFB7926A));
        canvas.drawRect(top, Paint()..color = const Color(0xFFB7926A));
      }
      canvas.drawRect(cnt, stroke);
      canvas.drawRect(top, stroke);
    } else if (r.type == 'pooja') {
      final ped = Rect.fromCenter(center: Offset(rect.center.dx, rect.top + 11), width: min(22, rect.width * 0.65), height: 10);
      if (!tech) canvas.drawRect(ped, Paint()..color = const Color(0xFFB97C3A));
      canvas.drawRect(ped, stroke);
      canvas.drawCircle(Offset(ped.center.dx, ped.center.dy), 3, Paint()..color = const Color(0xFFF59E0B));
    } else if (r.type == 'wc') {
      final bowl = Rect.fromCenter(center: Offset(rect.right - 11, rect.center.dy), width: 9, height: 13);
      if (!tech) canvas.drawOval(bowl, Paint()..color = Colors.white);
      canvas.drawOval(bowl, stroke);
    } else if (r.type == 'bath') {
      final sink = Rect.fromCenter(center: Offset(rect.right - 9, rect.top + 11), width: 8, height: 10);
      if (!tech) canvas.drawOval(sink, Paint()..color = Colors.white);
      canvas.drawOval(sink, stroke);
    } else if (r.type == 'stair') {
      final steps = (rect.height / 7).floor().clamp(5, 13);
      for (var i = 1; i < steps; i++) {
        final y = rect.top + rect.height * i / steps;
        canvas.drawLine(Offset(rect.left + 2, y), Offset(rect.right - 2, y), stroke);
        if (rect.width > 20 && i <= 11 && i % 2 == 1) {
          final stNum = _tp('$i', TextStyle(fontSize: 5.0, fontWeight: FontWeight.w700, color: stroke.color));
          stNum.paint(canvas, Offset(rect.left + 4, y - stNum.height));
        }
      }
      canvas.drawLine(Offset(rect.center.dx, rect.bottom - 5), Offset(rect.center.dx, rect.top + 5), Paint()..color = ink..strokeWidth = 1.0);
    } else if (r.type == 'parking') {
      // HARD GUARD: ONLY draw sedan car on Ground Floor inside real car bays (>= 7' × 10.5')!
      if (floorIdx != 0 || r.w < 7.0 || r.h < 10.5) return;
      final cw = min(rect.width * 0.56, 38.0), ch = min(rect.height * 0.72, 74.0);
      if (cw < 18 || ch < 28) return;
      final car = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(rect.center.dx, rect.center.dy + 4), width: cw, height: ch), Radius.circular(cw * 0.28));
      canvas.drawRRect(car.shift(const Offset(2, 2)), Paint()..color = Colors.black.withValues(alpha: 0.16));
      canvas.drawRRect(car, Paint()..color = tech ? Colors.white : const Color(0xFFDCD8CE));
      canvas.drawRRect(car, stroke);
      final roof = RRect.fromRectAndRadius(Rect.fromCenter(center: car.center, width: cw * 0.76, height: ch * 0.52), Radius.circular(cw * 0.16));
      canvas.drawRRect(roof, Paint()..color = tech ? const Color(0xFFE2E8F0) : const Color(0xFF475569));
      canvas.drawRRect(roof.deflate(3), Paint()..color = tech ? Colors.white : const Color(0xFFCBC7BD));
    } else if (r.type == 'bike' && floorIdx == 0) {
      // Sleek top-down two-wheeler / scooter vector (never a car!)
      final bw = min(rect.width * 0.34, 14.0), bh = min(rect.height * 0.58, 34.0);
      if (bw < 6 || bh < 14) return;
      final cBike = Offset(rect.center.dx, rect.center.dy + 2);
      final body = RRect.fromRectAndRadius(Rect.fromCenter(center: cBike, width: bw, height: bh), Radius.circular(bw * 0.45));
      canvas.drawRRect(body, Paint()..color = tech ? const Color(0xFFE2E8F0) : const Color(0xFF475569));
      canvas.drawRRect(body, stroke);
      // Handlebar line
      canvas.drawLine(Offset(cBike.dx - bw * 0.95, cBike.dy - bh * 0.28), Offset(cBike.dx + bw * 0.95, cBike.dy - bh * 0.28), Paint()..color = ink..strokeWidth = 1.6);
      // Wheels
      canvas.drawLine(Offset(cBike.dx, cBike.dy - bh * 0.46), Offset(cBike.dx, cBike.dy - bh * 0.30), Paint()..color = Colors.black87..strokeWidth = 2.6);
      canvas.drawLine(Offset(cBike.dx, cBike.dy + bh * 0.30), Offset(cBike.dx, cBike.dy + bh * 0.46), Paint()..color = Colors.black87..strokeWidth = 2.6);
    }
  }

  void _drawShopShutter(Canvas canvas, Rect rect, bool tech) {
    final bar = Rect.fromLTWH(rect.left + 3, rect.bottom - 3, rect.width - 6, 6);
    canvas.drawRect(bar, Paint()..color = tech ? const Color(0xFF64748B) : const Color(0xFFCBD5E1));
    canvas.drawRect(bar, Paint()..color = const Color(0xFF334155)..style = PaintingStyle.stroke..strokeWidth = 0.8);
    for (var y = bar.top + 1.5; y < bar.bottom; y += 2) {
      canvas.drawLine(Offset(bar.left, y), Offset(bar.right, y), Paint()..color = const Color(0xFF475569)..strokeWidth = 0.6);
    }
  }

  void _drawDoorSwing(Canvas canvas, RoomRect r, Rect rect, Color paper, Color wall, bool isMain) {
    if (r.doorWall == 'none' || ['ots', 'garden', 'courtyard', 'parking', 'bike'].contains(r.type)) return;
    final d = min(15.0, min(rect.width, rect.height) * 0.30);
    if (d < 7) return;
    final leaf = isMain ? const Color(0xFF9A5B25) : wall;
    final pLeaf = Paint()..color = leaf..strokeWidth = isMain ? 2.2 : 1.4;
    final pArc = Paint()..color = leaf.withValues(alpha: 0.58)..style = PaintingStyle.stroke..strokeWidth = 0.9;
    final flip = r.doorFlip;
    if (r.doorWall == 'bottom') {
      final px = flip ? rect.right - min(rect.width * 0.25, 10.0) : rect.left + min(rect.width * 0.25, 10.0);
      canvas.drawLine(Offset(px, rect.bottom), Offset(flip ? px - d : px + d, rect.bottom), Paint()..color = paper..strokeWidth = 6.0);
      canvas.drawLine(Offset(px, rect.bottom), Offset(px, rect.bottom - d), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(px, rect.bottom), radius: d), flip ? -pi : -pi / 2, pi / 2, false, pArc);
    } else if (r.doorWall == 'top') {
      final px = flip ? rect.right - min(rect.width * 0.25, 10.0) : rect.left + min(rect.width * 0.25, 10.0);
      canvas.drawLine(Offset(px, rect.top), Offset(flip ? px - d : px + d, rect.top), Paint()..color = paper..strokeWidth = 6.0);
      canvas.drawLine(Offset(px, rect.top), Offset(px, rect.top + d), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(px, rect.top), radius: d), flip ? pi / 2 : 0, pi / 2, false, pArc);
    } else if (r.doorWall == 'right') {
      final py = flip ? rect.bottom - min(rect.height * 0.25, 10.0) : rect.top + min(rect.height * 0.25, 10.0);
      canvas.drawLine(Offset(rect.right, py), Offset(rect.right, flip ? py - d : py + d), Paint()..color = paper..strokeWidth = 6.0);
      canvas.drawLine(Offset(rect.right, py), Offset(rect.right - d, py), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(rect.right, py), radius: d), flip ? pi : pi / 2, pi / 2, false, pArc);
    } else if (r.doorWall == 'left') {
      final py = flip ? rect.bottom - min(rect.height * 0.25, 10.0) : rect.top + min(rect.height * 0.25, 10.0);
      canvas.drawLine(Offset(rect.left, py), Offset(rect.left, flip ? py - d : py + d), Paint()..color = paper..strokeWidth = 6.0);
      canvas.drawLine(Offset(rect.left, py), Offset(rect.left + d, py), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(rect.left, py), radius: d), flip ? -pi / 2 : 0, pi / 2, false, pArc);
    }
  }

  void _drawWindow(Canvas canvas, RoomRect r, Rect rect, Color paper, bool tech) {
    final wp = Paint()..color = tech ? const Color(0xFF1D4ED8) : const Color(0xFF0284C7)..strokeWidth = 1.6;
    final bp = Paint()..color = paper..strokeWidth = 6.0;
    for (final w in r.winWalls) {
      if (w == 'top' && rect.width > 24) {
        final l = min(rect.width * 0.44, 26.0);
        final x1 = rect.center.dx - l / 2;
        canvas.drawLine(Offset(x1, rect.top), Offset(x1 + l, rect.top), bp);
        canvas.drawLine(Offset(x1, rect.top - 1.3), Offset(x1 + l, rect.top - 1.3), wp);
        canvas.drawLine(Offset(x1, rect.top + 1.3), Offset(x1 + l, rect.top + 1.3), wp);
      } else if (w == 'bottom' && rect.width > 24) {
        final l = min(rect.width * 0.44, 26.0);
        final x1 = rect.center.dx - l / 2;
        canvas.drawLine(Offset(x1, rect.bottom), Offset(x1 + l, rect.bottom), bp);
        canvas.drawLine(Offset(x1, rect.bottom - 1.3), Offset(x1 + l, rect.bottom - 1.3), wp);
        canvas.drawLine(Offset(x1, rect.bottom + 1.3), Offset(x1 + l, rect.bottom + 1.3), wp);
      } else if (w == 'right' && rect.height > 24) {
        final l = min(rect.height * 0.44, 26.0);
        final y1 = rect.center.dy - l / 2;
        canvas.drawLine(Offset(rect.right, y1), Offset(rect.right, y1 + l), bp);
        canvas.drawLine(Offset(rect.right - 1.3, y1), Offset(rect.right - 1.3, y1 + l), wp);
        canvas.drawLine(Offset(rect.right + 1.3, y1), Offset(rect.right + 1.3, y1 + l), wp);
      } else if (w == 'left' && rect.height > 24) {
        final l = min(rect.height * 0.44, 26.0);
        final y1 = rect.center.dy - l / 2;
        canvas.drawLine(Offset(rect.left, y1), Offset(rect.left, y1 + l), bp);
        canvas.drawLine(Offset(rect.left - 1.3, y1), Offset(rect.left - 1.3, y1 + l), wp);
        canvas.drawLine(Offset(rect.left + 1.3, y1), Offset(rect.left + 1.3, y1 + l), wp);
      }
    }
  }

  void _drawCompassRose(Canvas canvas, Offset c, double rad, Color ink, Color sub, String facing) {
    const facingMap = {'N': 0.0, 'NE': 45.0, 'E': 90.0, 'SE': 135.0, 'S': 180.0, 'SW': 225.0, 'W': 270.0, 'NW': 315.0};
    final rot = (-(facingMap[facing] ?? 90.0) + 180.0) * pi / 180.0;
    canvas.drawCircle(c, rad, Paint()..color = sub.withValues(alpha: 0.14));
    canvas.drawCircle(c, rad, Paint()..color = ink.withValues(alpha: 0.5)..style = PaintingStyle.stroke..strokeWidth = 0.8);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    for (var i = 0; i < 4; i++) {
      canvas.rotate(pi / 2);
      final tri = Path()..moveTo(0, -rad + 2)..lineTo(3, 0)..lineTo(0, -2)..close();
      canvas.drawPath(tri, Paint()..color = i == 0 ? colors.accent : ink);
      final tri2 = Path()..moveTo(0, -rad + 2)..lineTo(-3, 0)..lineTo(0, -2)..close();
      canvas.drawPath(tri2, Paint()..color = sub.withValues(alpha: 0.35));
    }
    canvas.restore();
    final nt = _tp('N', TextStyle(fontSize: 6.6, fontWeight: FontWeight.w900, color: colors.accent));
    nt.paint(canvas, Offset(c.dx - nt.width / 2, c.dy - rad - 8.5));
  }

  @override
  bool shouldRepaint(covariant NakshaPainter old) => true;
}
