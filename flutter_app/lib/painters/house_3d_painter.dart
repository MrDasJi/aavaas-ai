import 'dart:math';
import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../models/house_models.dart';

class _Face3D {
  _Face3D(this.pts, this.depth, this.color, this.stroke);
  final List<Offset> pts;
  final double depth;
  final Color color;
  final Color? stroke;
}

class House3DPainter extends CustomPainter {
  House3DPainter({
    required this.plan,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.explode,
    required this.sunAngle,
    required this.isDark,
  });

  final HousePlan plan;
  final double yaw;
  final double pitch;
  final double zoom;
  final double explode;
  final double sunAngle;
  final bool isDark;

  Color _shade(Color c, double f) {
    return Color.fromARGB(
      (c.a * 255).round(),
      (c.r * 255 * f).round().clamp(0, 255),
      (c.g * 255 * f).round().clamp(0, 255),
      (c.b * 255 * f).round().clamp(0, 255),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final st = kArchStyles[plan.brief.style] ?? kArchStyles['modern']!;
    final plotW = plan.brief.width;
    final plotL = plan.brief.length;
    final floors = plan.floors.length;
    const floorH = 10.2;
    final gap = explode * 11.0;

    final maxSpan = max(max(plotW, plotL), floors * (floorH + gap));
    final s = (min(size.width, size.height) * 0.56 * zoom) / max(28.0, maxSpan);
    final cx = size.width / 2;
    final cy = size.height * 0.62 + explode * 20;

    final cosY = cos(yaw), sinY = sin(yaw);
    final cosP = cos(pitch), sinP = sin(pitch);

    (Offset, double) proj(double x, double y, double z) {
      final rx = x * cosY - y * sinY;
      final ry = x * sinY + y * cosY;
      return (Offset(cx + rx * s, cy + (ry * sinP - z * cosP) * s), ry * cosP + z * sinP);
    }

    final faces = <_Face3D>[];
    void pushQuad(List<List<double>> pts, Color col, Color? stroke) {
      final p2 = <Offset>[];
      var d = 0.0;
      for (final p in pts) {
        final r = proj(p[0], p[1], p[2]);
        p2.add(r.$1);
        d += r.$2;
      }
      faces.add(_Face3D(p2, d / pts.length, col, stroke));
    }

    final sx = cos(sunAngle), sy = sin(sunAngle);
    void addBox(double x0, double y0, double z0, double x1, double y1, double z1, Color base, Color? stroke) {
      pushQuad([[x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]], _shade(base, 1.04), stroke);
      pushQuad([[x0, y1, z0], [x1, y1, z0], [x1, y1, z1], [x0, y1, z1]], _shade(base, (0.88 + sy * 0.14).clamp(0.68, 1.06)), stroke);
      pushQuad([[x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1]], _shade(base, (0.76 - sy * 0.12).clamp(0.60, 1.00)), stroke);
      pushQuad([[x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [x1, y0, z1]], _shade(base, (0.84 + sx * 0.14).clamp(0.66, 1.04)), stroke);
      pushQuad([[x0, y0, z0], [x0, y1, z0], [x0, y1, z1], [x0, y0, z1]], _shade(base, (0.72 - sx * 0.12).clamp(0.58, 0.98)), stroke);
    }

    final hw = plotW / 2, hl = plotL / 2;
    addBox(-hw, -hl, -1.2, hw, hl, 0, isDark ? const Color(0xFF253230) : const Color(0xFFDDE4E0), isDark ? const Color(0xFF3A4D49) : const Color(0xFFBFCAC5));
    pushQuad([[-hw - 3, hl + 1.5, -0.8], [hw + 3, hl + 1.5, -0.8], [hw + 3, hl + 8.5, -0.8], [-hw - 3, hl + 8.5, -0.8]], isDark ? const Color(0xFF1A2324) : const Color(0xFFCBD5D2), null);

    const roomCols = {
      'living': Color(0xFF8BD8BF), 'master': Color(0xFF93C5FD), 'bedroom': Color(0xFFA5B4FC),
      'guest': Color(0xFF7DD3FC), 'kitchen': Color(0xFFFCD34D), 'dining': Color(0xFFFDBA74),
      'bath': Color(0xFF67E8F9), 'pooja': Color(0xFFFDE047), 'stair': Color(0xFFCBD5E1),
      'parking': Color(0xFF94A3B8), 'garden': Color(0xFF4ADE80), 'courtyard': Color(0xFFA3E635),
    };

    for (var fi = 0; fi < floors; fi++) {
      final fl = plan.floors[fi];
      final z0 = fi * (floorH + gap);
      final bx0 = fl.bx - hw, by0 = fl.by - hl;
      final bx1 = bx0 + fl.bw, by1 = by0 + fl.bh;
      addBox(bx0 - 0.5, by0 - 0.5, z0, bx1 + 0.5, by1 + 0.5, z0 + 0.9, isDark ? const Color(0xFF3A4847) : const Color(0xFFD2DBD7), isDark ? const Color(0xFF1E2827) : const Color(0xFFB2BEB8));

      final solid = explode < 0.16;
      for (final r in fl.rooms) {
        final rx0 = r.x - hw, ry0 = r.y - hl;
        final rx1 = rx0 + r.w, ry1 = ry0 + r.h;
        if (r.type == 'garden' || r.type == 'courtyard') {
          pushQuad([[rx0, ry0, z0 + 1.0], [rx1, ry0, z0 + 1.0], [rx1, ry1, z0 + 1.0], [rx0, ry1, z0 + 1.0]], roomCols[r.type]!, const Color(0xFF65A30D));
          continue;
        }
        final hBox = solid ? floorH - 0.9 : 4.2;
        final c = solid ? (isDark ? const Color(0xFF4A5A5D) : st.wall) : (roomCols[r.type] ?? const Color(0xFFCBD5E1));
        addBox(rx0 + 0.2, ry0 + 0.2, z0 + 0.9, rx1 - 0.2, ry1 - 0.2, z0 + 0.9 + hBox, c, isDark ? const Color(0xFF1E2A2A) : const Color(0xFFABB5B2));
      }

      if (fi == floors - 1 && explode < 0.24) {
        final rz = z0 + floorH;
        addBox(bx0 - 1.0, by0 - 1.0, rz, bx1 + 1.0, by1 + 1.0, rz + 0.9, st.parapet, const Color(0xFF334155));
        addBox(bx0 - 0.3, by0 - 0.3, rz + 0.9, bx1 + 0.3, by0 + 0.3, rz + 2.6, st.wall, const Color(0xFF64748B));
        addBox(bx0 - 0.3, by1 - 0.3, rz + 0.9, bx1 + 0.3, by1 + 0.3, rz + 2.6, st.wall, const Color(0xFF64748B));
        addBox(bx0 + 1.2, by0 + 2, rz + 0.9, bx0 + min(8.0, fl.bw * 0.3), by0 + min(11.0, fl.bh * 0.3), rz + 7.2, st.wall, const Color(0xFF64748B));
        if (plan.brief.extras['solar'] == true) {
          final px0 = bx0 + fl.bw * 0.45, py0 = by0 + fl.bh * 0.28;
          for (var k = 0; k < 3; k++) {
            pushQuad(
              [[px0 + k * 4.2, py0, rz + 1.3], [px0 + k * 4.2 + 3.4, py0, rz + 1.3], [px0 + k * 4.2 + 3.4, py0 + 6.2, rz + 3.0], [px0 + k * 4.2, py0 + 6.2, rz + 3.0]],
              const Color(0xFF173B6E),
              const Color(0xFF93C5FD),
            );
          }
        }
      }
    }

    faces.sort((a, b) => a.depth.compareTo(b.depth));
    for (final f in faces) {
      final path = Path()..moveTo(f.pts[0].dx, f.pts[0].dy);
      for (var i = 1; i < f.pts.length; i++) {
        path.lineTo(f.pts[i].dx, f.pts[i].dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = f.color);
      if (f.stroke != null) {
        canvas.drawPath(path, Paint()..color = f.stroke!..style = PaintingStyle.stroke..strokeWidth = 0.7);
      }
    }

    final tp = TextPainter(
      text: TextSpan(
        text: 'Drag to orbit · ${floors == 1 ? "G" : "G+${floors - 1}"} · ARD Corp',
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: isDark ? const Color(0xAAFFFFFF) : const Color(0xAA1E293B)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, const Offset(14, 14));
  }

  @override
  bool shouldRepaint(covariant House3DPainter old) => true;
}
