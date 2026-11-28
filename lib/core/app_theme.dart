import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// MiniTube palette: Midnight Navy (major), Electric Purple (accent), White, Slate.
///
/// LIGHT mode : white background, NAVY = main color (buttons, text, selected),
///              purple = highlights (likes, progress, links).
/// DARK mode  : black background, NAVY = main surfaces (cards, bars, sheets),
///              purple = buttons / highlights (navy buttons would vanish on black).
class AppColors {
  // ---------- Palette ----------
  static const Color navy = Color(0xFF0B1120); // Midnight navy - MAJOR brand color
  static const Color navy2 = Color(0xFF131C31); // raised navy (inputs, chips, menus on black)
  static const Color navy3 = Color(0xFF1E2A44); // chips / inputs / menus on black
  static const Color navy4 = Color(0xFF2A3756); // borders / hover on black
  static const Color navyTint = Color(0xFFE6E9F2); // light navy tint (selected bg on white)
  static const Color purple = Color(0xFF7C3AED); // Electric purple - accent
  static const Color purpleLight = Color(0xFFA855F7); // gradient end
  static const Color purpleSoft = Color(0xFFA78BFA); // purple text readable on black
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate500 = Color(0xFF64748B); // muted text on white
  static const Color slate400 = Color(0xFF94A3B8); // muted text on black
  static const Color slate200 = Color(0xFFE2E8F0); // borders on white
  static const Color slate100 = Color(0xFFF1F5F9); // fields / chips on white

  // ---------- Names the whole app already uses (keep them) ----------
  static const Color accent = purple; // highlights: likes, progress bars, icons
  static const Color accent2 = purpleLight;
  static const Color bgDark = black;
  static const Color surfaceDark = navy;
  static const Color bgLight = white;
  static const Color cardLight = white;
  static const Color navySurface = navy2; // cards in dark mode
  static const Color navyRaised = navy3; // inputs / chips in dark mode

  /// Brand fill: solid midnight navy (logo, Create, send / upload buttons)
  static const gradient = LinearGradient(colors: [navy, navy]);

  /// Active / selected only: solid electric purple (selected chips, toggles)
  static const activeGradient = LinearGradient(colors: [purple, purple]);
}

extension Ctx on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bg => Theme.of(this).scaffoldBackgroundColor; // white / black
  Color get card => isDark ? AppColors.navy2 : AppColors.white;
  Color get fill => isDark ? AppColors.navy3 : AppColors.slate100; // chips, fields
  Color get ink => isDark ? AppColors.white : AppColors.navy; // main text
  Color get muted => isDark ? AppColors.slate400 : AppColors.slate500;

  /// The major color for this mode: navy on white, purple on black.
  Color get brand => isDark ? AppColors.purple : AppColors.navy;

  /// Purple text that stays readable in both modes.
  Color get accentText => isDark ? AppColors.purpleSoft : AppColors.purple;
}

class AppTheme {
  // getter => hot reload la um theme refresh aagum ("static final" la aagaadhu)
  static ThemeData get dark => _build(Brightness.dark);
  static ThemeData get light => _build(Brightness.light);

  static ThemeData _build(Brightness b) {
    final isDark = b == Brightness.dark;

    final bg = isDark ? AppColors.black : AppColors.white;
    final card = isDark ? AppColors.navy2 : AppColors.white;
    final fill = isDark ? AppColors.navy3 : AppColors.slate100;
    final ink = isDark ? AppColors.white : AppColors.navy;
    final muted = isDark ? AppColors.slate400 : AppColors.slate500;
    final line = isDark ? AppColors.navy4 : AppColors.slate200;
    final menuBg = isDark ? AppColors.navy3 : AppColors.white;

    // Main button / switch / cursor color
    final primary = isDark ? AppColors.purple : AppColors.navy;
    final link = isDark ? AppColors.purpleSoft : AppColors.purple;
    final container = isDark ? const Color(0xFF1E1B4B) : AppColors.navyTint;
    final onContainer = isDark ? const Color(0xFFDDD6FE) : AppColors.navy;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: b,
    ).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: container,
      onPrimaryContainer: onContainer,
      secondary: AppColors.purple,
      onSecondary: Colors.white,
      secondaryContainer: container,
      onSecondaryContainer: onContainer,
      tertiary: AppColors.purpleLight,
      surface: bg,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: bg,
      surfaceContainerLow: isDark ? AppColors.navy2 : const Color(0xFFF8FAFC),
      surfaceContainer: isDark ? AppColors.navy2 : AppColors.slate100,
      surfaceContainerHigh: isDark ? AppColors.navy3 : AppColors.white,
      surfaceContainerHighest: isDark ? AppColors.navy3 : AppColors.slate100,
      outline: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
      outlineVariant: line,
      error: const Color(0xFFEF4444),
    );

    final text = GoogleFonts.oswaldTextTheme(
      ThemeData(brightness: b).textTheme,
    ).apply(bodyColor: ink, displayColor: ink);

    RoundedRectangleBorder round(double r) =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      primaryColor: primary,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      cardColor: card,
      dividerColor: line,
      textTheme: text,
      iconTheme: IconThemeData(color: ink),

      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        // status bar icons: light on black, dark on white
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        iconTheme: IconThemeData(color: ink),
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          fontFamily: GoogleFonts.oswald().fontFamily,
          color: ink,
          letterSpacing: 0.5,
        ),
      ),

      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionHandleColor: primary,
        selectionColor: AppColors.purple.withValues(alpha: 0.25),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.purple,
      ),

      // ---------- Buttons ----------
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: round(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: round(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: link),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: scheme.outline),
          shape: round(16),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),

      // ---------- Surfaces ----------
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: round(16),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: round(24),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        modalBackgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: menuBg,
        surfaceTintColor: Colors.transparent,
        shape: round(14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.navy : AppColors.white,
        indicatorColor: container,
        surfaceTintColor: Colors.transparent,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: bg,
        indicatorColor: container,
        selectedIconTheme: IconThemeData(color: onContainer),
        unselectedIconTheme: IconThemeData(color: muted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.navy3 : AppColors.navy,
        contentTextStyle: TextStyle(
          color: Colors.white,
          fontFamily: GoogleFonts.oswald().fontFamily,
        ),
        shape: round(12),
      ),

      // ---------- Controls ----------
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.slate400,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? primary
              : (isDark ? AppColors.navy3 : AppColors.slate200),
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : Colors.transparent,
        ),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: muted, width: 1.5),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: muted),

        // normal / hover / focus / error ellaathukum ithu oru edathula
        // (screens la "border:" override panna koodaadhu)
        border: WidgetStateInputBorder.resolveWith((states) {
          BorderSide side = BorderSide.none;

          if (states.contains(WidgetState.error)) {
            side = BorderSide(
              color: scheme.error,
              width: states.contains(WidgetState.focused) ? 1.4 : 1,
            );
          } else if (states.contains(WidgetState.focused)) {
            side = BorderSide(color: primary, width: 1.4);
          } else if (states.contains(WidgetState.hovered)) {
            side = BorderSide(color: primary, width: 1.2);
          }

          return OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: side,
          );
        }),

        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          return TextStyle(
            color: states.contains(WidgetState.error) ? scheme.error : link,
          );
        }),

        prefixIconColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.error)) return scheme.error;
          if (states.contains(WidgetState.focused) ||
              states.contains(WidgetState.hovered)) {
            return primary;
          }
          return muted;
        }),
      ),

      dividerTheme: DividerThemeData(color: line, space: 1),
    );
  }
}