import 'package:flutter/material.dart';
import '../data/catalog_100.dart';
import '../engines/cost_engine.dart';
import '../engines/naksha_engine.dart';
import '../models/house_models.dart';
import '../painters/naksha_painter.dart';
import '../theme/app_themes.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.lang,
    required this.isDark,
    required this.onSelectTemplate,
  });

  final String lang;
  final bool isDark;
  final ValueChanged<CatalogTemplate> onSelectTemplate;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late final List<CatalogTemplate> _all = buildCatalog100();
  String _filter = 'all';
  String _query = '';

  List<CatalogTemplate> get _filtered => _all.where((tpl) {
        if (_filter == '15x30' && tpl.sizeTag != '15x30') return false;
        if (_filter == '21x30' && tpl.sizeTag != '21x30') return false;
        if (_filter == 'Shop' && !tpl.tags.contains('Shop')) return false;
        if (_filter == 'Sep WC' && !tpl.tags.contains('Sep WC')) return false;
        if (_filter == 'Comb WC' && !tpl.tags.contains('Comb WC')) return false;
        if (_filter == 'OTS' && !tpl.tags.contains('OTS')) return false;
        if (_filter == 'G+1' && !tpl.tags.contains('G+1')) return false;
        if (_filter == 'Pooja' && !tpl.tags.contains('Pooja')) return false;
        if (_query.isNotEmpty) {
          final q = _query.toLowerCase();
          return tpl.name.toLowerCase().contains(q) ||
              tpl.code.toLowerCase().contains(q) ||
              tpl.summary.toLowerCase().contains(q) ||
              tpl.tags.any((t) => t.toLowerCase().contains(q));
        }
        return true;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final items = _filtered;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('100 Ready Plans Library', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: c.textPrimary)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                    child: Text('${items.length} / 100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text('50 designs for 15×30 ft · 50 designs for 21×30 ft · Tap any to edit in 2D/3D',
                  style: TextStyle(fontSize: 11.8, color: c.textSecondary)),
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(fontSize: 13, color: c.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search shop, separate WC, OTS, east, G+1…',
                  prefixIcon: Icon(Icons.search_rounded, size: 19, color: c.textMuted),
                  filled: true,
                  fillColor: c.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: c.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide(color: c.border)),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: const [
                    ('all', 'All (100)'), ('15x30', '15×30 (50)'), ('21x30', '21×30 (50)'),
                    ('Shop', 'Shop'), ('Sep WC', 'Separate WC'), ('Comb WC', 'Combined WC'),
                    ('OTS', 'OTS'), ('G+1', 'G+1 Duplex'), ('Pooja', 'Pooja'),
                  ].map((f) {
                    final on = _filter == f.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(f.$2, style: TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary)),
                        selected: on,
                        selectedColor: c.accent,
                        backgroundColor: c.surface,
                        showCheckmark: false,
                        side: BorderSide(color: on ? c.accent : c.border),
                        onSelected: (_) => setState(() => _filter = f.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: items.length,
            itemBuilder: (ctx, i) {
              final tpl = items[i];
              final brief = tpl.briefBuilder();
              final plan = generateAllVariants(brief).firstWhere((v) => v.id == tpl.variantId, orElse: () => generateAllVariants(brief).first);
              final est = computeCost(plan.totalBuiltUp, brief);
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => widget.onSelectTemplate(tpl),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          color: c.blueprintBg,
                          padding: const EdgeInsets.all(6),
                          child: CustomPaint(
                            painter: NakshaPainter(plan: plan, floorIdx: 0, colors: c, lang: widget.lang, isDark: widget.isDark, compact: true),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(tpl.code, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: c.accent)),
                                Text('${brief.width.toInt()}×${brief.length.toInt()} ft', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: c.textMuted)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(tpl.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c.textPrimary)),
                            const SizedBox(height: 2),
                            Text('${formatInr(est.grandTotal)} · V${plan.vastuScore}', style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w700, color: c.textSecondary)),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 3,
                              runSpacing: 3,
                              children: tpl.tags.take(3).map((t) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(5)),
                                    child: Text(t, style: TextStyle(fontSize: 8.8, fontWeight: FontWeight.w700, color: c.textSecondary)),
                                  )).toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
