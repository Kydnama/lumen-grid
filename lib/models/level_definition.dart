import 'grid_types.dart';
import 'piece.dart';

class SolutionPlacement {
  final String pieceId;
  final CellCoord coord;
  final MirrorOrientation orientation;

  const SolutionPlacement({
    required this.pieceId,
    required this.coord,
    this.orientation = MirrorOrientation.slash,
  });
}

class LevelDefinition {
  final int id;
  final int chapter;
  final String title;
  final String? tip;
  final int rows;
  final int cols;
  final int parMoves;
  final Set<CellCoord> walls;
  /// Cells where beams pass freely, but pieces cannot be placed.
  final Set<CellCoord> voids;
  final List<EmitterDef> emitters;
  final List<TargetDef> targets;
  final List<PortalDef> portals;
  final List<OpticalPiece> initialPieces;
  final List<SolutionPlacement> solution;

  const LevelDefinition({
    required this.id,
    required this.chapter,
    required this.title,
    this.tip,
    required this.rows,
    required this.cols,
    required this.parMoves,
    this.walls = const {},
    this.voids = const {},
    required this.emitters,
    required this.targets,
    this.portals = const [],
    required this.initialPieces,
    required this.solution,
  });

  bool inBounds(CellCoord c) =>
      c.row >= 0 && c.row < rows && c.col >= 0 && c.col < cols;

  bool isStaticBlockedForPlacement(CellCoord c) {
    if (!inBounds(c)) return true;
    if (walls.contains(c) || voids.contains(c)) return true;
    if (emitters.any((e) => e.coord == c)) return true;
    if (targets.any((t) => t.coord == c)) return true;
    if (portals.any((p) => p.a == c || p.b == c)) return true;
    return false;
  }

  /// Applies [solution] onto [initialPieces] to produce a verified solved board.
  List<OpticalPiece> buildSolvedPieces() {
    final map = {for (final s in solution) s.pieceId: s};
    return initialPieces.map((p) {
      final sol = map[p.id];
      if (sol == null) return p;
      return p.copyWith(coord: sol.coord, orientation: sol.orientation);
    }).toList();
  }
}

class ChapterInfo {
  final int id;
  final String title;
  final String subtitle;
  final BeamColor accent;

  const ChapterInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.accent,
  });
}
