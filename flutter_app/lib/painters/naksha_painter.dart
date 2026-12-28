import 'dart:math';
import 'package:flutter/material.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

String formatDimFt(double ft, [String unit = 'ft']) {
  if (unit == 'm') return '${(ft * 0.3048).toStringAsFixed(1)}m';
  final whole = ft.floor();
  final inches = ((ft - whole) * 12).round();
  if (inches == 12) return "${whole + 1}'";
  return inches > 0 ? "$whole'$inches\"" : "$whole'";
}

class NakshaMetrics {
  const NakshaMetrics({required this.ox, required this.oy, required this.scale, required this.drawW, required this.drawH});
  final double ox, oy, scale, drawW, drawH;
}

NakshaMetrics computeNakshaMetrics(Size size, HousePlan plan, {bool compact = false}) {
  final padL = compact ? 8.0 : 42.0;
  final padR = compact ? 8.0 : 34.0;
  final padT = compact ? 8.0 : 38.0;
  final padB = compact ? 8.0 : 68.0;
  final availW = max(36.0, size.width - padL - padR);
  final availH = max(36.0, size.height - padT - padB);
  final scale = min(availW / plan.brief.width, availH / plan.brief.length);
  final drawW = plan.brief.width * scale;
  final drawH = plan.brief.length * scale;
  final ox = padL + (availW - drawW) / 2;
  final oy = padT + (availH - drawH) / 2;
  return NakshaMetrics(ox: ox, oy: oy, scale: scale, drawW: drawW, drawH: drawH);
}

RoomRect? hitTestRoom(Offset localPos, Size size, HousePlan plan, int floorIdx) {
  final m = computeNakshaMetrics(size, plan);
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
    this.compact = false,
  });

  final HousePlan plan;
  final int floorIdx;
  final AppColors colors;
  final String lang;
  final bool isDark;
  final String? selectedRoomId;
  final bool showDims, showFurn, showVastu, showColumns, showSun, showMep, showAreaSqFt, compact;

  Color _tint(String type) {
    final a = isDark ? 0.20 : 0.14;
    switch (type) {
      case 'master': return Color.fromRGBO(59, 130, 246, a);
      case 'bedroom': return Color.fromRGBO(99, 102, 241, a * 0.95);
      case 'guest': return Color.fromRGBO(14, 165, 233, a * 0.9);
      case 'living': return Color.fromRGBO(16, 185, 129, a);
      case 'drawing': return Color.fromRGBO(20, 184, 166, a);
      case 'dining': return Color.fromRGBO(251, 146, 60, a);
      case 'kitchen': return Color.fromRGBO(245, 158, 11, a * 1.15);
      case 'bath': return Color.fromRGBO(6, 182, 212, a * 1.25);
      case 'wc': return Color.fromRGBO(14, 116, 144, a * 1.25);
      case 'pooja': return Color.fromRGBO(234, 179, 8, a * 1.4);
      case 'shop': return Color.fromRGBO(249, 115, 22, a * 1.25);
      case 'ots': return Color.fromRGBO(250, 204, 21, isDark ? 0.10 : 0.16);
      case 'garden': return Color.fromRGBO(34, 197, 94, a * 1.35);
      case 'courtyard': return Color.fromRGBO(132, 204, 22, a * 1.25);
      case 'stair': return Color.fromRGBO(100, 116, 139, a * 1.1);
      case 'parking': return Color.fromRGBO(148, 163, 184, a * 0.9);
      case 'lift': return Color.fromRGBO(71, 85, 105, a * 1.6);
      default: return Color.fromRGBO(148, 163, 184, a * 0.7);
    }
  }

  TextPainter _tp(String text, TextStyle style, {double maxW = 200}) {
    return TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '',
    )..layout(maxWidth: maxW);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fl = plan.floors[floorIdx.clamp(0, plan.floors.length - 1)];
    final m = computeNakshaMetrics(size, plan, compact: compact);
    final paper = isDark ? const Color(0xFF101716) : const Color(0xFFFFFFFF);
    final wallOuter = isDark ? const Color(0xFFE7F0ED) : const Color(0xFF162023);
    final wallInner = isDark ? const Color(0xFFB5C6C1) : const Color(0xFF28373C);
    final subCol = isDark ? const Color(0xFFA8BDB7) : const Color(0xFF47585D);
    final unit = plan.brief.unit;

    // Sheet background + crisp architectural frame
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)), Paint()..color = paper);

    // Subtle CAD dot-grid background on full view
    if (!compact) {
      final gp = Paint()..color = colors.accent.withValues(alpha: isDark ? 0.08 : 0.06)..strokeWidth = 0.7;
      for (var gx = 16.0; gx < size.width - 8; gx += 20) {
        for (var gy = 16.0; gy < size.height - 40; gy += 20) {
          canvas.drawCircle(Offset(gx, gy), 0.7, gp);
        }
      }
    }

    // Road strip along front (bottom)
    if (!compact) {
      final rr = RRect.fromRectAndRadius(Rect.fromLTWH(m.ox - 8, m.oy + m.drawH + 7, m.drawW + 16, 18), const Radius.circular(4));
      canvas.drawRRect(rr, Paint()..color = isDark ? const Color(0xFF1E292B) : const Color(0xFFE8EEF0));
      final rp = Paint()..color = subCol.withValues(alpha: 0.45)..strokeWidth = 1;
      for (var x = m.ox; x < m.ox + m.drawW; x += 14) {
        canvas.drawLine(Offset(x, m.oy + m.drawH + 16), Offset(min(x + 7, m.ox + m.drawW), m.oy + m.drawH + 16), rp);
      }
      final rt = _tp('ROAD · ${plan.brief.facing} FACING', TextStyle(fontSize: 8.2, fontWeight: FontWeight.w800, color: subCol, letterSpacing: 1.0), maxW: m.drawW + 12);
      rt.paint(canvas, Offset(m.ox + m.drawW / 2 - rt.width / 2, m.oy + m.drawH + 16 - rt.height / 2));
    }

    // Plot boundary rectangle
    final plotRect = Rect.fromLTWH(m.ox, m.oy, m.drawW, m.drawH);
    canvas.drawRect(plotRect, Paint()..color = isDark ? const Color(0xFF151E1D) : const Color(0xFFF6F9F8));
    canvas.drawRect(plotRect, Paint()..color = colors.accent.withValues(alpha: 0.55)..style = PaintingStyle.stroke..strokeWidth = 1.1);

    // Sun path arc
    if (showSun && !compact) {
      final arcRect = Rect.fromCenter(center: plotRect.center, width: m.drawW * 1.32, height: m.drawH * 0.92);
      canvas.drawArc(arcRect, pi, pi, false, Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.65)..style = PaintingStyle.stroke..strokeWidth = 1.4);
      canvas.drawCircle(Offset(plotRect.right + 10, plotRect.top + 18), 6, Paint()..color = const Color(0xFFF59E0B));
    }

    // Outer & inner wall pixel thickness scaled from real inches (9" vs 4.5")
    final outerThickPx = compact ? 2.2 : max(3.6, (plan.brief.outerWallIn / 12.0) * m.scale * 1.05).clamp(3.6, 8.5);
    final innerThickPx = compact ? 1.2 : max(2.2, (plan.brief.innerWallIn / 12.0) * m.scale * 1.0).clamp(2.2, 5.0);

    // 1. Rooms Fill + Furniture + Fixtures + MEP
    for (final r in fl.rooms) {
      final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
      final isSel = r.id == selectedRoomId;
      canvas.drawRect(rect, Paint()..color = isSel ? colors.accentSoft : _tint(r.type));

      // OTS diagonal X shaft marker
      if (r.type == 'ots') {
        final op = Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.72)..strokeWidth = 1.2;
        canvas.drawLine(rect.topLeft, rect.bottomRight, op);
        canvas.drawLine(rect.topRight, rect.bottomLeft, op);
      }

      if (showFurn && !compact) _drawFurniture(canvas, r, rect, wallInner.withValues(alpha: 0.36));

      // Inner room partition walls
      canvas.drawRect(rect, Paint()..color = isSel ? colors.accent : wallInner..style = PaintingStyle.stroke..strokeWidth = isSel ? 2.6 : innerThickPx);

      // MEP Electrical & Plumbing overlays
      if (showMep && !compact) _drawMep(canvas, r, rect);
    }

    // 2. Thick solid brick/masonry outer structural wall ring
    final buildRect = Rect.fromLTWH(m.ox + fl.bx * m.scale, m.oy + fl.by * m.scale, fl.bw * m.scale, fl.bh * m.scale);
    canvas.drawRect(buildRect, Paint()..color = wallOuter..style = PaintingStyle.stroke..strokeWidth = outerThickPx);

    // 3. Doors (real quarter-circle swing arcs!), Windows (double glazed frames!) & Shop Rolling Shutter
    if (!compact) {
      for (final r in fl.rooms) {
        final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
        if (r.type == 'shop') {
          _drawShopShutter(canvas, rect);
        } else {
          _drawDoorArc(canvas, r, rect, paper, wallOuter, r.isMainEntrance);
        }
        _drawWindows(canvas, r, rect, paper);
      }
    }

    // 4. RCC Columns
    if (showColumns && !compact) {
      for (final c in fl.columns) {
        final cs = max(5.5, (c.sizeIn / 12.0) * m.scale * 0.9).clamp(5.5, 9.5);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(m.ox + c.x * m.scale, m.oy + c.y * m.scale), width: cs, height: cs),
          Paint()..color = colors.accent,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(m.ox + c.x * m.scale, m.oy + c.y * m.scale), width: cs, height: cs),
          Paint()..color = paper..style = PaintingStyle.stroke..strokeWidth = 0.8,
        );
      }
    }

    // 5. Vastu 3x3 grid overlay
    if (showVastu && !compact) {
      final vp = Paint()..color = const Color(0xFFD97706).withValues(alpha: 0.72)..strokeWidth = 1.0;
      for (var i = 1; i <= 2; i++) {
        canvas.drawLine(Offset(m.ox + m.drawW * i / 3, m.oy), Offset(m.ox + m.drawW * i / 3, m.oy + m.drawH), vp);
        canvas.drawLine(Offset(m.ox, m.oy + m.drawH * i / 3), Offset(m.ox + m.drawW, m.oy + m.drawH * i / 3), vp);
      }
      const lbls = [['NW', 'N', 'NE'], ['W', 'BRAHMA', 'E'], ['SW', 'S', 'SE']];
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          final t = _tp(lbls[r][c], const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, color: Color(0xFFD97706)));
          t.paint(canvas, Offset(m.ox + m.drawW * (c + 0.5) / 3 - t.width / 2, m.oy + m.drawH * r / 3 + 3));
        }
      }
    }

    // 6. Smart Auto-Scaling Labels — ALWAYS visible on every room, even 12×18 or 15×30!
    if (!compact) {
      for (final r in fl.rooms) {
        final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
        if (rect.width < 18 || rect.height < 16) continue;
        final label = r.labelOverride ?? trRoom(lang, r.type);
        final rotate = rect.height > rect.width * 1.9 && rect.width < 52;
        final availW = rotate ? rect.height - 8 : rect.width - 6;
        final availH = rotate ? rect.width - 6 : rect.height - 6;
        final fs = (min(availW, availH) * 0.22).clamp(6.8, 10.5);
        final dimText = '${formatDimFt(r.w, unit)}×${formatDimFt(r.h, unit)}';
        final areaText = '${r.area} sf';

        final line1 = _tp(label, TextStyle(fontSize: fs, fontWeight: FontWeight.w800, color: wallOuter, height: 1.05), maxW: max(18, availW));
        final line2 = showDims && availH > fs * 2.1
            ? _tp(dimText, TextStyle(fontSize: max(6.0, fs - 1.3), fontWeight: FontWeight.w600, color: subCol, height: 1.05), maxW: max(18, availW))
            : null;
        final line3 = showAreaSqFt && availH > fs * 3.5 && availW > 30
            ? _tp(areaText, TextStyle(fontSize: max(5.8, fs - 1.7), fontWeight: FontWeight.w700, color: colors.accent, height: 1.05), maxW: max(18, availW))
            : null;

        final totalH = line1.height + (line2 != null ? line2.height + 1 : 0) + (line3 != null ? line3.height + 1 : 0);
        final pillW = min(availW + 4, max(line1.width, max(line2?.width ?? 0, line3?.width ?? 0)) + 8);
        final pillH = totalH + 5;

        canvas.save();
        canvas.translate(rect.center.dx, rect.center.dy);
        if (rotate) canvas.rotate(-pi / 2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: pillW, height: pillH), const Radius.circular(3.5)),
          Paint()..color = paper.withValues(alpha: 0.90),
        );
        var y = -totalH / 2;
        line1.paint(canvas, Offset(-line1.width / 2, y));
        y += line1.height + 1;
        if (line2 != null) {
          line2.paint(canvas, Offset(-line2.width / 2, y));
          y += line2.height + 1;
        }
        if (line3 != null) line3.paint(canvas, Offset(-line3.width / 2, y));
        canvas.restore();

        // Vastu dot indicator
        if (rect.width > 30 && rect.height > 24 && r.type != 'ots') {
          final dotCol = r.vastu?.status == 'good' ? colors.good : (r.vastu?.status == 'risk' ? colors.risk : colors.warn);
          canvas.drawCircle(Offset(rect.right - 6, rect.top + 6), 2.5, Paint()..color = dotCol);
        }
      }

      // 7. Crisp Exterior Dimension Chains (Width top, Length left)
      if (showDims) {
        final dp = Paint()..color = colors.accent..strokeWidth = 1.1;
        final ty = m.oy - 15;
        canvas.drawLine(Offset(m.ox, ty), Offset(m.ox + m.drawW, ty), dp);
        canvas.drawLine(Offset(m.ox, ty - 5), Offset(m.ox, ty + 5), dp);
        canvas.drawLine(Offset(m.ox + m.drawW, ty - 5), Offset(m.ox + m.drawW, ty + 5), dp);
        final wt = _tp('${formatDimFt(plan.brief.width, unit)} (${plan.brief.outerWallIn.toStringAsFixed(0)}" wall)', TextStyle(fontSize: 8.6, fontWeight: FontWeight.w800, color: colors.accent));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(m.ox + m.drawW / 2, ty), width: wt.width + 8, height: 13), const Radius.circular(3)), Paint()..color = paper);
        wt.paint(canvas, Offset(m.ox + m.drawW / 2 - wt.width / 2, ty - wt.height / 2));

        final lx = m.ox - 16;
        canvas.drawLine(Offset(lx, m.oy), Offset(lx, m.oy + m.drawH), dp);
        canvas.drawLine(Offset(lx - 5, m.oy), Offset(lx + 5, m.oy), dp);
        canvas.drawLine(Offset(lx - 5, m.oy + m.drawH), Offset(lx + 5, m.oy + m.drawH), dp);
        canvas.save();
        canvas.translate(lx, m.oy + m.drawH / 2);
        canvas.rotate(-pi / 2);
        final lt = _tp(formatDimFt(plan.brief.length, unit), TextStyle(fontSize: 9.0, fontWeight: FontWeight.w800, color: colors.accent));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: lt.width + 8, height: 13), const Radius.circular(3)), Paint()..color = paper);
        lt.paint(canvas, Offset(-lt.width / 2, -lt.height / 2));
        canvas.restore();
      }

      // 8. North Compass Rose
      const facingMap = {'N': 0.0, 'NE': 45.0, 'E': 90.0, 'SE': 135.0, 'S': 180.0, 'SW': 225.0, 'W': 270.0, 'NW': 315.0};
      final nRad = (-(facingMap[plan.brief.facing] ?? 90.0) + 180.0) * pi / 180.0;
      final nc = Offset(size.width - 22, 24);
      canvas.drawCircle(nc, 13, Paint()..color = colors.subtle);
      canvas.save();
      canvas.translate(nc.dx, nc.dy);
      canvas.rotate(nRad);
      final arrow = Path()..moveTo(0, -9)..lineTo(3.5, 2)..lineTo(0, -1)..lineTo(-3.5, 2)..close();
      canvas.drawPath(arrow, Paint()..color = colors.accent);
      canvas.restore();
      final nt = _tp('N', TextStyle(fontSize: 7.2, fontWeight: FontWeight.w800, color: colors.accent));
      nt.paint(canvas, Offset(nc.dx - nt.width / 2, nc.dy - 21));

      // 9. ARD Corp Architectural Title Block
      final tb = RRect.fromRectAndRadius(Rect.fromLTWH(8, size.height - 34, size.width - 16, 26), const Radius.circular(6));
      canvas.drawRRect(tb, Paint()..color = colors.subtle);
      final tl = _tp(
        '${plan.brief.width.toInt()}×${plan.brief.length.toInt()}ft (${plan.plotArea} sf) · ${plan.brief.bhk}BHK · ${floorIdx == 0 ? "GF" : "F$floorIdx"} · Wall ${plan.brief.outerWallIn.toStringAsFixed(0)}"/${plan.brief.innerWallIn}"',
        TextStyle(fontSize: 8.2, fontWeight: FontWeight.w700, color: wallOuter),
        maxW: size.width * 0.72,
      );
      tl.paint(canvas, Offset(15, size.height - 21 - tl.height / 2));
      final tr = _tp('ARD CORP', TextStyle(fontSize: 8.4, fontWeight: FontWeight.w800, color: colors.accent, letterSpacing: 0.6));
      tr.paint(canvas, Offset(size.width - tr.width - 15, size.height - 21 - tr.height / 2));
    }
  }

  void _drawShopShutter(Canvas canvas, Rect rect) {
    final sp = Paint()..color = const Color(0xFFEA580C)..strokeWidth = 4.2;
    canvas.drawLine(Offset(rect.left + 4, rect.bottom), Offset(rect.right - 4, rect.bottom), sp);
    final dash = Paint()..color = Colors.white..strokeWidth = 1.6;
    for (var x = rect.left + 8; x < rect.right - 8; x += 8) {
      canvas.drawLine(Offset(x, rect.bottom), Offset(x + 3, rect.bottom), dash);
    }
  }

  void _drawDoorArc(Canvas canvas, RoomRect r, Rect rect, Color paper, Color wall, bool isMain) {
    if (r.doorWall == 'none' || ['ots', 'garden', 'courtyard', 'parking'].contains(r.type)) return;
    final d = min(15.0, min(rect.width, rect.height) * 0.30);
    if (d < 7) return;
    final leafCol = isMain ? const Color(0xFFB45309) : wall;
    final pLeaf = Paint()..color = leafCol..strokeWidth = isMain ? 2.4 : 1.5;
    final pArc = Paint()..color = leafCol.withValues(alpha: 0.6)..style = PaintingStyle.stroke..strokeWidth = 1.0;

    if (r.doorWall == 'bottom') {
      final px = rect.left + min(rect.width * 0.25, 10.0);
      canvas.drawLine(Offset(px, rect.bottom), Offset(px + d, rect.bottom), Paint()..color = paper..strokeWidth = 4.5);
      canvas.drawLine(Offset(px, rect.bottom), Offset(px, rect.bottom - d), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(px, rect.bottom), radius: d), -pi / 2, pi / 2, false, pArc);
    } else if (r.doorWall == 'top') {
      final px = rect.left + min(rect.width * 0.25, 10.0);
      canvas.drawLine(Offset(px, rect.top), Offset(px + d, rect.top), Paint()..color = paper..strokeWidth = 4.5);
      canvas.drawLine(Offset(px, rect.top), Offset(px, rect.top + d), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(px, rect.top), radius: d), 0, pi / 2, false, pArc);
    } else if (r.doorWall == 'right') {
      final py = rect.top + min(rect.height * 0.25, 10.0);
      canvas.drawLine(Offset(rect.right, py), Offset(rect.right, py + d), Paint()..color = paper..strokeWidth = 4.5);
      canvas.drawLine(Offset(rect.right, py), Offset(rect.right - d, py), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(rect.right, py), radius: d), pi / 2, pi / 2, false, pArc);
    } else if (r.doorWall == 'left') {
      final py = rect.top + min(rect.height * 0.25, 10.0);
      canvas.drawLine(Offset(rect.left, py), Offset(rect.left, py + d), Paint()..color = paper..strokeWidth = 4.5);
      canvas.drawLine(Offset(rect.left, py), Offset(rect.left + d, py), pLeaf);
      canvas.drawArc(Rect.fromCircle(center: Offset(rect.left, py), radius: d), 0, pi / 2, false, pArc);
    }
  }

  void _drawWindows(Canvas canvas, RoomRect r, Rect rect, Color paper) {
    final winPaint = Paint()..color = const Color(0xFF0284C7)..strokeWidth = 1.6;
    final bgPaint = Paint()..color = paper..strokeWidth = 5.2;
    for (final w in r.winWalls) {
      if (w == 'top' && rect.width > 22) {
        final len = min(rect.width * 0.45, 28.0);
        final x1 = rect.center.dx - len / 2;
        canvas.drawLine(Offset(x1, rect.top), Offset(x1 + len, rect.top), bgPaint);
        canvas.drawLine(Offset(x1, rect.top - 1.2), Offset(x1 + len, rect.top - 1.2), winPaint);
        canvas.drawLine(Offset(x1, rect.top + 1.2), Offset(x1 + len, rect.top + 1.2), winPaint);
      } else if (w == 'bottom' && rect.width > 22) {
        final len = min(rect.width * 0.45, 28.0);
        final x1 = rect.center.dx - len / 2;
        canvas.drawLine(Offset(x1, rect.bottom), Offset(x1 + len, rect.bottom), bgPaint);
        canvas.drawLine(Offset(x1, rect.bottom - 1.2), Offset(x1 + len, rect.bottom - 1.2), winPaint);
        canvas.drawLine(Offset(x1, rect.bottom + 1.2), Offset(x1 + len, rect.bottom + 1.2), winPaint);
      } else if (w == 'left' && rect.height > 22) {
        final len = min(rect.height * 0.45, 28.0);
        final y1 = rect.center.dy - len / 2;
        canvas.drawLine(Offset(rect.left, y1), Offset(rect.left, y1 + len), bgPaint);
        canvas.drawLine(Offset(rect.left - 1.2, y1), Offset(rect.left - 1.2, y1 + len), winPaint);
        canvas.drawLine(Offset(rect.left + 1.2, y1), Offset(rect.left + 1.2, y1 + len), winPaint);
      } else if (w == 'right' && rect.height > 22) {
        final len = min(rect.height * 0.45, 28.0);
        final y1 = rect.center.dy - len / 2;
        canvas.drawLine(Offset(rect.right, y1), Offset(rect.right, y1 + len), bgPaint);
        canvas.drawLine(Offset(rect.right - 1.2, y1), Offset(rect.right - 1.2, y1 + len), winPaint);
        canvas.drawLine(Offset(rect.right + 1.2, y1), Offset(rect.right + 1.2, y1 + len), winPaint);
      }
    }
  }

  void _drawFurniture(Canvas canvas, RoomRect r, Rect rect, Color col) {
    final p = Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.0;
    if (r.type == 'master' || r.type == 'bedroom' || r.type == 'guest') {
      final bw = min(rect.width * 0.56, 48.0), bh = min(rect.height * 0.46, 52.0);
      if (bw > 18 && bh > 16) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.center.dx - bw / 2, rect.top + 5, bw, bh), const Radius.circular(3)), p);
        canvas.drawRect(Rect.fromLTWH(rect.center.dx - bw / 2 + 3, rect.top + 8, bw / 2 - 5, 7), p);
        canvas.drawRect(Rect.fromLTWH(rect.center.dx + 2, rect.top + 8, bw / 2 - 5, 7), p);
      }
    } else if (r.type == 'kitchen' && rect.width > 22 && rect.height > 22) {
      canvas.drawRect(Rect.fromLTWH(rect.left + 3, rect.top + 3, rect.width - 6, 9), p);
      canvas.drawRect(Rect.fromLTWH(rect.right - 11, rect.top + 12, 8, max(8, rect.height - 16)), p);
      canvas.drawCircle(Offset(rect.left + 12, rect.top + 7.5), 2.3, p);
      canvas.drawCircle(Offset(rect.left + 20, rect.top + 7.5), 2.3, p);
    } else if (r.type == 'wc') {
      canvas.drawOval(Rect.fromCenter(center: Offset(rect.left + 10, rect.top + 12), width: 9, height: 12), p);
    } else if (r.type == 'bath') {
      canvas.drawRect(Rect.fromLTWH(rect.left + 4, rect.top + 4, 10, 10), p);
      if (rect.width > 26 && rect.height > 26) {
        canvas.drawOval(Rect.fromCenter(center: Offset(rect.right - 10, rect.bottom - 12), width: 9, height: 12), p);
      }
    } else if (r.type == 'stair') {
      final steps = (rect.height / 7).floor().clamp(4, 12);
      for (var i = 1; i < steps; i++) {
        final y = rect.top + rect.height * i / steps;
        canvas.drawLine(Offset(rect.left + 3, y), Offset(rect.right - 3, y), p);
      }
      canvas.drawLine(Offset(rect.center.dx, rect.bottom - 6), Offset(rect.center.dx, rect.top + 6), p);
    } else if (r.type == 'parking') {
      final cw = min(rect.width * 0.56, 46.0), ch = min(rect.height * 0.72, 76.0);
      if (cw > 18 && ch > 24) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: rect.center, width: cw, height: ch), const Radius.circular(8)), p);
      }
    } else if (r.type == 'living' || r.type == 'drawing') {
      if (rect.width > 36 && rect.height > 30) {
        canvas.drawRect(Rect.fromLTWH(rect.left + 5, rect.bottom - 14, min(rect.width * 0.6, 52), 9), p);
      }
    } else if (r.type == 'garden' || r.type == 'courtyard') {
      final rad = min(rect.width, rect.height) * 0.16;
      if (rad > 4) {
        canvas.drawCircle(Offset(rect.left + rect.width * 0.34, rect.top + rect.height * 0.36), rad, p);
        canvas.drawCircle(Offset(rect.left + rect.width * 0.68, rect.top + rect.height * 0.66), rad * 0.8, p);
      }
    }
  }

  void _drawMep(Canvas canvas, RoomRect r, Rect rect) {
    // Electrical ceiling fan point + plumbing pipe risers in wet zones
    if (['master', 'bedroom', 'living', 'drawing', 'dining', 'shop'].contains(r.type)) {
      canvas.drawCircle(Offset(rect.center.dx, rect.top + 10), 2.8, Paint()..color = const Color(0xFFDC2626));
    }
    if (['bath', 'wc', 'kitchen', 'utility'].contains(r.type)) {
      canvas.drawCircle(Offset(rect.left + 7, rect.top + 7), 3.2, Paint()..color = const Color(0xFF0284C7));
    }
  }

  @override
  bool shouldRepaint(covariant NakshaPainter old) => true;
}
