import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'engines/cost_engine.dart';
import 'engines/naksha_engine.dart';
import 'engines/native_bridge.dart';
import 'i18n/translations.dart';
import 'models/house_models.dart';
import 'screens/brief_screen.dart';
import 'screens/cost_screen.dart';
import 'screens/studio_screen.dart';
import 'screens/vastu_screen.dart';
import 'screens/vault_screen.dart';
import 'theme/app_themes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AavaasAiApp());
}

class AavaasAiApp extends StatefulWidget {
  const AavaasAiApp({super.key});

  @override
  State<AavaasAiApp> createState() => _AavaasAiAppState();
}

class _AavaasAiAppState extends State<AavaasAiApp> {
  AppPaletteId _palette = AppPaletteId.emerald;
  Brightness _brightness = Brightness.light;
  String _lang = 'en';

  @override
  Widget build(BuildContext context) {
    final isDark = _brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );
    return MaterialApp(
      title: 'Aavaas AI · ARD Corp',
      debugShowCheckedModeBanner: false,
      theme: buildAavaasTheme(_palette, _brightness),
      themeAnimationDuration: const Duration(milliseconds: 360),
      themeAnimationCurve: Curves.easeOutCubic,
      home: HomeShell(
        palette: _palette,
        brightness: _brightness,
        lang: _lang,
        onPalette: (p) => setState(() => _palette = p),
        onBrightness: (b) => setState(() => _brightness = b),
        onLang: (l) => setState(() => _lang = l),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.palette,
    required this.brightness,
    required this.lang,
    required this.onPalette,
    required this.onBrightness,
    required this.onLang,
  });

  final AppPaletteId palette;
  final Brightness brightness;
  final String lang;
  final ValueChanged<AppPaletteId> onPalette;
  final ValueChanged<Brightness> onBrightness;
  final ValueChanged<String> onLang;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  HouseBrief _brief = HouseBrief();
  late List<HousePlan> _variants;
  int _activeVariantIdx = 0;
  bool _synthesizing = false;
  int _synthStep = 0;
  List<SavedPlanEntry> _vault = [];

  @override
  void initState() {
    super.initState();
    _variants = generateAllVariants(_brief);
    _loadVault();
  }

  Future<void> _loadVault() async {
    final raw = await NativeBridge.loadVault();
    if (!mounted) return;
    setState(() {
      _vault = raw.map(SavedPlanEntry.fromJson).toList();
    });
  }

  Future<void> _persistVault() async {
    await NativeBridge.saveVault(_vault.map((e) => e.toJson()).toList());
  }

  HousePlan get _activePlan => _variants[_activeVariantIdx.clamp(0, _variants.length - 1)];

  void _refreshPlans() {
    setState(() {
      _variants = generateAllVariants(_brief);
    });
  }

  Future<void> _runSynthesis() async {
    setState(() {
      _synthesizing = true;
      _synthStep = 0;
      _variants = generateAllVariants(_brief);
      _activeVariantIdx = 0;
    });
    for (var s = 1; s <= 4; s++) {
      await Future.delayed(const Duration(milliseconds: 220));
      if (!mounted) return;
      setState(() => _synthStep = s);
    }
    await Future.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;
    setState(() {
      _synthesizing = false;
      _tab = 1;
    });
  }

  void _saveCurrentPlan() {
    final plan = _activePlan;
    final est = computeCost(plan.totalBuiltUp, plan.brief);
    final now = DateTime.now();
    final entry = SavedPlanEntry(
      id: 'p_${now.millisecondsSinceEpoch}',
      name: '${plan.brief.width.toInt()}×${plan.brief.length.toInt()} ${plan.brief.bhk}BHK ${plan.brief.facing}',
      savedAt: '${now.day}/${now.month}/${now.year}',
      variantId: plan.id,
      vastuScore: plan.vastuScore,
      totalBuiltUp: plan.totalBuiltUp,
      cost: est.grandTotal,
      brief: plan.brief.copy(),
    );
    setState(() => _vault.insert(0, entry));
    _persistVault();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Plan saved offline to Vault'), behavior: SnackBarBehavior.floating),
    );
  }

  void _sharePlan() {
    final p = _activePlan;
    final est = computeCost(p.totalBuiltUp, p.brief);
    final txt = 'Aavaas AI — Home Plan Summary\n'
        'Plot: ${p.brief.width.toInt()}×${p.brief.length.toInt()} ft (${p.plotArea} sq ft)\n'
        'Config: ${p.brief.bhk}BHK · ${p.brief.floors == 1 ? "Ground" : "G+${p.brief.floors - 1}"} · ${p.brief.facing} Facing\n'
        'City: ${est.cityName} (${p.brief.quality.toUpperCase()})\n'
        'Built-up: ${p.totalBuiltUp} sq ft | Vastu: ${p.vastuScore}/100 | NBC: ${p.nbcScore}%\n'
        'Est. Budget (2026): ${formatInr(est.bandLow)} – ${formatInr(est.bandHigh)}\n'
        'Timeline: ~${est.totalMonths} months\n\n'
        'Developed by ARD Corp · Aavaas AI';
    NativeBridge.shareText(txt);
  }

  void _openThemeSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final c = AppColors.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(widget.lang, 'themeTitle'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
              const SizedBox(height: 12),
              ...kPalettes.map((p) {
                final active = p.id == widget.palette;
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: active ? c.accentSoft : Colors.transparent,
                  leading: CircleAvatar(radius: 12, backgroundColor: p.seed),
                  title: Text(tr(widget.lang, p.labelKey), style: TextStyle(fontSize: 14, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: c.textPrimary)),
                  trailing: active ? Icon(Icons.check_rounded, color: c.accent) : null,
                  onTap: () { widget.onPalette(p.id); Navigator.pop(ctx); },
                );
              }),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () { widget.onBrightness(Brightness.light); Navigator.pop(ctx); },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: widget.brightness == Brightness.light ? c.accentSoft : Colors.transparent,
                        side: BorderSide(color: widget.brightness == Brightness.light ? c.accent : c.border),
                      ),
                      icon: const Icon(Icons.light_mode_rounded, size: 17),
                      label: Text(tr(widget.lang, 'light')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () { widget.onBrightness(Brightness.dark); Navigator.pop(ctx); },
                      style: OutlinedButton.styleFrom(
                        backgroundColor: widget.brightness == Brightness.dark ? c.accentSoft : Colors.transparent,
                        side: BorderSide(color: widget.brightness == Brightness.dark ? c.accent : c.border),
                      ),
                      icon: const Icon(Icons.dark_mode_rounded, size: 17),
                      label: Text(tr(widget.lang, 'dark')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _openLangSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final c = AppColors.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Language', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
              const SizedBox(height: 8),
              ...kLanguages.map((l) => ListTile(
                    title: Text(l.native, style: TextStyle(fontWeight: l.code == widget.lang ? FontWeight.w700 : FontWeight.w500)),
                    trailing: l.code == widget.lang ? Icon(Icons.check_rounded, color: c.accent) : null,
                    onTap: () { widget.onLang(l.code); Navigator.pop(ctx); },
                  )),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = widget.brightness == Brightness.dark;
    final screens = [
      BriefScreen(brief: _brief, lang: widget.lang, onChanged: _refreshPlans, onGenerate: _runSynthesis),
      StudioScreen(
        variants: _variants,
        activeVariantIdx: _activeVariantIdx,
        onVariantChanged: (i) => setState(() => _activeVariantIdx = i),
        lang: widget.lang,
        isDark: isDark,
        onSave: _saveCurrentPlan,
        onShare: _sharePlan,
      ),
      CostScreen(
        plan: _activePlan,
        brief: _brief,
        lang: widget.lang,
        onToggleExtras: (v) { _brief.includeExtras = v; _refreshPlans(); },
      ),
      VastuScreen(
        plan: _activePlan,
        brief: _brief,
        lang: widget.lang,
        onApplyTip: (type, val) {
          setState(() {
            if (type == 'variant') {
              final idx = _variants.indexWhere((x) => x.id == val);
              if (idx >= 0) _activeVariantIdx = idx;
            } else if (type == 'extra') {
              _brief.extras[val] = true;
              _variants = generateAllVariants(_brief);
            } else if (type == 'masonry') {
              _brief.masonry = val;
              _variants = generateAllVariants(_brief);
            } else if (type == 'floors') {
              _brief.floors = int.parse(val);
              _variants = generateAllVariants(_brief);
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Upgrade applied'), behavior: SnackBarBehavior.floating),
          );
        },
      ),
      VaultScreen(
        vault: _vault,
        lang: widget.lang,
        isDark: isDark,
        onOpen: (item) => setState(() {
          _brief = item.brief.copy();
          _variants = generateAllVariants(_brief);
          _activeVariantIdx = _variants.indexWhere((v) => v.id == item.variantId).clamp(0, 2);
          _tab = 1;
        }),
        onDelete: (id) {
          setState(() => _vault.removeWhere((e) => e.id == id));
          _persistVault();
        },
      ),
    ];

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(11)),
                  child: Icon(Icons.home_work_rounded, color: c.accentInk, size: 19),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(widget.lang, 'appName'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
                    Text('ARD Corp · ${_brief.width.toInt()}×${_brief.length.toInt()} ${_brief.facing}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: c.textMuted)),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: _openLangSheet,
                tooltip: 'Language',
                icon: Icon(Icons.translate_rounded, size: 21, color: c.textSecondary),
              ),
              IconButton(
                onPressed: _openThemeSheet,
                tooltip: 'Theme',
                icon: Icon(Icons.palette_outlined, size: 21, color: c.textSecondary),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(key: ValueKey(_tab), child: screens[_tab]),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.edit_note_rounded), label: tr(widget.lang, 'navDesign')),
                NavigationDestination(icon: const Icon(Icons.grid_view_rounded), label: tr(widget.lang, 'navStudio')),
                NavigationDestination(icon: const Icon(Icons.currency_rupee_rounded), label: tr(widget.lang, 'navCost')),
                NavigationDestination(icon: const Icon(Icons.explore_outlined), label: tr(widget.lang, 'navVastu')),
                NavigationDestination(icon: const Icon(Icons.bookmarks_outlined), label: tr(widget.lang, 'navVault')),
              ],
            ),
          ),
        ),
        if (_synthesizing) _buildSynthesisOverlay(c),
      ],
    );
  }

  Widget _buildSynthesisOverlay(AppColors c) {
    const labels = [
      'Validating plot setbacks & NBC 2026 rules',
      'Generating 3 Vastu-aligned floor layouts',
      'Placing doors, furniture & RCC grid',
      'Computing 2026 city BOQ & phase cost',
    ];
    return Material(
      color: c.bg.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          width: 310,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(18)),
                child: Icon(Icons.home_work_rounded, color: c.accent, size: 30),
              ),
              const SizedBox(height: 14),
              Text(tr(widget.lang, 'synthTitle'), textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
              const SizedBox(height: 2),
              Text('Aavaas AI Engine · ARD Corp', style: TextStyle(fontSize: 12, color: c.textMuted)),
              const SizedBox(height: 16),
              ...List.generate(labels.length, (i) {
                final done = _synthStep > i;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 18, color: done ? c.accent : c.textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text(labels[i], style: TextStyle(fontSize: 12.5, fontWeight: done ? FontWeight.w700 : FontWeight.w400, color: done ? c.textPrimary : c.textMuted))),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
