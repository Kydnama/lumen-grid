import 'package:material_ui/material_ui.dart';
import '../models/grid_types.dart';

class AppTheme {
  static const Color bgDeep = Color(0xFF0A0E1A);
  static const Color bgSurface = Color(0xFF121829);
  static const Color bgCard = Color(0xFF19223A);
  static const Color boardFrame = Color(0xFF151D32);
  static const Color tileEmpty = Color(0xFF1D2742);
  static const Color tileEmptyBorder = Color(0xFF2B395E);
  static const Color tileWall = Color(0xFF0F1424);
  static const Color tileWallBevel = Color(0xFF2C3A5C);
  static const Color tileVoid = Color(0xFF0B101E);

  static const Color textPrimary = Color(0xFFF3F6FF);
  static const Color textSecondary = Color(0xFF98A7C8);
  static const Color textMuted = Color(0xFF607096);

  static const Color gold = Color(0xFFFFC857);
  static const Color goldGlow = Color(0xFFFFAA2B);
  static const Color cyan = Color(0xFF38E8FF);
  static const Color cyanGlow = Color(0xFF00B8E6);
  static const Color magenta = Color(0xFFFF4DA6);
  static const Color magentaGlow = Color(0xFFE01E79);
  static const Color emerald = Color(0xFF3EE59B);

  static Color beamColor(BeamColor color) {
    switch (color) {
      case BeamColor.gold:
        return gold;
      case BeamColor.cyan:
        return cyan;
      case BeamColor.magenta:
        return magenta;
    }
  }

  static Color beamGlowColor(BeamColor color) {
    switch (color) {
      case BeamColor.gold:
        return goldGlow;
      case BeamColor.cyan:
        return cyanGlow;
      case BeamColor.magenta:
        return magentaGlow;
    }
  }

  static Color portalColor(int pairId) {
    switch (pairId % 3) {
      case 0:
        return const Color(0xFFA970FF);
      case 1:
        return const Color(0xFF3EE59B);
      default:
        return const Color(0xFFFF8A5B);
    }
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: cyan,
        tertiary: magenta,
        surface: bgSurface,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: textPrimary,
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: tileEmptyBorder, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: bgCard,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
