import 'package:flutter/material.dart';

enum AppPaletteId { emerald, porcelain, terracotta, sapphire, champagne }

class PaletteSpec {
  const PaletteSpec({
    required this.id,
    required this.labelKey,
    required this.seed,
    required this.lightBg,
    required this.lightSurface,
    required this.lightSubtle,
    required this.lightBorder,
    required this.darkBg,
    required this.darkSurface,
    required this.darkSubtle,
    required this.darkBorder,
    required this.lightAccent,
    required this.darkAccent,
    required this.lightAccentSoft,
    required this.darkAccentSoft,
    required this.lightAccent2,
    required this.darkAccent2,
  });

  final AppPaletteId id;
  final String labelKey;
  final Color seed;
  final Color lightBg;
  final Color lightSurface;
  final Color lightSubtle;
  final Color lightBorder;
  final Color darkBg;
  final Color darkSurface;
  final Color darkSubtle;
  final Color darkBorder;
  final Color lightAccent;
  final Color darkAccent;
  final Color lightAccentSoft;
  final Color darkAccentSoft;
  final Color lightAccent2;
  final Color darkAccent2;
}

class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.subtle,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.accent2,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.blueprintBg,
    required this.blueprintGrid,
    required this.blueprintWall,
    required this.good,
    required this.goodSoft,
    required this.warn,
    required this.warnSoft,
    required this.risk,
    required this.riskSoft,
  });

  final Color bg;
  final Color surface;
  final Color subtle;
  final Color border;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color accent2;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color blueprintBg;
  final Color blueprintGrid;
  final Color blueprintWall;
  final Color good;
  final Color goodSoft;
  final Color warn;
  final Color warnSoft;
  final Color risk;
  final Color riskSoft;

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? subtle,
    Color? border,
    Color? accent,
    Color? accentSoft,
    Color? accentInk,
    Color? accent2,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? blueprintBg,
    Color? blueprintGrid,
    Color? blueprintWall,
    Color? good,
    Color? goodSoft,
    Color? warn,
    Color? warnSoft,
    Color? risk,
    Color? riskSoft,
  }) =>
      AppColors(
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        subtle: subtle ?? this.subtle,
        border: border ?? this.border,
        accent: accent ?? this.accent,
        accentSoft: accentSoft ?? this.accentSoft,
        accentInk: accentInk ?? this.accentInk,
        accent2: accent2 ?? this.accent2,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        textMuted: textMuted ?? this.textMuted,
        blueprintBg: blueprintBg ?? this.blueprintBg,
        blueprintGrid: blueprintGrid ?? this.blueprintGrid,
        blueprintWall: blueprintWall ?? this.blueprintWall,
        good: good ?? this.good,
        goodSoft: goodSoft ?? this.goodSoft,
        warn: warn ?? this.warn,
        warnSoft: warnSoft ?? this.warnSoft,
        risk: risk ?? this.risk,
        riskSoft: riskSoft ?? this.riskSoft,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accent2: Color.lerp(accent2, other.accent2, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      blueprintBg: Color.lerp(blueprintBg, other.blueprintBg, t)!,
      blueprintGrid: Color.lerp(blueprintGrid, other.blueprintGrid, t)!,
      blueprintWall: Color.lerp(blueprintWall, other.blueprintWall, t)!,
      good: Color.lerp(good, other.good, t)!,
      goodSoft: Color.lerp(goodSoft, other.goodSoft, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnSoft: Color.lerp(warnSoft, other.warnSoft, t)!,
      risk: Color.lerp(risk, other.risk, t)!,
      riskSoft: Color.lerp(riskSoft, other.riskSoft, t)!,
    );
  }
}

const List<PaletteSpec> kPalettes = [
  PaletteSpec(
    id: AppPaletteId.emerald,
    labelKey: 'themeEmerald',
    seed: Color(0xFF0F6E5B),
    lightBg: Color(0xFFF6F8F7),
    lightSurface: Color(0xFFFFFFFF),
    lightSubtle: Color(0xFFECF1EF),
    lightBorder: Color(0xFFDEE6E3),
    darkBg: Color(0xFF0E1514),
    darkSurface: Color(0xFF172220),
    darkSubtle: Color(0xFF1E2B29),
    darkBorder: Color(0xFF283835),
    lightAccent: Color(0xFF0F6E5B),
    darkAccent: Color(0xFF45C6A2),
    lightAccentSoft: Color(0xFFE0F2EC),
    darkAccentSoft: Color(0x2845C6A2),
    lightAccent2: Color(0xFF349E82),
    darkAccent2: Color(0xFF7CD9BF),
  ),
  PaletteSpec(
    id: AppPaletteId.porcelain,
    labelKey: 'themePorcelain',
    seed: Color(0xFF1E242E),
    lightBg: Color(0xFFF5F6F8),
    lightSurface: Color(0xFFFFFFFF),
    lightSubtle: Color(0xFFECEEF2),
    lightBorder: Color(0xFFDDE1E7),
    darkBg: Color(0xFF101216),
    darkSurface: Color(0xFF1A1D22),
    darkSubtle: Color(0xFF22262D),
    darkBorder: Color(0xFF2E333C),
    lightAccent: Color(0xFF1C222D),
    darkAccent: Color(0xFFEFEFEF),
    lightAccentSoft: Color(0xFFE6E8ED),
    darkAccentSoft: Color(0x24FFFFFF),
    lightAccent2: Color(0xFF5E697A),
    darkAccent2: Color(0xFF9EA8B8),
  ),
  PaletteSpec(
    id: AppPaletteId.terracotta,
    labelKey: 'themeTerracotta',
    seed: Color(0xFFA94D2B),
    lightBg: Color(0xFFF9F6F2),
    lightSurface: Color(0xFFFFFDFB),
    lightSubtle: Color(0xFFF1EAE2),
    lightBorder: Color(0xFFE4DBD0),
    darkBg: Color(0xFF16110E),
    darkSurface: Color(0xFF221B17),
    darkSubtle: Color(0xFF2B221D),
    darkBorder: Color(0xFF3A2E27),
    lightAccent: Color(0xFFA94D2B),
    darkAccent: Color(0xFFE08866),
    lightAccentSoft: Color(0xFFF6E4DC),
    darkAccentSoft: Color(0x28E08866),
    lightAccent2: Color(0xFFB57C47),
    darkAccent2: Color(0xFFD6A87A),
  ),
  PaletteSpec(
    id: AppPaletteId.sapphire,
    labelKey: 'themeSapphire',
    seed: Color(0xFF1951A2),
    lightBg: Color(0xFFF5F8FC),
    lightSurface: Color(0xFFFFFFFF),
    lightSubtle: Color(0xFFEAF0F7),
    lightBorder: Color(0xFFD9E3EE),
    darkBg: Color(0xFF0E131B),
    darkSurface: Color(0xFF171E29),
    darkSubtle: Color(0xFF1F2836),
    darkBorder: Color(0xFF2B3749),
    lightAccent: Color(0xFF1951A2),
    darkAccent: Color(0xFF63A1F0),
    lightAccentSoft: Color(0xFFE0ECFA),
    darkAccentSoft: Color(0x2863A1F0),
    lightAccent2: Color(0xFF3278B8),
    darkAccent2: Color(0xFF8EC2F0),
  ),
  PaletteSpec(
    id: AppPaletteId.champagne,
    labelKey: 'themeChampagne',
    seed: Color(0xFF8F6B28),
    lightBg: Color(0xFFF8F6F2),
    lightSurface: Color(0xFFFFFEFB),
    lightSubtle: Color(0xFFEFECE4),
    lightBorder: Color(0xFFE2DDD1),
    darkBg: Color(0xFF0E1117),
    darkSurface: Color(0xFF181C24),
    darkSubtle: Color(0xFF20252F),
    darkBorder: Color(0xFF2C3240),
    lightAccent: Color(0xFF8F6B28),
    darkAccent: Color(0xFFDFB968),
    lightAccentSoft: Color(0xFFF2E9D5),
    darkAccentSoft: Color(0x28DFB968),
    lightAccent2: Color(0xFFB3914B),
    darkAccent2: Color(0xFFC9A660),
  ),
];

ThemeData buildAavaasTheme(AppPaletteId id, Brightness brightness) {
  final spec = kPalettes.firstWhere((p) => p.id == id);
  final isDark = brightness == Brightness.dark;
  final accent = isDark ? spec.darkAccent : spec.lightAccent;
  final accentInk = isDark
      ? (id == AppPaletteId.porcelain
          ? const Color(0xFF111318)
          : const Color(0xFF0B1412))
      : Colors.white;

  final ext = AppColors(
    bg: isDark ? spec.darkBg : spec.lightBg,
    surface: isDark ? spec.darkSurface : spec.lightSurface,
    subtle: isDark ? spec.darkSubtle : spec.lightSubtle,
    border: isDark ? spec.darkBorder : spec.lightBorder,
    accent: accent,
    accentSoft: isDark ? spec.darkAccentSoft : spec.lightAccentSoft,
    accentInk: accentInk,
    accent2: isDark ? spec.darkAccent2 : spec.lightAccent2,
    textPrimary: isDark ? const Color(0xFFECF1EF) : const Color(0xFF15201E),
    textSecondary: isDark ? const Color(0xFFA8B5B2) : const Color(0xFF536360),
    textMuted: isDark ? const Color(0xFF7B8B88) : const Color(0xFF7B8B87),
    blueprintBg: isDark ? spec.darkBg : const Color(0xFFFCFDFF),
    blueprintGrid: isDark
        ? Colors.white.withValues(alpha: 0.05)
        : accent.withValues(alpha: 0.07),
    blueprintWall: isDark ? const Color(0xFFE2EBE8) : const Color(0xFF1B272A),
    good: const Color(0xFF1F9D6B),
    goodSoft: isDark ? const Color(0x2B1F9D6B) : const Color(0xFFE2F5EC),
    warn: const Color(0xFFC77D16),
    warnSoft: isDark ? const Color(0x2BC77D16) : const Color(0xFFFBF0DE),
    risk: const Color(0xFFC93C2D),
    riskSoft: isDark ? const Color(0x2BC93C2D) : const Color(0xFFFCE6E4),
  );

  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
    primary: accent,
    onPrimary: accentInk,
    surface: ext.surface,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ext.bg,
    fontFamily: 'sans-serif',
    extensions: [ext],
    appBarTheme: AppBarTheme(
      backgroundColor: ext.surface,
      foregroundColor: ext.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: ext.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: ext.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: ext.border, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(color: ext.border, thickness: 1, space: 1),
    sliderTheme: SliderThemeData(
      activeTrackColor: ext.accent,
      inactiveTrackColor: isDark ? Colors.white.withValues(alpha: 0.20) : Colors.black.withValues(alpha: 0.12),
      thumbColor: ext.accent,
      overlayColor: ext.accentSoft,
      trackHeight: 5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ext.surface,
      indicatorColor: ext.accentSoft,
      elevation: 0,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? ext.accent : ext.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final active = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: active ? ext.accent : ext.textMuted,
        );
      }),
    ),
  );
}
