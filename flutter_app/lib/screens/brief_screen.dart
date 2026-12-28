import 'package:flutter/material.dart';
import '../data/india_data.dart';
import '../engines/cost_engine.dart';
import '../engines/naksha_engine.dart';
import '../engines/prompt_parser.dart';
import '../i18n/translations.dart';
import '../models/house_models.dart';
import '../theme/app_themes.dart';

class BriefScreen extends StatefulWidget {
  const BriefScreen({
    super.key,
    required this.brief,
    required this.lang,
    required this.onChanged,
    required this.onGenerate,
  });

  final HouseBrief brief;
  final String lang;
  final VoidCallback onChanged;
  final VoidCallback onGenerate;

  @override
  State<BriefScreen> createState() => _BriefScreenState();
}

class _BriefScreenState extends State<BriefScreen> {
  final _promptCtrl = TextEditingController();

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  void _runPrompt([String? preset]) {
    final text = preset ?? _promptCtrl.text;
    if (preset != null) _promptCtrl.text = preset;
    final res = applyPromptToBrief(text, widget.brief);
    widget.onChanged();
    if (res.tags.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AI parsed: ${res.tags.join(' · ')}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    if (preset == null) widget.onGenerate();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final b = widget.brief;
    final sb = getSetbacks(b);
    final approxBuilt = ((b.width - sb.left - sb.right).clamp(10, 120) *
            (b.length - sb.front - sb.rear).clamp(12, 140) *
            b.floors *
            0.96)
        .round();
    final est = computeCost(approxBuilt, b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Text(
          tr(widget.lang, 'heroTitle'),
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: c.textPrimary, letterSpacing: -0.7, height: 1.15),
        ),
        const SizedBox(height: 6),
        Text(
          tr(widget.lang, 'heroDesc'),
          style: TextStyle(fontSize: 13.5, color: c.textSecondary, height: 1.4),
        ),
        const SizedBox(height: 16),

        // AI Prompt Box
        Container(
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border, width: 1.2),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: c.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  onSubmitted: (_) => _runPrompt(),
                  style: TextStyle(fontSize: 13.5, color: c.textPrimary),
                  decoration: InputDecoration(
                    hintText: tr(widget.lang, 'promptHint'),
                    hintStyle: TextStyle(fontSize: 12.5, color: c.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => _runPrompt(),
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.accentInk,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                child: const Icon(Icons.arrow_forward_rounded, size: 19),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Quick preset chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _presetChip(c, '20×40 · 2BHK Budget', '20x40 east 2BHK budget ground parking pooja'),
              _presetChip(c, '30×45 · 3BHK Duplex', '30x45 east 3BHK duplex modern parking pooja balcony'),
              _presetChip(c, '40×60 · 4BHK Villa', '40x60 north 4BHK G+1 luxury contemporary courtyard solar'),
              _presetChip(c, '25×50 · G+2 Mumbai', '25x50 west 3BHK G+2 tropical lift parking mumbai'),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Live Budget Card (Finnable-inspired clarity)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(widget.lang, 'liveBudget'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textMuted)),
                      const SizedBox(height: 2),
                      Text(formatInr(est.grandTotal), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: c.textPrimary, letterSpacing: -0.9)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(99)),
                    child: Text('₹${est.ratePerSqFt}/sf', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: c.border),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _miniStat(c, '${(b.width * b.length).round()} sf', tr(widget.lang, 'plotArea')),
                  _miniStat(c, '$approxBuilt sf', tr(widget.lang, 'builtUp')),
                  _miniStat(c, '${est.totalMonths} ${tr(widget.lang, 'months')}', tr(widget.lang, 'timeline')),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: widget.onGenerate,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.accentInk,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(tr(widget.lang, 'generate'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Plot Dimensions Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(c, tr(widget.lang, 'plotSection')),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _sliderBox(
                        c,
                        tr(widget.lang, 'width'),
                        '${b.width.toInt()} ft',
                        b.width,
                        18,
                        80,
                        (v) { b.width = v.roundToDouble(); widget.onChanged(); },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _sliderBox(
                        c,
                        tr(widget.lang, 'length'),
                        '${b.length.toInt()} ft',
                        b.length,
                        24,
                        100,
                        (v) { b.length = v.roundToDouble(); widget.onChanged(); },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(tr(widget.lang, 'city'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: b.city,
                  dropdownColor: c.surface,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: c.subtle,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                  ),
                  items: kCityRates2026.values
                      .map((ct) => DropdownMenuItem(value: ct.id, child: Text('${ct.name} · ₹${ct.standard}/sf', style: TextStyle(fontSize: 13.5, color: c.textPrimary))))
                      .toList(),
                  onChanged: (v) { if (v != null) { b.city = v; widget.onChanged(); } },
                ),
                const SizedBox(height: 14),
                _sectionTitle(c, tr(widget.lang, 'facing')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'].map((d) {
                    final active = b.facing == d;
                    return ChoiceChip(
                      label: Text(d, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? c.accentInk : c.textSecondary)),
                      selected: active,
                      selectedColor: c.accent,
                      backgroundColor: c.subtle,
                      showCheckmark: false,
                      side: BorderSide(color: active ? c.accent : c.border),
                      onSelected: (_) { b.facing = d; widget.onChanged(); },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Home Config Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(c, tr(widget.lang, 'configSection')),
                const SizedBox(height: 10),
                Text(tr(widget.lang, 'bhk'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                _segRow(c, [1, 2, 3, 4, 5].map((n) => (n.toString(), '$n')).toList(), b.bhk.toString(), (v) { b.bhk = int.parse(v); widget.onChanged(); }),
                const SizedBox(height: 12),
                Text(tr(widget.lang, 'floors'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                _segRow(c, const [('1', 'G'), ('2', 'G+1'), ('3', 'G+2'), ('4', 'G+3')], b.floors.toString(), (v) { b.floors = int.parse(v); widget.onChanged(); }),
                const SizedBox(height: 12),
                Text(tr(widget.lang, 'quality'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                _segRow(c, const [('basic', 'Basic'), ('standard', 'Standard'), ('premium', 'Premium'), ('luxury', 'Luxury')], b.quality, (v) { b.quality = v; widget.onChanged(); }),
                const SizedBox(height: 12),
                Text(tr(widget.lang, 'masonry'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                _segRow(c, const [('aac', 'AAC Blocks'), ('brick', 'Red Bricks')], b.masonry, (v) { b.masonry = v; widget.onChanged(); }),
                const SizedBox(height: 12),
                Text(tr(widget.lang, 'setback'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
                const SizedBox(height: 6),
                _segRow(c, const [('compact', 'Compact'), ('standard', 'Standard'), ('spacious', 'Spacious')], b.setbackPreset, (v) { b.setbackPreset = v; widget.onChanged(); }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Amenities & Style Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(c, tr(widget.lang, 'extras')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    ('parking', 'Parking'), ('pooja', 'Pooja'), ('garden', 'Garden'),
                    ('courtyard', 'Courtyard'), ('balcony', 'Balcony'), ('study', 'Study'),
                    ('lift', 'Lift'), ('solar', 'Solar'),
                  ].map((e) {
                    final on = b.extras[e.$1] == true;
                    return FilterChip(
                      label: Text(e.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? c.accent : c.textSecondary)),
                      selected: on,
                      selectedColor: c.accentSoft,
                      backgroundColor: c.subtle,
                      checkmarkColor: c.accent,
                      side: BorderSide(color: on ? c.accent : c.border),
                      onSelected: (val) { b.extras[e.$1] = val; widget.onChanged(); },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                _sectionTitle(c, tr(widget.lang, 'style')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    ('modern', 'Modern'), ('contemporary', 'Contemporary'),
                    ('tropical', 'Tropical'), ('neoclassical', 'Neo-Classical'),
                  ].map((s) {
                    final on = b.style == s.$1;
                    return ChoiceChip(
                      label: Text(s.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: on ? c.accentInk : c.textSecondary)),
                      selected: on,
                      selectedColor: c.accent,
                      backgroundColor: c.subtle,
                      showCheckmark: false,
                      side: BorderSide(color: on ? c.accent : c.border),
                      onSelected: (_) { b.style = s.$1; widget.onChanged(); },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(tr(widget.lang, 'developedBy'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: c.textMuted)),
        ),
      ],
    );
  }

  Widget _presetChip(AppColors c, String label, String prompt) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ActionChip(
          label: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary)),
          backgroundColor: c.surface,
          side: BorderSide(color: c.border),
          shape: const StadiumBorder(),
          onPressed: () => _runPrompt(prompt),
        ),
      );

  Widget _sectionTitle(AppColors c, String text) => Text(
        text.toUpperCase(),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: c.textMuted),
      );

  Widget _miniStat(AppColors c, String val, String lbl) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(val, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: c.textPrimary)),
          Text(lbl, style: TextStyle(fontSize: 11, color: c.textMuted)),
        ],
      );

  Widget _sliderBox(AppColors c, String label, String value, double cur, double min, double max, ValueChanged<double> onChanged) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: c.textSecondary, fontWeight: FontWeight.w600)),
              Text(value, style: TextStyle(fontSize: 12.5, color: c.textPrimary, fontWeight: FontWeight.w800)),
            ],
          ),
          Slider(value: cur.clamp(min, max), min: min, max: max, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _segRow(AppColors c, List<(String, String)> items, String active, ValueChanged<String> onPick) {
    return Row(
      children: items.map((it) {
        final on = it.$1 == active;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onPick(it.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: on ? c.accent : c.subtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: on ? c.accent : c.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  it.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? c.accentInk : c.textSecondary),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
