import 'package:flutter/material.dart';

class AppPalette {
  final String id;
  final String nameVi;
  final String nameEn;
  final Brightness brightness;
  final Color seed;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color accent;

  const AppPalette({
    required this.id,
    required this.nameVi,
    required this.nameEn,
    required this.brightness,
    required this.seed,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.accent,
  });

  bool get isDark => brightness == Brightness.dark;
}

class AppPalettes {
  static const forestDark = AppPalette(
    id: 'forest_dark',
    nameVi: 'Rừng nhiệt đới tối',
    nameEn: 'Tropical forest dark',
    brightness: Brightness.dark,
    seed: Color(0xFF2E7D32),
    background: Color(0xFF0F1411),
    surface: Color(0xFF121A15),
    surfaceAlt: Color(0xFF1E2822),
    accent: Color(0xFFD6A84F),
  );

  static const oceanDark = AppPalette(
    id: 'ocean_dark',
    nameVi: 'Biển đảo tối',
    nameEn: 'Island coast dark',
    brightness: Brightness.dark,
    seed: Color(0xFF1D9A8A),
    background: Color(0xFF0B1C1D),
    surface: Color(0xFF102526),
    surfaceAlt: Color(0xFF173334),
    accent: Color(0xFFE5C17C),
  );

  static const heritageDark = AppPalette(
    id: 'heritage_dark',
    nameVi: 'Di sản Hội An tối',
    nameEn: 'Hoi An heritage dark',
    brightness: Brightness.dark,
    seed: Color(0xFFC89332),
    background: Color(0xFF17120D),
    surface: Color(0xFF21190F),
    surfaceAlt: Color(0xFF302315),
    accent: Color(0xFFE4C878),
  );

  static const cityDark = AppPalette(
    id: 'city_dark',
    nameVi: 'Hoàng hôn đô thị tối',
    nameEn: 'City sunset dark',
    brightness: Brightness.dark,
    seed: Color(0xFFD95F59),
    background: Color(0xFF0E1418),
    surface: Color(0xFF151F25),
    surfaceAlt: Color(0xFF20313A),
    accent: Color(0xFFF0B27A),
  );

  static const forestLight = AppPalette(
    id: 'forest_light',
    nameVi: 'Rừng nhiệt đới sáng',
    nameEn: 'Tropical forest light',
    brightness: Brightness.light,
    seed: Color(0xFF2F7D46),
    background: Color(0xFFF5F8F1),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE9F1E7),
    accent: Color(0xFFB17912),
  );

  static const oceanLight = AppPalette(
    id: 'ocean_light',
    nameVi: 'Biển đảo sáng',
    nameEn: 'Island coast light',
    brightness: Brightness.light,
    seed: Color(0xFF087D87),
    background: Color(0xFFF0FAFA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFDFF2F1),
    accent: Color(0xFFC48724),
  );

  static const heritageLight = AppPalette(
    id: 'heritage_light',
    nameVi: 'Di sản Hội An sáng',
    nameEn: 'Hoi An heritage light',
    brightness: Brightness.light,
    seed: Color(0xFFC48624),
    background: Color(0xFFFFF7E8),
    surface: Color(0xFFFFFCF5),
    surfaceAlt: Color(0xFFF5E6C9),
    accent: Color(0xFF8D5720),
  );

  static const highlandLight = AppPalette(
    id: 'highland_light',
    nameVi: 'Cao nguyên sáng',
    nameEn: 'Highland light',
    brightness: Brightness.light,
    seed: Color(0xFF326657),
    background: Color(0xFFF4F7F2),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE6EEE8),
    accent: Color(0xFFB45C50),
  );

  static const all = [
    forestDark,
    oceanDark,
    heritageDark,
    cityDark,
    forestLight,
    oceanLight,
    heritageLight,
    highlandLight,
  ];

  static AppPalette byId(String id) =>
      all.firstWhere((palette) => palette.id == id, orElse: () => forestDark);
}

class AppTheme {
  static ThemeData dark(AppPalette palette) => build(palette);

  static ThemeData build(AppPalette palette) {
    final isDark = palette.isDark;
    final onSurface = isDark ? Colors.white : const Color(0xFF18211D);
    final onSurfaceMuted = isDark
        ? Colors.white.withOpacity(0.64)
        : const Color(0xFF4F5F57);
    final outline = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.black.withOpacity(0.10);
    final selectedSurface = isDark
        ? palette.seed.withOpacity(0.16)
        : palette.seed.withOpacity(0.12);

    final scheme =
        ColorScheme.fromSeed(
          seedColor: palette.seed,
          brightness: palette.brightness,
        ).copyWith(
          primary: palette.seed,
          secondary: palette.accent,
          surface: palette.surface,
          background: palette.background,
          onSurface: onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.surface,
        foregroundColor: onSurface,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: palette.seed.withOpacity(isDark ? 0.95 : 0.18),
        labelTextStyle: MaterialStateProperty.resolveWith((states) {
          final selected = states.contains(MaterialState.selected);
          return TextStyle(
            color: selected ? palette.seed : onSurfaceMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          );
        }),
        iconTheme: MaterialStateProperty.resolveWith((states) {
          final selected = states.contains(MaterialState.selected);
          return IconThemeData(
            color: selected
                ? (isDark ? Colors.white : palette.seed)
                : onSurfaceMuted,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: palette.surfaceAlt,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceAlt,
        selectedColor: palette.seed,
        checkmarkColor: Colors.white,
        labelStyle: TextStyle(color: onSurface),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        side: BorderSide(color: outline),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.seed,
          foregroundColor: Colors.white,
        ),
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(color: onSurface, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: onSurface, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: onSurface.withOpacity(0.82)),
        bodyMedium: TextStyle(color: onSurfaceMuted),
      ),
      extensions: [
        AppThemeColors(
          background: palette.background,
          surface: palette.surface,
          surfaceAlt: palette.surfaceAlt,
          accent: palette.accent,
          onSurface: onSurface,
          onSurfaceMuted: onSurfaceMuted,
          outline: outline,
          selectedSurface: selectedSurface,
        ),
      ],
    );
  }
}

class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color accent;
  final Color onSurface;
  final Color onSurfaceMuted;
  final Color outline;
  final Color selectedSurface;

  const AppThemeColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.accent,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.outline,
    required this.selectedSurface,
  });

  @override
  AppThemeColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? accent,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? outline,
    Color? selectedSurface,
  }) {
    return AppThemeColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      accent: accent ?? this.accent,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      outline: outline ?? this.outline,
      selectedSurface: selectedSurface ?? this.selectedSurface,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      selectedSurface: Color.lerp(selectedSurface, other.selectedSurface, t)!,
    );
  }
}
