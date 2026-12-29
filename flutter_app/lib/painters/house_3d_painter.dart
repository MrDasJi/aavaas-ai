import 'dart:math';
import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../engines/engineering_engine.dart';
import '../models/house_models.dart';

class _Poly3D {
  _Poly3D(this.pts, this.depth, this.color, this.stroke, [this.sw = 0.7]);
  final List<Offset> pts;
  final double depth;
  final Color color;
  final Color? stroke;
  final double sw;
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
    this.viewMode = 'exterior', // 'exterior' | 'dollhouse' | 'frame' | 'under'
  });

  final HousePlan plan;
  final double yaw, pitch, zoom, explode, sunAngle;
  final bool isDark;
  final String viewMode;

  Color _shade(Color c, double f) => Color.fromARGB(
        (c.a * 255).round(),
        (c.r * 255 * f).round().clamp(0, 255),
        (c.g * 255 * f).round().clamp(0, 255),
        (c.b * 255 * f).round().clamp(0, 255),
      );

  @override
  void paint(Canvas canvas, Size size) {
    final st = kArchStyles[plan.brief.style] ?? kArchStyles['modern']!;
    final plotW = plan.brief.width;
    final plotL = plan.brief.length;
    final floors = plan.floors.length;
    final floorH = plan.brief.ceilingHeightFt;
    final plinthH = plan.brief.plinthHeightFt;
    final gap = explode * 10.0;
    final isUnder = viewMode == 'under';
    final isFrame = viewMode == 'frame';
    final isDollhouse = viewMode == 'dollhouse' || explode > 0.14;

    final maxSpan = max(max(plotW, plotL), (floors * (floorH + gap)) + (isUnder ? 12 : 4));
    final s = (min(size.width, size.height) * 0.56 * zoom) / max(22.0, maxSpan);
    final cx = size.width / 2;
    final cy = size.height * (isUnder ? 0.50 : 0.62) + explode * 18;

    final cosY = cos(yaw), sinY = sin(yaw);
    final cosP = cos(pitch), sinP = sin(pitch);

    (Offset, double) proj(double x, double y, double z) {
      final rx = x * cosY - y * sinY;
      final ry = x * sinY + y * cosY;
      return (Offset(cx + rx * s, cy + (ry * sinP - z * cosP) * s), ry * cosP + z * sinP);
    }

    final polys = <_Poly3D>[];
    void quad(List<List<double>> pts, Color col, Color? stroke, [double sw = 0.7]) {
      final p2 = <Offset>[];
      var d = 0.0;
      for (final p in pts) {
        final r = proj(p[0], p[1], p[2]);
        p2.add(r.$1);
        d += r.$2;
      }
      polys.add(_Poly3D(p2, d / pts.length, col, stroke, sw));
    }

    final sx = cos(sunAngle), sy = sin(sunAngle);
    void box(double x0, double y0, double z0, double x1, double y1, double z1, Color base, Color? stroke, [double sw = 0.7]) {
      quad([[x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]], _shade(base, 1.06), stroke, sw);
      quad([[x0, y1, z0], [x1, y1, z0], [x1, y1, z1], [x0, y1, z1]], _shade(base, (0.90 + sy * 0.14).clamp(0.70, 1.06)), stroke, sw);
      quad([[x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1]], _shade(base, (0.76 - sy * 0.12).clamp(0.60, 1.00)), stroke, sw);
      quad([[x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [x1, y0, z1]], _shade(base, (0.84 + sx * 0.14).clamp(0.66, 1.04)), stroke, sw);
      quad([[x0, y0, z0], [x0, y1, z0], [x0, y1, z1], [x0, y0, z1]], _shade(base, (0.72 - sx * 0.12).clamp(0.56, 0.96)), stroke, sw);
    }

    final hw = plotW / 2, hl = plotL / 2;
    final sub = computeSubstructure(plan);

    // ── MODE: EXPLORE UNDER THE HOUSE (Foundation X-Ray!) ──
    if (isUnder) {
      final fDepth = sub.footingDepthFt;
      // Translucent soil excavation block
      box(-hw - 1, -hl - 1, -fDepth - 1.5, hw + 1, hl + 1, 0, const Color(0x558B5E3C), const Color(0x886B4226), 0.9);
      // Ground datum plane
      quad([[-hw - 1.5, -hl - 1.5, 0], [hw + 1.5, -hl - 1.5, 0], [hw + 1.5, hl + 1.5, 0], [-hw - 1.5, hl + 1.5, 0]], const Color(0x3316A34A), const Color(0xFF15803D), 1.2);

      // Isolated RCC Footings + Pedestals + Columns
      final gf = plan.floors.first;
      for (final col in gf.columns) {
        final cx0 = col.x - hw, cy0 = col.y - hl;
        // PCC bed
        box(cx0 - 2.1, cy0 - 2.1, -fDepth - 0.5, cx0 + 2.1, cy0 + 2.1, -fDepth, const Color(0xFF94A3B8), const Color(0xFF475569));
        // RCC footing pad
        box(cx0 - 1.7, cy0 - 1.7, -fDepth, cx0 + 1.7, cy0 + 1.7, -fDepth + 1.3, const Color(0xFF64748B), const Color(0xFF1E293B));
        // Column pedestal rising to plinth
        box(cx0 - 0.45, cy0 - 0.45, -fDepth + 1.3, cx0 + 0.45, cy0 + 0.45, plinthH, const Color(0xFF475569), const Color(0xFF0F172A));
      }

      // Plinth beam perimeter
      final bx0 = gf.bx - hw, by0 = gf.by - hl, bx1 = bx0 + gf.bw, by1 = by0 + gf.bh;
      box(bx0 - 0.4, by0 - 0.4, 0, bx1 + 0.4, by0 + 0.4, 1.2, const Color(0xFF334155), const Color(0xFF0F172A));
      box(bx0 - 0.4, by1 - 0.4, 0, bx1 + 0.4, by1 + 0.4, 1.2, const Color(0xFF334155), const Color(0xFF0F172A));
      box(bx0 - 0.4, by0, 0, bx0 + 0.4, by1, 1.2, const Color(0xFF334155), const Color(0xFF0F172A));
      box(bx1 - 0.4, by0, 0, bx1 + 0.4, by1, 1.2, const Color(0xFF334155), const Color(0xFF0F172A));

      // Underground Water Sump Tank (Front Right, glowing blue!)
      box(bx1 - 6.5, by1 - 5.5, -fDepth + 0.2, bx1 - 1.0, by1 - 1.0, -0.2, const Color(0xDD0284C7), const Color(0xFF0C4A6E), 1.1);
      // 3-Chamber Septic Tank (Rear Left, amber!)
      box(bx0 + 1.0, by0 + 1.0, -fDepth + 0.3, bx0 + 6.8, by0 + 4.5, -0.2, const Color(0xDDD97706), const Color(0xFF78350F), 1.1);

      // Ghost outline of ground floor above plinth
      quad([[bx0, by0, plinthH], [bx1, by0, plinthH], [bx1, by1, plinthH], [bx0, by1, plinthH]], const Color(0x280F766E), const Color(0xFF0F766E), 1.4);
    }
    // ── MODES: EXTERIOR / DOLLHOUSE / RCC FRAME ──
    else {
      // Plot lawn/paving base + road
      box(-hw - 1.5, -hl - 1.5, -1.0, hw + 1.5, hl + 1.5, 0, isDark ? const Color(0xFF21312C) : const Color(0xFFD6E4D9), isDark ? const Color(0xFF364B44) : const Color(0xFFAABDAE));
      quad([[-hw - 3, hl + 2, -0.6], [hw + 3, hl + 2, -0.6], [hw + 3, hl + 8.5, -0.6], [-hw - 3, hl + 8.5, -0.6]], isDark ? const Color(0xFF1A2226) : const Color(0xFFC5CFD3), null);

      const roomCols = {
        'living': Color(0xFF8BD8BF), 'drawing': Color(0xFF5EEAD4), 'master': Color(0xFF93C5FD),
        'bedroom': Color(0xFFA5B4FC), 'guest': Color(0xFF7DD3FC), 'kitchen': Color(0xFFFCD34D),
        'dining': Color(0xFFFDBA74), 'bath': Color(0xFF67E8F9), 'wc': Color(0xFF38BDF8),
        'pooja': Color(0xFFFDE047), 'shop': Color(0xFFFB923C), 'stair': Color(0xFFCBD5E1),
        'parking': Color(0xFF94A3B8), 'bike': Color(0xFFCBD5E1), 'balcony': Color(0xFFBAE6FD),
        'garden': Color(0xFF4ADE80), 'ots': Color(0xFFFEF08A), 'study': Color(0xFFD8B4FE),
        'utility': Color(0xFFA5F3FC), 'store': Color(0xFFD6D3D1), 'lift': Color(0xFF64748B),
      };

      final gfRooms = plan.floors.first.rooms;
      final gfHasShop = gfRooms.any((r) => r.type == 'shop');
      final gfHasCarPark = gfRooms.any((r) => r.type == 'parking' && r.w >= 7.0 && r.h >= 10.5);

      for (var fi = 0; fi < floors; fi++) {
        final fl = plan.floors[fi];
        final z0 = (fi == 0 ? 0.0 : plinthH) + fi * (floorH + gap);
        final bx0 = fl.bx - hw, by0 = fl.by - hl, bx1 = bx0 + fl.bw, by1 = by0 + fl.bh;

        // Slab deck
        box(bx0 - 0.5, by0 - 0.5, z0, bx1 + 0.5, by1 + 0.5, z0 + (fi == 0 ? plinthH : 0.8), isDark ? const Color(0xFF384748) : const Color(0xFFCFD8D4), const Color(0xFF64748B));
        final zWall = z0 + (fi == 0 ? plinthH : 0.8);

        // Staircase Cutout Void on upper floor slabs (fi > 0)!
        if (fi > 0) {
          final stair = fl.rooms.where((r) => r.type == 'stair').firstOrNull;
          if (stair != null) {
            final sx0 = stair.x - hw + 0.2, sy0 = stair.y - hl + 0.2;
            final sx1 = sx0 + stair.w - 0.4, sy1 = sy0 + stair.h - 0.4;
            quad([[sx0, sy0, zWall + 0.06], [sx1, sy0, zWall + 0.06], [sx1, sy1, zWall + 0.06], [sx0, sy1, zWall + 0.06]], const Color(0xEE0F172A), const Color(0xFFDC2626), 1.3);
          }
        }

        if (isFrame) {
          for (final col in fl.columns) {
            final cx0 = col.x - hw, cy0 = col.y - hl;
            box(cx0 - 0.4, cy0 - 0.4, zWall, cx0 + 0.4, cy0 + 0.4, zWall + floorH, const Color(0xFF64748B), const Color(0xFF1E293B));
          }
        } else if (!isDollhouse) {
          // Clean cohesive exterior envelope box per floor
          final extColor = isDark ? const Color(0xFF39464D) : st.wall;
          box(bx0, by0, zWall, bx1, by1, zWall + floorH - 0.6, extColor, const Color(0xFF7B8B94), 0.9);

          // Front facade features strictly on Ground Floor (fi == 0)!
          if (fi == 0 && gfHasShop) {
            final sr = gfRooms.firstWhere((r) => r.type == 'shop');
            final sx0 = sr.x - hw, sx1 = min(bx1 - 0.4, sx0 + sr.w);
            quad([[sx0, by1 + 0.08, zWall + 0.2], [sx1, by1 + 0.08, zWall + 0.2], [sx1, by1 + 0.08, zWall + 7.4], [sx0, by1 + 0.08, zWall + 7.4]], const Color(0xFFEA580C), const Color(0xFF7C2D12), 1.0);
          }
          if (fi == 0 && gfHasCarPark) {
            final pr = gfRooms.firstWhere((r) => r.type == 'parking');
            final px0 = pr.x - hw, px1 = min(bx1 - 0.4, px0 + pr.w);
            quad([[px0, by1 + 0.08, zWall + 0.2], [px1, by1 + 0.08, zWall + 0.2], [px1, by1 + 0.08, zWall + 7.2], [px0, by1 + 0.08, zWall + 7.2]], const Color(0xFF334155), const Color(0xFF0F172A), 1.0);
          }
          // Main Teak Entrance Door
          quad([[bx1 - 4.4, by1 + 0.08, zWall + 0.1], [bx1 - 1.2, by1 + 0.08, zWall + 0.1], [bx1 - 1.2, by1 + 0.08, zWall + 7.2], [bx1 - 4.4, by1 + 0.08, zWall + 7.2]], const Color(0xFF7C4A21), const Color(0xFF451A03), 1.0);

          // Glazed windows on front
          final wCount = fl.bw >= 18 ? 2 : 1;
          for (var w = 0; w < wCount; w++) {
            final wx0 = bx0 + 2.0 + w * ((fl.bw - 6.0) / max(1, wCount));
            final wx1 = min(bx1 - 5.2, wx0 + 4.2);
            if (fi > 0 || wx1 > wx0 + 1.5) {
              final g0 = fi == 0 ? bx1 - 9.0 : wx0;
              final g1 = fi == 0 ? bx1 - 5.0 : wx0 + 4.0;
              quad([[g0, by1 + 0.09, zWall + 3.0], [g1, by1 + 0.09, zWall + 3.0], [g1, by1 + 0.09, zWall + 7.4], [g0, by1 + 0.09, zWall + 7.4]], const Color(0xCC38BDF8), const Color(0xFF0F172A), 1.1);
            }
          }
          if (fi > 0 && (plan.brief.extras['balcony'] == true || fl.rooms.any((r) => r.type == 'balcony'))) {
            box(bx0 - 0.3, by1, zWall, bx1 + 0.3, by1 + 2.6, zWall + 0.5, st.parapet, const Color(0xFF1E293B));
            quad([[bx0, by1 + 2.55, zWall + 0.5], [bx1, by1 + 2.55, zWall + 0.5], [bx1, by1 + 2.55, zWall + 3.2], [bx0, by1 + 2.55, zWall + 3.2]], const Color(0x667DD3FC), st.trim, 1.3);
          }
        } else {
          // Dollhouse color-coded room walls (open roof — strictly strips parking/shop if upper floor!)
          for (final r in fl.rooms) {
            final effType = (fi > 0 && (r.type == 'parking' || r.type == 'bike'))
                ? 'balcony'
                : ((fi > 0 && r.type == 'shop') ? 'bedroom' : r.type);
            final rx0 = r.x - hw, ry0 = r.y - hl, rx1 = rx0 + r.w, ry1 = ry0 + r.h;
            if (effType == 'ots' || effType == 'garden' || effType == 'courtyard' || effType == 'balcony') {
              quad([[rx0, ry0, zWall + 0.1], [rx1, ry0, zWall + 0.1], [rx1, ry1, zWall + 0.1], [rx0, ry1, zWall + 0.1]], roomCols[effType] ?? const Color(0xFFBAE6FD), const Color(0xFF475569));
            } else {
              box(rx0 + 0.15, ry0 + 0.15, zWall, rx1 - 0.15, ry1 - 0.15, zWall + 4.4, roomCols[effType] ?? const Color(0xFFCBD5E1), const Color(0xFF334155), 0.7);
            }
          }
        }

        // Top Roof + Parapet + Stair Mumty + Solar Panels (only on top floor exterior/frame)
        if (fi == floors - 1 && !isDollhouse) {
          final rz = zWall + floorH - 0.5;
          box(bx0 - 0.8, by0 - 0.8, rz, bx1 + 0.8, by1 + 0.8, rz + 0.8, st.parapet, const Color(0xFF0F172A));
          box(bx0 + 1.0, by0 + 1.5, rz + 0.8, bx0 + min(6.8, fl.bw * 0.34), by0 + min(9.5, fl.bh * 0.32), rz + 6.8, st.wall, const Color(0xFF64748B));
          if (plan.brief.extras['solar'] == true) {
            for (var k = 0; k < 3; k++) {
              final px0 = bx0 + fl.bw * 0.44 + k * 3.8;
              if (px0 + 3.0 < bx1) {
                quad([[px0, by0 + 3, rz + 1.2], [px0 + 3.0, by0 + 3, rz + 1.2], [px0 + 3.0, by0 + 8.5, rz + 2.8], [px0, by0 + 8.5, rz + 2.8]], const Color(0xFF173B6E), const Color(0xFF93C5FD), 0.9);
              }
            }
          }
        }
      }
    }

    polys.sort((a, b) => a.depth.compareTo(b.depth));
    for (final p in polys) {
      final path = Path()..moveTo(p.pts[0].dx, p.pts[0].dy);
      for (var i = 1; i < p.pts.length; i++) {
        path.lineTo(p.pts[i].dx, p.pts[i].dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = p.color);
      if (p.stroke != null) {
        canvas.drawPath(path, Paint()..color = p.stroke!..style = PaintingStyle.stroke..strokeWidth = p.sw);
      }
    }

    // Crisp Legend Banner
    final finW = plan.brief.finishedOuterWallIn.toStringAsFixed(1);
    final banner = isUnder
        ? 'UNDER HOUSE X-RAY · Footing -${sub.footingDepthFt.toStringAsFixed(1)}ft · Sump ${sub.sumpCapacityL}L · Wall $finW" fin.'
        : isDollhouse
            ? 'DOLLHOUSE VIEW · Ground-only Parking/Shop · Drag to orbit'
            : isFrame
                ? 'RCC FRAME · ${sub.columnSizeStr} Cols · ${sub.slabThicknessIn}" Slab · $finW" wall w/ plaster'
                : '3D EXTERIOR · ${floors == 1 ? "G" : "G+${floors - 1}"} · Drag to orbit';
    final tp = TextPainter(
      text: TextSpan(text: banner, style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w700, color: isDark ? Colors.white70 : const Color(0xFF1E293B))),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.width - 24);
    tp.paint(canvas, const Offset(12, 12));
  }

  @override
  bool shouldRepaint(covariant House3DPainter old) => true;
}
