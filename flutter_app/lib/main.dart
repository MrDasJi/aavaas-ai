import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'engines/cost_engine.dart';
import 'engines/naksha_engine.dart';
import 'engines/native_bridge.dart';
import 'i18n/translations.dart';
import 'models/house_models.dart';
import 'screens/brief_screen.dart';
import 'screens/builder_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/cost_screen.dart';
import 'screens/sketch_screen.dart';
import 'screens/structure_screen.dart';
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
      title: 'Aavaas AI v4 · ARD Corp',
      debugShowCheckedModeBanner: false,
      theme: buildAavaasTheme(_palette, _brightness),
      themeAnimationDuration: const Duration(milliseconds: 340),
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
  int _tab = 0; // 0 Brief, 1 100 Plans, 2 Studio, 3 Build/Under-House, 4 Cost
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
    setState(() => _vault = raw.map(SavedPlanEntry.fromJson).toList());
  }

  Future<void> _persistVault() async {
    await NativeBridge.saveVault(_vault.map((e) => e.toJson()).toList());
  }

  HousePlan get _activePlan => _variants[_activeVariantIdx.clamp(0, _variants.length - 1)];

  void _refreshPlans() => setState(() => _variants = generateAllVariants(_brief));

  void _applyQuickTweak(String action, String value) {
    setState(() {
      switch (action) {
        case 'shop':
          _brief.extras['shop'] = !(_brief.extras['shop'] == true);
          break;
        case 'wc':
          _brief.washroomMode = _brief.washroomMode == 'separate' ? 'combined' : 'separate';
          break;
        case 'ots':
          _brief.extras['ots'] = !(_brief.extras['ots'] == true);
          break;
        case 'floor1':
          _brief.floors = _brief.floors >= 2 ? 1 : 2;
          break;
        case 'wall':
          _brief.outerWallIn = _brief.outerWallIn >= 9 ? 4.5 : 9.0;
          break;
        case 'stair':
          _brief.stairSide = _brief.stairSide == 'left' ? 'right' : 'left';
          break;
      }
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
      await Future.delayed(const Duration(milliseconds: 170));
      if (!mounted) return;
      setState(() => _synthStep = s);
    }
    await Future.delayed(const Duration(milliseconds: 210));
    if (!mounted) return;
    setState(() {
      _synthesizing = false;
      _tab = 2; // jump straight to Studio
    });
  }

  void _saveCurrentPlan() {
    final plan = _activePlan;
    final est = computeCost(plan.totalBuiltUp, plan.brief);
    final now = DateTime.now();
    final entry = SavedPlanEntry(
      id: 'p_${now.millisecondsSinceEpoch}',
      name: '${plan.brief.width.toInt()}×${plan.brief.length.toInt()} ${plan.brief.bhk}BHK ${plan.brief.facing}${plan.brief.extras["shop"] == true ? " +Shop" : ""}',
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
    final txt = 'Aavaas AI v4.1 — Home Plan Summary\n'
        '${p.brief.customName.isNotEmpty ? "Project: ${p.brief.customName}\n" : ""}'
        'Plot: ${p.brief.width.toInt()}×${p.brief.length.toInt()} ft (${p.plotArea} sq ft) · Road: ${p.brief.roadWidthFt.toInt()} ft\n'
        'Config: ${p.brief.bhk}BHK · ${p.brief.floors == 1 ? "Ground" : "G+${p.brief.floors - 1}"} · ${p.brief.facing} Facing\n'
        'Washroom: ${p.brief.washroomMode} | Shop: ${p.brief.extras["shop"] == true ? "Yes (GF only)" : "No"} | OTS: ${p.brief.extras["ots"] == true ? "Yes" : "No"}\n'
        'Wall: ${p.brief.outerWallIn}"+${(p.brief.plasterSideIn * 2).toStringAsFixed(1)}" plaster = ${p.brief.finishedOuterWallIn.toStringAsFixed(1)}" fin. · Brick ${p.brief.brickLenMm.toInt()}×${p.brief.brickWidMm.toInt()}×${p.brief.brickHgtMm.toInt()}mm\n'
        'City: ${est.cityName} | Built-up: ${p.totalBuiltUp} sf | Vastu: ${p.vastuScore}/100\n'
        'Est. Budget (2026): ${formatInr(est.bandLow)} – ${formatInr(est.bandHigh)}\n\n'
        'Developed by ARD Corp · Aavaas AI v4.1 PRO';
    NativeBridge.shareText(txt);
  }

  void _openCatalogPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          appBar: AppBar(title: const Text('100 Middle-Class Plans')),
          body: CatalogScreen(
            lang: widget.lang,
            isDark: widget.brightness == Brightness.dark,
            onSelectTemplate: (tpl) {
              setState(() {
                _brief = tpl.briefBuilder();
                _variants = generateAllVariants(_brief);
                _activeVariantIdx = _variants.indexWhere((v) => v.id == tpl.variantId).clamp(0, 2);
                _tab = 2;
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Loaded ${tpl.code}: ${tpl.name}'), behavior: SnackBarBehavior.floating),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openVastuPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          appBar: AppBar(title: const Text('Vastu 9-Zone & AI Advisor')),
          body: VastuScreen(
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
              Navigator.pop(ctx);
            },
          ),
        ),
      ),
    );
  }

  void _openSketchPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SketchScreen(
          lang: widget.lang,
          isDark: widget.brightness == Brightness.dark,
          onLoadIntoStudio: (b) {
            setState(() {
              _brief = b;
              _variants = generateAllVariants(_brief);
              _activeVariantIdx = 0;
              _tab = 2;
            });
          },
        ),
      ),
    );
  }

  void _openVaultPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => StatefulBuilder(
          builder: (ctx2, setLocal) => Scaffold(
            appBar: AppBar(title: Text('Saved Plans (${_vault.length})')),
            body: VaultScreen(
              vault: _vault,
              lang: widget.lang,
              isDark: widget.brightness == Brightness.dark,
              onOpen: (item) {
                setState(() {
                  _brief = item.brief.copy();
                  _variants = generateAllVariants(_brief);
                  _activeVariantIdx = _variants.indexWhere((v) => v.id == item.variantId).clamp(0, 2);
                  _tab = 2;
                });
                Navigator.pop(ctx);
              },
              onDelete: (id) {
                setState(() => _vault.removeWhere((e) => e.id == id));
                setLocal(() {});
                _persistVault();
              },
            ),
          ),
        ),
      ),
    );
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
              const SizedBox(height: 10),
              ...kPalettes.map((p) {
                final active = p.id == widget.palette;
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  tileColor: active ? c.accentSoft : Colors.transparent,
                  leading: CircleAvatar(radius: 11, backgroundColor: p.seed),
                  title: Text(tr(widget.lang, p.labelKey), style: TextStyle(fontSize: 13.5, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: c.textPrimary)),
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
                      style: OutlinedButton.styleFrom(backgroundColor: widget.brightness == Brightness.light ? c.accentSoft : Colors.transparent),
                      icon: const Icon(Icons.light_mode_rounded, size: 17),
                      label: Text(tr(widget.lang, 'light')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () { widget.onBrightness(Brightness.dark); Navigator.pop(ctx); },
                      style: OutlinedButton.styleFrom(backgroundColor: widget.brightness == Brightness.dark ? c.accentSoft : Colors.transparent),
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
              ...kLanguages.map((l) => ListTile(
                    dense: true,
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
      BriefScreen(
        brief: _brief,
        lang: widget.lang,
        onChanged: _refreshPlans,
        onGenerate: _runSynthesis,
        onOpenCatalog: _openCatalogPage,
      ),
      BuilderScreen(
        key: ValueKey('builder_${_brief.width}_${_brief.length}_${_brief.floors}_${_brief.outerWallIn}_${_brief.plasterSideIn}'),
        brief: _brief,
        initialPlan: _activePlan,
        lang: widget.lang,
        isDark: isDark,
        onConvertToStudio: (customFloors) {
          setState(() {
            _brief.floors = customFloors.length;
            _variants = buildVariantsFromCustom(_brief, customFloors);
            _activeVariantIdx = 0;
            _tab = 2;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Converted to 2D Material, CAD, 3D & AI alternates!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
      ),
      StudioScreen(
        variants: _variants,
        activeVariantIdx: _activeVariantIdx,
        onVariantChanged: (i) => setState(() => _activeVariantIdx = i),
        onQuickTweak: _applyQuickTweak,
        lang: widget.lang,
        isDark: isDark,
        onSave: _saveCurrentPlan,
        onShare: _sharePlan,
        onEditInCreator: () => setState(() => _tab = 1),
      ),
      StructureScreen(plan: _activePlan, isDark: isDark),
      CostScreen(
        plan: _activePlan,
        brief: _brief,
        lang: widget.lang,
        onToggleExtras: (v) { _brief.includeExtras = v; _refreshPlans(); },
      ),
    ];

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/aavaas_logo.png', width: 34, height: 34, fit: BoxFit.cover),
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aavaas AI v4.1', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: c.textPrimary)),
                      Text(
                        'ARD Corp · ${_brief.width.toInt()}×${_brief.length.toInt()} ${_brief.facing} · ${_brief.finishedOuterWallIn.toStringAsFixed(1)}"W',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.6, color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(tooltip: '100 Plans Catalog', icon: Icon(Icons.auto_stories_outlined, size: 20, color: c.textSecondary), onPressed: _openCatalogPage),
              IconButton(tooltip: 'Scan Paper Sketch / JPG', icon: Icon(Icons.document_scanner_outlined, size: 20, color: c.accent), onPressed: _openSketchPage),
              IconButton(tooltip: 'Theme', icon: Icon(Icons.palette_outlined, size: 20, color: c.textSecondary), onPressed: _openThemeSheet),
              PopupMenuButton<String>(
                tooltip: 'More tools',
                icon: Icon(Icons.more_vert_rounded, size: 21, color: c.textSecondary),
                color: c.surface,
                onSelected: (v) {
                  if (v == 'vastu') _openVastuPage();
                  if (v == 'vault') _openVaultPage();
                  if (v == 'lang') _openLangSheet();
                  if (v == 'catalog') _openCatalogPage();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'vastu', child: Row(children: [Icon(Icons.explore_outlined, size: 18, color: c.accent), const SizedBox(width: 10), const Text('Vastu & AI Advisor')])),
                  PopupMenuItem(value: 'vault', child: Row(children: [Icon(Icons.bookmarks_outlined, size: 18, color: c.textSecondary), const SizedBox(width: 10), Text('Saved Plans (${_vault.length})')])),
                  PopupMenuItem(value: 'lang', child: Row(children: [Icon(Icons.translate_rounded, size: 18, color: c.textSecondary), const SizedBox(width: 10), const Text('Language')])),
                  PopupMenuItem(value: 'catalog', child: Row(children: [Icon(Icons.auto_stories_outlined, size: 18, color: c.textSecondary), const SizedBox(width: 10), const Text('100 Middle-Class Plans')])),
                ],
              ),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(key: ValueKey(_tab), child: screens[_tab]),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.edit_note_rounded), label: 'Brief'),
                NavigationDestination(icon: Icon(Icons.design_services_outlined), label: 'Create'),
                NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Studio'),
                NavigationDestination(icon: Icon(Icons.layers_outlined), label: 'Build'),
                NavigationDestination(icon: Icon(Icons.currency_rupee_rounded), label: 'Cost'),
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
      'Deducting exact brick + plaster wall thickness',
      'Generating 3 live 2D/3D floor layouts',
      'Enforcing ground-only parking & shop rules',
      'Computing foundation, bricks & 2026 BOQ',
    ];
    return Material(
      color: c.bg.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          width: 310,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: c.border)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset('assets/aavaas_logo.png', width: 64, height: 64, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              Text('Synthesizing live structure…', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: c.textPrimary)),
              Text('Aavaas AI v4.1 · ARD Corp', style: TextStyle(fontSize: 11.5, color: c.textMuted)),
              const SizedBox(height: 14),
              ...List.generate(labels.length, (i) {
                final done = _synthStep > i;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 17, color: done ? c.accent : c.textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text(labels[i], style: TextStyle(fontSize: 12.2, fontWeight: done ? FontWeight.w700 : FontWeight.w400, color: done ? c.textPrimary : c.textMuted))),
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
