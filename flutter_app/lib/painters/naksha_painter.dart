import 'dart:math';
import 'package:flutter/material.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

String formatDimFt(double ft) {
  final whole = ft.floor();
  final inches = ((ft - whole) * 12).round();
  if (inches == 12) return "${whole + 1}'";
  return inches > 0 ? "$whole'$inches\"" : "$whole'";
}

class NakshaMetrics {
  const NakshaMetrics({
    required this.ox,
    required this.oy,
    required this.scale,
    required this.drawW,
    required this.drawH,
  });
  final double ox;
  final double oy;
  final double scale;
  final double drawW;
  final double drawH;
}

NakshaMetrics computeNakshaMetrics(Size size, HousePlan plan, {bool compact = false}) {
  final padL = compact ? 10.0 : 34.0;
  final padR = compact ? 10.0 : 34.0;
  final padT = compact ? 10.0 : 34.0;
  final padB = compact ? 10.0 : 66.0;
  final availW = max(40.0, size.width - padL - padR);
  final availH = max(40.0, size.height - padT - padB);
  final scale = min(availW / plan.brief.width, availH / plan.brief.length);
  final drawW = plan.brief.width * scale;
  final drawH = plan.brief.length * scale;
  final ox = (size.width - drawW) / 2;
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
    this.showSetback = true,
    this.showColumns = true,
    this.showSun = false,
    this.compact = false,
  });

  final HousePlan plan;
  final int floorIdx;
  final AppColors colors;
  final String lang;
  final bool isDark;
  final String? selectedRoomId;
  final bool showDims;
  final bool showFurn;
  final bool showVastu;
  final bool showSetback;
  final bool showColumns;
  final bool showSun;
  final bool compact;

  Color _roomTint(String type) {
    final a = isDark ? 0.14 : 0.09;
    switch (type) {
      case 'living': return Color.fromRGBO(16, 185, 129, a);
      case 'master': return Color.fromRGBO(59, 130, 246, a);
      case 'bedroom': return Color.fromRGBO(99, 102, 241, a * 0.85);
      case 'kitchen': return Color.fromRGBO(245, 158, 11, a * 1.2);
      case 'dining': return Color.fromRGBO(251, 146, 60, a);
      case 'bath': return Color.fromRGBO(6, 182, 212, a * 1.15);
      case 'pooja': return Color.fromRGBO(234, 179, 8, a * 1.5);
      case 'garden': return Color.fromRGBO(34, 197, 94, a * 1.45);
      case 'courtyard': return Color.fromRGBO(132, 204, 22, a * 1.3);
      case 'study': return Color.fromRGBO(168, 85, 247, a);
      case 'lift': return Color.fromRGBO(71, 85, 105, a * 1.8);
      default: return Color.fromRGBO(100, 116, 139, a * 0.9);
    }
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style, {double maxW = 140}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxW);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fl = plan.floors[floorIdx.clamp(0, plan.floors.length - 1)];
    final m = computeNakshaMetrics(size, plan, compact: compact);
    final paper = isDark ? const Color(0xFF131B1A) : Colors.white;
    final wallCol = colors.blueprintWall;
    final subCol = colors.textSecondary;

    // Sheet background
    final sheetRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));
    canvas.drawRRect(sheetRect, Paint()..color = paper);

    if (!compact) {
      // Road strip
      final roadRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(m.ox - 6, m.oy + m.drawH + 6, m.drawW + 12, 16),
        const Radius.circular(4),
      );
      canvas.drawRRect(roadRect, Paint()..color = colors.subtle);
      _drawText(
        canvas,
        'ROAD · ${plan.brief.facing} FACING',
        Offset(m.ox + m.drawW / 2, m.oy + m.drawH + 14),
        TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: subCol, letterSpacing: 1.0),
        maxW: m.drawW,
      );
    }

    // Plot boundary dashed border
    final plotRect = Rect.fromLTWH(m.ox, m.oy, m.drawW, m.drawH);
    canvas.drawRect(plotRect, Paint()..color = isDark ? const Color(0xFF172120) : const Color(0xFFF9FBFA));
    _drawDashedRect(canvas, plotRect, colors.accent.withValues(alpha: 0.55), 1.1);

    // Sun path
    if (showSun && !compact) {
      final arcRect = Rect.fromCenter(center: plotRect.center, width: m.drawW * 1.25, height: m.drawH * 0.9);
      canvas.drawArc(
        arcRect,
        pi,
        pi,
        false,
        Paint()
          ..color = const Color(0xFFD97706).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      canvas.drawCircle(Offset(plotRect.right + 6, plotRect.top + 18), 6, Paint()..color = const Color(0xFFF59E0B));
    }

    // Rooms
    for (final r in fl.rooms) {
      final rect = Rect.fromLTWH(m.ox + r.x * m.scale, m.oy + r.y * m.scale, r.w * m.scale, r.h * m.scale);
      final isSel = r.id == selectedRoomId;
      canvas.drawRect(
        rect,
        Paint()..color = isSel ? colors.accentSoft : _roomTint(r.type),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = isSel ? colors.accent : wallCol
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSel ? 2.4 : (compact ? 1.1 : 1.6),
      );

      if (showFurn && !compact) _drawFurniture(canvas, r, rect, wallCol.withValues(alpha: 0.28));
      if (!compact) _drawDoor(canvas, r, rect, wallCol.withValues(alpha: 0.65));

      // Crisp room label pill
      if (!compact && rect.width > 34 && rect.height > 26) {
        final label = trRoom(lang, r.type);
        final fs = (min(rect.width, rect.height) * 0.14).clamp(7.5, 10.5);
        final dim = '${formatDimFt(r.w)}×${formatDimFt(r.h)}';
        final pillW = min(rect.width - 4, max(label.length * fs * 0.58, showDims ? dim.length * (fs - 1.5) * 0.56 : 0.0) + 10);
        final pillH = showDims && rect.height > 36 ? fs * 2.5 + 4 : fs + 6;
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: rect.center, width: pillW, height: pillH),
          const Radius.circular(4),
        );
        canvas.drawRRect(pill, Paint()..color = paper.withValues(alpha: 0.86));
        _drawText(
          canvas,
          label,
          Offset(rect.center.dx, showDims && rect.height > 36 ? rect.center.dy - fs * 0.45 : rect.center.dy),
          TextStyle(fontSize: fs, fontWeight: FontWeight.w700, color: wallCol),
          maxW: rect.width - 6,
        );
        if (showDims && rect.height > 36) {
          _drawText(
            canvas,
            dim,
            Offset(rect.center.dx, rect.center.dy + fs * 0.68),
            TextStyle(fontSize: max(6.8, fs - 1.6), fontWeight: FontWeight.w500, color: subCol),
            maxW: rect.width - 6,
          );
        }
        // Vastu status dot
        final dotColor = r.vastu?.status == 'good' ? colors.good : (r.vastu?.status == 'risk' ? colors.risk : colors.warn);
        canvas.drawCircle(Offset(rect.right - 7, rect.top + 7), 2.8, Paint()..color = dotColor);
      }
    }

    // Thick structural outer perimeter wall
    final buildRect = Rect.fromLTWH(m.ox + fl.bx * m.scale, m.oy + fl.by * m.scale, fl.bw * m.scale, fl.bh * m.scale);
    canvas.drawRect(
      buildRect,
      Paint()
        ..color = wallCol
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.8 : 3.0,
    );

    // RCC Columns
    if (showColumns && !compact) {
      for (final c in fl.columns) {
        final cr = Rect.fromCenter(center: Offset(m.ox + c.x * m.scale, m.oy + c.y * m.scale), width: 6, height: 6);
        canvas.drawRect(cr, Paint()..color = wallCol);
      }
    }

    // Vastu 3x3 overlay
    if (showVastu && !compact) {
      final p = Paint()
        ..color = const Color(0xFFD97706).withValues(alpha: 0.72)
        ..strokeWidth = 1.0;
      for (var i = 1; i <= 2; i++) {
        canvas.drawLine(Offset(m.ox + m.drawW * i / 3, m.oy), Offset(m.ox + m.drawW * i / 3, m.oy + m.drawH), p);
        canvas.drawLine(Offset(m.ox, m.oy + m.drawH * i / 3), Offset(m.ox + m.drawW, m.oy + m.drawH * i / 3), p);
      }
      const lbls = [['NW', 'N', 'NE'], ['W', 'BRAHMA', 'E'], ['SW', 'S', 'SE']];
      for (var r = 0; r < 3; r++) {
        for (var c = 0; c < 3; c++) {
          _drawText(
            canvas,
            lbls[r][c],
            Offset(m.ox + m.drawW * (c + 0.5) / 3, m.oy + m.drawH * r / 3 + 9),
            const TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: Color(0xFFD97706)),
          );
        }
      }
    }

    if (!compact) {
      // Top & left outer dimensions
      if (showDims) {
        final dimStyle = TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: colors.accent);
        _drawText(canvas, formatDimFt(plan.brief.width), Offset(m.ox + m.drawW / 2, m.oy - 14), dimStyle);
        canvas.save();
        canvas.translate(m.ox - 14, m.oy + m.drawH / 2);
        canvas.rotate(-pi / 2);
        _drawText(canvas, formatDimFt(plan.brief.length), Offset.zero, dimStyle);
        canvas.restore();
      }

      // North Compass (top-right)
      const facingMap = {'N': 0.0, 'NE': 45.0, 'E': 90.0, 'SE': 135.0, 'S': 180.0, 'SW': 225.0, 'W': 270.0, 'NW': 315.0};
      final northRad = (-(facingMap[plan.brief.facing] ?? 90.0) + 180.0) * pi / 180.0;
      final nc = Offset(size.width - 24, 24);
      canvas.drawCircle(nc, 13, Paint()..color = colors.subtle);
      canvas.save();
      canvas.translate(nc.dx, nc.dy);
      canvas.rotate(northRad);
      final arrow = Path()
        ..moveTo(0, -9)
        ..lineTo(3.5, 2)
        ..lineTo(0, -1)
        ..lineTo(-3.5, 2)
        ..close();
      canvas.drawPath(arrow, Paint()..color = colors.accent);
      canvas.restore();
      _drawText(canvas, 'N', Offset(nc.dx, nc.dy - 17), TextStyle(fontSize: 7.5, fontWeight: FontWeight.w800, color: colors.accent));

      // ARD Corp Title Block strip
      final tb = RRect.fromRectAndRadius(
        Rect.fromLTWH(10, size.height - 34, size.width - 20, 26),
        const Radius.circular(6),
      );
      canvas.drawRRect(tb, Paint()..color = colors.subtle);
      final tpL = TextPainter(
        text: TextSpan(
          text: 'AAVAAS AI · ${plan.brief.width.toInt()}×${plan.brief.length.toInt()}ft · ${plan.brief.bhk}BHK · ${floorIdx == 0 ? "G" : "F$floorIdx"}',
          style: TextStyle(fontSize: 8.8, fontWeight: FontWeight.w700, color: wallCol),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.65);
      tpL.paint(canvas, Offset(18, size.height - 26));
      final tpR = TextPainter(
        text: TextSpan(
          text: 'ARD CORP',
          style: TextStyle(fontSize: 8.8, fontWeight: FontWeight.w800, color: colors.accent, letterSpacing: 0.7),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tpR.paint(canvas, Offset(size.width - tpR.width - 18, size.height - 26));
    }
  }

  void _drawDashedRect(Canvas canvas, Rect r, Color col, double w) {
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawRect(r, p);
  }

  void _drawFurniture(Canvas canvas, RoomRect r, Rect rect, Color col) {
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    if (r.type == 'master' || r.type == 'bedroom' || r.type == 'guest') {
      final bw = min(rect.width * 0.54, 48.0);
      final bh = min(rect.height * 0.48, 52.0);
      if (bw > 18 && bh > 18) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(rect.center.dx - bw / 2, rect.top + 6, bw, bh), const Radius.circular(3)),
          p,
        );
      }
    } else if (r.type == 'stair') {
      final steps = (rect.height / 8).floor().clamp(4, 10);
      for (var i = 1; i < steps; i++) {
        final y = rect.top + rect.height * i / steps;
        canvas.drawLine(Offset(rect.left + 3, y), Offset(rect.right - 3, y), p);
      }
    } else if (r.type == 'parking') {
      final cw = min(rect.width * 0.58, 46.0);
      final ch = min(rect.height * 0.70, 84.0);
      if (cw > 20 && ch > 28) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: rect.center, width: cw, height: ch), const Radius.circular(8)),
          p,
        );
      }
    } else if (r.type == 'garden' || r.type == 'courtyard') {
      final rad = min(rect.width, rect.height) * 0.16;
      if (rad > 4) {
        canvas.drawCircle(Offset(rect.left + rect.width * 0.34, rect.top + rect.height * 0.38), rad, p);
        canvas.drawCircle(Offset(rect.left + rect.width * 0.68, rect.top + rect.height * 0.68), rad * 0.8, p);
      }
    } else if (r.type == 'kitchen' && rect.width > 24 && rect.height > 24) {
      canvas.drawRect(Rect.fromLTWH(rect.left + 3, rect.top + 3, rect.width - 6, 9), p);
      canvas.drawCircle(Offset(rect.left + 12, rect.top + 7.5), 2.2, p);
      canvas.drawCircle(Offset(rect.left + 20, rect.top + 7.5), 2.2, p);
    } else if (r.type == 'dining' && rect.width > 28 && rect.height > 28) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: rect.center, width: min(rect.width * 0.56, 40), height: min(rect.height * 0.38, 24)),
          const Radius.circular(3),
        ),
        p,
      );
    }
  }

  void _drawDoor(Canvas canvas, RoomRect r, Rect rect, Color col) {
    if (r.doorWall == 'none' || r.type == 'garden' || r.type == 'parking' || r.type == 'courtyard') return;
    final d = min(13.0, min(rect.width, rect.height) * 0.28);
    if (d < 6) return;
    final p = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    if (r.doorWall == 'bottom') {
      final px = rect.left + min(rect.width * 0.28, 12.0);
      canvas.drawLine(Offset(px, rect.bottom), Offset(px, rect.bottom - d), p);
    } else if (r.doorWall == 'top') {
      final px = rect.left + min(rect.width * 0.28, 12.0);
      canvas.drawLine(Offset(px, rect.top), Offset(px, rect.top + d), p);
    } else if (r.doorWall == 'right') {
      final py = rect.top + min(rect.height * 0.28, 12.0);
      canvas.drawLine(Offset(rect.right, py), Offset(rect.right - d, py), p);
    } else if (r.doorWall == 'left') {
      final py = rect.top + min(rect.height * 0.28, 12.0);
      canvas.drawLine(Offset(rect.left, py), Offset(rect.left + d, py), p);
    }
  }

  @override
  bool shouldRepaint(covariant NakshaPainter old) => true;
}
