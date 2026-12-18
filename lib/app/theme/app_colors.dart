import 'package:flutter/material.dart';

/// Three calm reading & daily themes from the blueprint.
enum TarteelThemePreset {
  warmCream('نهاري دافئ', 'مريح للعين في الإضاءة اليومية'),
  deepOled('السكينة الفجرية', 'أزرق ليلي هادئ مع وهج ذهبي دافئ'),
  emeraldNight('أخضر زمردي', 'أخضر ليلي خاشع بلمسة ذهبية'),
  sepiaPaper('ورقي للمصحف', 'لون الورق الطبيعي للقراءة الطويلة');

  final String labelAr;
  final String descriptionAr;
  const TarteelThemePreset(this.labelAr, this.descriptionAr);
}

/// Strict 8-point grid spacing & corner radii (Mobile App UI/UX Design system).
class AppSpacing {
  const AppSpacing._();

  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
  static const double s64 = 64;

  static const double cardRadius = 24;
  static const double innerRadius = 16;
  static const double pillRadius = 999;
}

/// Semantic color tokens following the 60 / 30 / 10 visual rule.
@immutable
class TarteelPalette extends ThemeExtension<TarteelPalette> {
  final TarteelThemePreset preset;
  final bool isDark;

  // 60% Neutral base
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;

  // 30% Complementary structure & text hierarchy
  final Color textPrimary;
  final Color textBody;
  final Color textSecondary;
  final Color borderSubtle;

  // 10% Brand / spiritual accents
  final Color accent;
  final Color accentSoft;
  final Color onAccent;
  final Color gold;
  final Color goldSoft;

  // Soft background-tinted shadow
  final Color shadowColor;

  // Calm optional Tajweed highlight colors
  final Color tajweedGhunnah;
  final Color tajweedQalqalah;
  final Color tajweedMadd;
  final Color tajweedIkhfaa;

  const TarteelPalette({
    required this.preset,
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.textPrimary,
    required this.textBody,
    required this.textSecondary,
    required this.borderSubtle,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.gold,
    required this.goldSoft,
    required this.shadowColor,
    required this.tajweedGhunnah,
    required this.tajweedQalqalah,
    required this.tajweedMadd,
    required this.tajweedIkhfaa,
  });

  static const TarteelPalette warmCream = TarteelPalette(
    preset: TarteelThemePreset.warmCream,
    isDark: false,
    background: Color(0xFFF6F1E7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFEFE8DA),
    surfaceSubtle: Color(0xFFEBE3D3),
    textPrimary: Color(0xFF112520),
    textBody: Color(0xFF263B36),
    textSecondary: Color(0xFF566B65),
    borderSubtle: Color(0x0D112520),
    accent: Color(0xFF9E7036),
    accentSoft: Color(0x189E7036),
    onAccent: Color(0xFFFFFCF7),
    gold: Color(0xFF9E7036),
    goldSoft: Color(0x18B88B52),
    shadowColor: Color(0x0D382613),
    tajweedGhunnah: Color(0xFF1E754F),
    tajweedQalqalah: Color(0xFF205E96),
    tajweedMadd: Color(0xFFA33E37),
    tajweedIkhfaa: Color(0xFF875E1D),
  );

  static const TarteelPalette deepOled = TarteelPalette(
    preset: TarteelThemePreset.deepOled,
    isDark: true,
    background: Color(0xFF141C2B),
    surface: Color(0xFF1C2638),
    surfaceElevated: Color(0xFF233046),
    surfaceSubtle: Color(0xFF182233),
    textPrimary: Color(0xFFF6F1E7),
    textBody: Color(0xFFD5DCE6),
    textSecondary: Color(0xFF97A4B8),
    borderSubtle: Color(0x1EFFFFFF),
    accent: Color(0xFFD6B17A),
    accentSoft: Color(0x22D6B17A),
    onAccent: Color(0xFF141C2B),
    gold: Color(0xFFD6B17A),
    goldSoft: Color(0x22D6B17A),
    shadowColor: Color(0x28070B14),
    tajweedGhunnah: Color(0xFF66C79A),
    tajweedQalqalah: Color(0xFF6BB2F0),
    tajweedMadd: Color(0xFFE8877E),
    tajweedIkhfaa: Color(0xFFE0B465),
  );

  static const TarteelPalette emeraldNight = TarteelPalette(
    preset: TarteelThemePreset.emeraldNight,
    isDark: true,
    background: Color(0xFF081713),
    surface: Color(0xFF0F241F),
    surfaceElevated: Color(0xFF16322B),
    surfaceSubtle: Color(0xFF112923),
    textPrimary: Color(0xFFF5F0E6),
    textBody: Color(0xFFD5E0DC),
    textSecondary: Color(0xFF8CA39B),
    borderSubtle: Color(0x1CF5F0E6),
    accent: Color(0xFF7FA898),
    accentSoft: Color(0x1F7FA898),
    onAccent: Color(0xFF081512),
    gold: Color(0xFFD6B17A),
    goldSoft: Color(0x22D6B17A),
    shadowColor: Color(0x2A000000),
    tajweedGhunnah: Color(0xFF66C79A),
    tajweedQalqalah: Color(0xFF6BB2F0),
    tajweedMadd: Color(0xFFE8877E),
    tajweedIkhfaa: Color(0xFFE0B465),
  );

  static const TarteelPalette sepiaPaper = TarteelPalette(
    preset: TarteelThemePreset.sepiaPaper,
    isDark: false,
    background: Color(0xFFEFE2CA),
    surface: Color(0xFFFAF2E2),
    surfaceElevated: Color(0xFFE6D5B7),
    surfaceSubtle: Color(0xFFE8D8BC),
    textPrimary: Color(0xFF261A10),
    textBody: Color(0xFF3C2B1C),
    textSecondary: Color(0xFF6B5541),
    borderSubtle: Color(0x0F261A10),
    accent: Color(0xFF8C5A26),
    accentSoft: Color(0x188C5A26),
    onAccent: Color(0xFFFFFCF7),
    gold: Color(0xFF8C5A26),
    goldSoft: Color(0x18A6733A),
    shadowColor: Color(0x0D382613),
    tajweedGhunnah: Color(0xFF1F6E4A),
    tajweedQalqalah: Color(0xFF215B8C),
    tajweedMadd: Color(0xFF9C3B34),
    tajweedIkhfaa: Color(0xFF825818),
  );

  static TarteelPalette fromPreset(TarteelThemePreset preset) {
    switch (preset) {
      case TarteelThemePreset.warmCream:
        return warmCream;
      case TarteelThemePreset.deepOled:
        return deepOled;
      case TarteelThemePreset.emeraldNight:
        return emeraldNight;
      case TarteelThemePreset.sepiaPaper:
        return sepiaPaper;
    }
  }

  @override
  TarteelPalette copyWith({
    TarteelThemePreset? preset,
    bool? isDark,
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? textPrimary,
    Color? textBody,
    Color? textSecondary,
    Color? borderSubtle,
    Color? accent,
    Color? accentSoft,
    Color? onAccent,
    Color? gold,
    Color? goldSoft,
    Color? shadowColor,
    Color? tajweedGhunnah,
    Color? tajweedQalqalah,
    Color? tajweedMadd,
    Color? tajweedIkhfaa,
  }) {
    return TarteelPalette(
      preset: preset ?? this.preset,
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      textPrimary: textPrimary ?? this.textPrimary,
      textBody: textBody ?? this.textBody,
      textSecondary: textSecondary ?? this.textSecondary,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      shadowColor: shadowColor ?? this.shadowColor,
      tajweedGhunnah: tajweedGhunnah ?? this.tajweedGhunnah,
      tajweedQalqalah: tajweedQalqalah ?? this.tajweedQalqalah,
      tajweedMadd: tajweedMadd ?? this.tajweedMadd,
      tajweedIkhfaa: tajweedIkhfaa ?? this.tajweedIkhfaa,
    );
  }

  @override
  TarteelPalette lerp(ThemeExtension<TarteelPalette>? other, double t) {
    if (other is! TarteelPalette) return this;
    return TarteelPalette(
      preset: t < 0.5 ? preset : other.preset,
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      tajweedGhunnah: Color.lerp(tajweedGhunnah, other.tajweedGhunnah, t)!,
      tajweedQalqalah: Color.lerp(tajweedQalqalah, other.tajweedQalqalah, t)!,
      tajweedMadd: Color.lerp(tajweedMadd, other.tajweedMadd, t)!,
      tajweedIkhfaa: Color.lerp(tajweedIkhfaa, other.tajweedIkhfaa, t)!,
    );
  }
}

extension TarteelThemeContext on BuildContext {
  TarteelPalette get colors =>
      Theme.of(this).extension<TarteelPalette>() ?? TarteelPalette.warmCream;
}
