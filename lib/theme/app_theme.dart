import 'package:material_ui/material_ui.dart';
import '../models/grid_types.dart';

enum BoardThemeId {
  obsidian,
  cyberpunk,
  emeraldTemple,
  solarLab,
  deepSpace;

  static BoardThemeId fromName(String? raw) {
    return BoardThemeId.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => BoardThemeId.obsidian,
    );
  }
}

class OpticalPalette {
  final BoardThemeId id;
  final String nameRu;
  final String subtitleRu;
  final int requiredStars;
  final Color bgDeep;
  final Color bgSurface;
  final Color bgCard;
  final Color boardFrame;
  final Color tileEmpty;
  final Color tileEmptyBorder;
  final Color tileWall;
  final Color tileWallBevel;
  final Color tileVoid;
  final Color gold;
  final Color goldGlow;
  final Color cyan;
  final Color cyanGlow;
  final Color magenta;
  final Color magentaGlow;
  final Color emerald;

  const OpticalPalette({
    required this.id,
    required this.nameRu,
    required this.subtitleRu,
    required this.requiredStars,
    required this.bgDeep,
    required this.bgSurface,
    required this.bgCard,
    required this.boardFrame,
    required this.tileEmpty,
    required this.tileEmptyBorder,
    required this.tileWall,
    required this.tileWallBevel,
    required this.tileVoid,
    required this.gold,
    required this.goldGlow,
    required this.cyan,
    required this.cyanGlow,
    required this.magenta,
    required this.magentaGlow,
    required this.emerald,
  });
}

const List<OpticalPalette> kOpticalPalettes = [
  OpticalPalette(
    id: BoardThemeId.obsidian,
    nameRu: 'Обсидиан',
    subtitleRu: 'Классическая ночная лаборатория',
    requiredStars: 0,
    bgDeep: Color(0xFF0A0E1A),
    bgSurface: Color(0xFF121829),
    bgCard: Color(0xFF19223A),
    boardFrame: Color(0xFF151D32),
    tileEmpty: Color(0xFF1D2742),
    tileEmptyBorder: Color(0xFF2B395E),
    tileWall: Color(0xFF0F1424),
    tileWallBevel: Color(0xFF2C3A5C),
    tileVoid: Color(0xFF0B101E),
    gold: Color(0xFFFFC857),
    goldGlow: Color(0xFFFFAA2B),
    cyan: Color(0xFF38E8FF),
    cyanGlow: Color(0xFF00B8E6),
    magenta: Color(0xFFFF4DA6),
    magentaGlow: Color(0xFFE01E79),
    emerald: Color(0xFF3EE59B),
  ),
  OpticalPalette(
    id: BoardThemeId.cyberpunk,
    nameRu: 'Киберпанк',
    subtitleRu: 'Неоновый мегаполис и плазма',
    requiredStars: 12,
    bgDeep: Color(0xFF0D071A),
    bgSurface: Color(0xFF170D2C),
    bgCard: Color(0xFF22143E),
    boardFrame: Color(0xFF1B1033),
    tileEmpty: Color(0xFF28194A),
    tileEmptyBorder: Color(0xFF472B80),
    tileWall: Color(0xFF120924),
    tileWallBevel: Color(0xFF563399),
    tileVoid: Color(0xFF0C0618),
    gold: Color(0xFFF9F871),
    goldGlow: Color(0xFFE0DE26),
    cyan: Color(0xFF00F5D4),
    cyanGlow: Color(0xFF00C2A8),
    magenta: Color(0xFFFF2A85),
    magentaGlow: Color(0xFFD90368),
    emerald: Color(0xFF72FF68),
  ),
  OpticalPalette(
    id: BoardThemeId.emeraldTemple,
    nameRu: 'Изумрудный Храм',
    subtitleRu: 'Нефритовые плиты и древнее золото',
    requiredStars: 25,
    bgDeep: Color(0xFF071614),
    bgSurface: Color(0xFF0E2421),
    bgCard: Color(0xFF14332E),
    boardFrame: Color(0xFF102A26),
    tileEmpty: Color(0xFF193E38),
    tileEmptyBorder: Color(0xFF2A5E55),
    tileWall: Color(0xFF0B1D1A),
    tileWallBevel: Color(0xFF337066),
    tileVoid: Color(0xFF071412),
    gold: Color(0xFFFFD166),
    goldGlow: Color(0xFFF4A261),
    cyan: Color(0xFF4CE0B3),
    cyanGlow: Color(0xFF2AB78D),
    magenta: Color(0xFFFF6B8B),
    magentaGlow: Color(0xFFE63960),
    emerald: Color(0xFF57FF9A),
  ),
  OpticalPalette(
    id: BoardThemeId.solarLab,
    nameRu: 'Солнечный Цех',
    subtitleRu: 'Тёплый графит, медь и янтарный свет',
    requiredStars: 45,
    bgDeep: Color(0xFF16100C),
    bgSurface: Color(0xFF231913),
    bgCard: Color(0xFF30231B),
    boardFrame: Color(0xFF271C15),
    tileEmpty: Color(0xFF3A2A20),
    tileEmptyBorder: Color(0xFF5C4334),
    tileWall: Color(0xFF1B130F),
    tileWallBevel: Color(0xFF6E503E),
    tileVoid: Color(0xFF130D0A),
    gold: Color(0xFFFFB703),
    goldGlow: Color(0xFFFB8500),
    cyan: Color(0xFF48CAE4),
    cyanGlow: Color(0xFF0096C7),
    magenta: Color(0xFFFF595E),
    magentaGlow: Color(0xFFD62828),
    emerald: Color(0xFF8AC926),
  ),
  OpticalPalette(
    id: BoardThemeId.deepSpace,
    nameRu: 'Глубокий Космос',
    subtitleRu: 'Ультра-чёрная туманность и звёздные лучи',
    requiredStars: 70,
    bgDeep: Color(0xFF05070F),
    bgSurface: Color(0xFF0B1020),
    bgCard: Color(0xFF121A32),
    boardFrame: Color(0xFF0E1529),
    tileEmpty: Color(0xFF17213E),
    tileEmptyBorder: Color(0xFF2A3B6E),
    tileWall: Color(0xFF080C18),
    tileWallBevel: Color(0xFF344985),
    tileVoid: Color(0xFF04060D),
    gold: Color(0xFFFFE082),
    goldGlow: Color(0xFFFFB300),
    cyan: Color(0xFF64DFDF),
    cyanGlow: Color(0xFF48BFE3),
    magenta: Color(0xFFC77DFF),
    magentaGlow: Color(0xFF9D4EDD),
    emerald: Color(0xFF56CFE1),
  ),
];

class AppTheme {
  static OpticalPalette _active = kOpticalPalettes.first;

  static OpticalPalette get activePalette => _active;

  static OpticalPalette paletteById(BoardThemeId id) {
    return kOpticalPalettes.firstWhere(
      (p) => p.id == id,
      orElse: () => kOpticalPalettes.first,
    );
  }

  static void setPalette(BoardThemeId id) {
    _active = paletteById(id);
  }

  static Color get bgDeep => _active.bgDeep;
  static Color get bgSurface => _active.bgSurface;
  static Color get bgCard => _active.bgCard;
  static Color get boardFrame => _active.boardFrame;
  static Color get tileEmpty => _active.tileEmpty;
  static Color get tileEmptyBorder => _active.tileEmptyBorder;
  static Color get tileWall => _active.tileWall;
  static Color get tileWallBevel => _active.tileWallBevel;
  static Color get tileVoid => _active.tileVoid;

  static const Color textPrimary = Color(0xFFF3F6FF);
  static const Color textSecondary = Color(0xFF98A7C8);
  static const Color textMuted = Color(0xFF607096);

  static Color get gold => _active.gold;
  static Color get goldGlow => _active.goldGlow;
  static Color get cyan => _active.cyan;
  static Color get cyanGlow => _active.cyanGlow;
  static Color get magenta => _active.magenta;
  static Color get magentaGlow => _active.magentaGlow;
  static Color get emerald => _active.emerald;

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
        return emerald;
      default:
        return const Color(0xFFFF8A5B);
    }
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      colorScheme: ColorScheme.dark(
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
          side: BorderSide(color: tileEmptyBorder, width: 1),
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
