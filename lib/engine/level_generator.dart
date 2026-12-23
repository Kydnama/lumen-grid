import 'dart:math' as math;
import '../data/levels.dart';
import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';
import 'ray_tracer.dart';

enum EndlessDifficulty {
  easy,
  medium,
  hard;

  String get labelRu {
    switch (this) {
      case EndlessDifficulty.easy:
        return 'Лёгкий';
      case EndlessDifficulty.medium:
        return 'Средний';
      case EndlessDifficulty.hard:
        return 'Сложный';
    }
  }

  int get gridSize {
    switch (this) {
      case EndlessDifficulty.easy:
        return 5;
      case EndlessDifficulty.medium:
        return 6;
      case EndlessDifficulty.hard:
        return 7;
    }
  }

  BeamColor get accent {
    switch (this) {
      case EndlessDifficulty.easy:
        return BeamColor.gold;
      case EndlessDifficulty.medium:
        return BeamColor.cyan;
      case EndlessDifficulty.hard:
        return BeamColor.magenta;
    }
  }
}

/// Constructive procedural puzzle generator that mathematically verifies every
/// generated board with [RayTracer] before returning it.
class LevelGenerator {
  const LevelGenerator._();

  static LevelDefinition generate({
    required EndlessDifficulty difficulty,
    required int seed,
    int puzzleNumber = 1,
  }) {
    final rng = math.Random(seed);
    for (int attempt = 0; attempt < 90; attempt++) {
      final candidate = _tryGenerate(
        difficulty: difficulty,
        rng: rng,
        puzzleNumber: puzzleNumber,
      );
      if (candidate != null) return candidate;
    }

    // Ultra-safe deterministic fallback so generation can never fail.
    final pool = kLevels.where((l) {
      switch (difficulty) {
        case EndlessDifficulty.easy:
          return l.chapter == 1;
        case EndlessDifficulty.medium:
          return l.chapter == 2;
        case EndlessDifficulty.hard:
          return l.chapter == 3;
      }
    }).toList();
    final fallback = pool[seed.abs() % pool.length];
    return LevelDefinition(
      id: 1000 + puzzleNumber,
      chapter: fallback.chapter,
      title: 'Генерация #$puzzleNumber',
      rows: fallback.rows,
      cols: fallback.cols,
      parMoves: fallback.parMoves,
      walls: fallback.walls,
      voids: fallback.voids,
      emitters: fallback.emitters,
      targets: fallback.targets,
      portals: fallback.portals,
      initialPieces: fallback.initialPieces,
      solution: fallback.solution,
    );
  }

  static LevelDefinition? _tryGenerate({
    required EndlessDifficulty difficulty,
    required math.Random rng,
    required int puzzleNumber,
  }) {
    final size = difficulty.gridSize;
    final bounces = switch (difficulty) {
      EndlessDifficulty.easy => 2 + rng.nextInt(2), // 2..3
      EndlessDifficulty.medium => 3 + rng.nextInt(2), // 3..4
      EndlessDifficulty.hard => 4 + rng.nextInt(2), // 4..5
    };
    final allowSplitter = difficulty != EndlessDifficulty.easy;
    final allowPortal = difficulty != EndlessDifficulty.easy;
    final allowFilter = difficulty == EndlessDifficulty.hard;

    bool inBounds(CellCoord c) =>
        c.row >= 0 && c.row < size && c.col >= 0 && c.col < size;

    // 1. Choose a border cell for the emitter pointing inward.
    final edge = rng.nextInt(4);
    late CellCoord emitterCoord;
    late Direction curDir;
    switch (edge) {
      case 0: // Top row, pointing down
        emitterCoord = CellCoord(0, rng.nextInt(size));
        curDir = Direction.down;
      case 1: // Bottom row, pointing up
        emitterCoord = CellCoord(size - 1, rng.nextInt(size));
        curDir = Direction.up;
      case 2: // Left col, pointing right
        emitterCoord = CellCoord(rng.nextInt(size), 0);
        curDir = Direction.right;
      default: // Right col, pointing left
        emitterCoord = CellCoord(rng.nextInt(size), size - 1);
        curDir = Direction.left;
    }

    final emitterColor = allowFilter && rng.nextBool()
        ? (rng.nextBool() ? BeamColor.cyan : BeamColor.gold)
        : BeamColor.gold;
    var curColor = emitterColor;
    var curCoord = emitterCoord;

    final occupied = <CellCoord>{emitterCoord};
    final rayCells = <CellCoord>{emitterCoord};
    final solvedPieces = <OpticalPiece>[];
    final targets = <TargetDef>[];
    final portals = <PortalDef>[];

    bool placedSplitter = false;
    bool placedPortal = false;
    bool placedFilter = false;
    int pieceCounter = 0;
    int targetCounter = 0;

    List<CellCoord> scanForward(CellCoord from, Direction dir) {
      final list = <CellCoord>[];
      var c = from.step(dir);
      while (inBounds(c)) {
        if (occupied.contains(c)) break;
        list.add(c);
        c = c.step(dir);
      }
      return list;
    }

    List<Direction> perpendicular(Direction d) {
      if (d == Direction.up || d == Direction.down) {
        return const [Direction.left, Direction.right];
      }
      return const [Direction.up, Direction.down];
    }

    MirrorOrientation orientationFor(Direction incoming, Direction outgoing) {
      return MirrorOrientation.slash.reflect(incoming) == outgoing
          ? MirrorOrientation.slash
          : MirrorOrientation.backslash;
    }

    // 2. Constructive ray walk with turns, optional splitter, portal, and filter.
    for (int b = 0; b < bounces; b++) {
      final forward = scanForward(curCoord, curDir);
      if (forward.isEmpty) return null;

      // Filter candidate turn cells that have at least 1 valid perpendicular step.
      final turnOptions = <(CellCoord, Direction, int)>[];
      for (int i = 0; i < forward.length; i++) {
        final cand = forward[i];
        for (final perp in perpendicular(curDir)) {
          final perpCells = scanForward(cand, perp);
          if (perpCells.length >= 2 || (b == bounces - 1 && perpCells.isNotEmpty)) {
            turnOptions.add((cand, perp, i));
          }
        }
      }
      if (turnOptions.isEmpty) return null;

      final pick = turnOptions[rng.nextInt(turnOptions.length)];
      final turnCoord = pick.$1;
      final nextDir = pick.$2;
      final turnIdx = pick.$3;

      // Mark traversed leg cells.
      for (int i = 0; i <= turnIdx; i++) {
        rayCells.add(forward[i]);
      }

      // Optionally place a splitter on this turn so straight branch lights a target.
      bool makeSplitter = false;
      CellCoord? straightTargetCoord;
      if (allowSplitter && !placedSplitter && turnIdx + 1 < forward.length) {
        final remainingStraight = forward.sublist(turnIdx + 1);
        final freeStraight =
            remainingStraight.where((c) => !occupied.contains(c)).toList();
        if (freeStraight.isNotEmpty) {
          makeSplitter = true;
          final targetIdx = rng.nextInt(freeStraight.length);
          straightTargetCoord = freeStraight[targetIdx];
          for (int k = 0; k <= targetIdx; k++) {
            rayCells.add(freeStraight[k]);
          }
        }
      }

      final orient = orientationFor(curDir, nextDir);
      pieceCounter++;
      solvedPieces.add(
        OpticalPiece(
          id: 'p$pieceCounter',
          kind: makeSplitter ? PieceKind.splitter : PieceKind.mirror,
          coord: turnCoord,
          orientation: orient,
          movable: true,
          rotatable: true,
        ),
      );
      occupied.add(turnCoord);

      if (makeSplitter && straightTargetCoord != null) {
        placedSplitter = true;
        targetCounter++;
        targets.add(
          TargetDef(
            id: 't$targetCounter',
            coord: straightTargetCoord,
            requiredColor: allowFilter ? curColor : null,
          ),
        );
        occupied.add(straightTargetCoord);
      }

      curCoord = turnCoord;
      curDir = nextDir;

      // Optionally insert a portal hop along the new leg (Medium/Hard).
      if (allowPortal && !placedPortal && b < bounces - 1 && rng.nextBool()) {
        final afterTurn = scanForward(curCoord, curDir);
        if (afterTurn.isNotEmpty) {
          final portalA = afterTurn[rng.nextInt(math.min(2, afterTurn.length))];
          // Find a distant free portal B cell with >= 2 cells ahead in curDir.
          final bCandidates = <CellCoord>[];
          for (int r = 0; r < size; r++) {
            for (int c = 0; c < size; c++) {
              final candB = CellCoord(r, c);
              if (occupied.contains(candB) ||
                  rayCells.contains(candB) ||
                  candB == portalA) {
                continue;
              }
              final dist =
                  (candB.row - portalA.row).abs() + (candB.col - portalA.col).abs();
              if (dist < 3) continue;
              if (scanForward(candB, curDir).length >= 2) {
                bCandidates.add(candB);
              }
            }
          }
          if (bCandidates.isNotEmpty) {
            final portalB = bCandidates[rng.nextInt(bCandidates.length)];
            // Mark cells up to portalA
            for (final stepCell in afterTurn) {
              rayCells.add(stepCell);
              if (stepCell == portalA) break;
            }
            occupied.add(portalA);
            occupied.add(portalB);
            rayCells.add(portalB);
            portals.add(PortalDef(pairId: 0, a: portalA, b: portalB));
            placedPortal = true;
            curCoord = portalB;
          }
        }
      }
    }

    // 3. Final leg: optional color filter (Hard) + final target crystal.
    final finalLeg = scanForward(curCoord, curDir);
    if (finalLeg.isEmpty) return null;

    int targetStartIdx = 0;
    if (allowFilter && !placedFilter && finalLeg.length >= 2) {
      final filterCoord = finalLeg[0];
      final newColor = curColor == BeamColor.cyan
          ? BeamColor.magenta
          : (rng.nextBool() ? BeamColor.cyan : BeamColor.magenta);
      pieceCounter++;
      solvedPieces.add(
        OpticalPiece(
          id: 'p$pieceCounter',
          kind: PieceKind.filter,
          coord: filterCoord,
          movable: true,
          rotatable: false,
          filterColor: newColor,
        ),
      );
      occupied.add(filterCoord);
      rayCells.add(filterCoord);
      curColor = newColor;
      placedFilter = true;
      targetStartIdx = 1;
    }

    final finalTargetIdx =
        targetStartIdx + rng.nextInt(finalLeg.length - targetStartIdx);
    final finalTargetCoord = finalLeg[finalTargetIdx];
    for (int i = 0; i <= finalTargetIdx; i++) {
      rayCells.add(finalLeg[i]);
    }
    targetCounter++;
    targets.add(
      TargetDef(
        id: 't$targetCounter',
        coord: finalTargetCoord,
        requiredColor: allowFilter ? curColor : null,
      ),
    );
    occupied.add(finalTargetCoord);

    // Ensure Medium/Hard always have at least 2 targets.
    if (difficulty != EndlessDifficulty.easy && targets.length < 2) {
      final extraCandidates = rayCells
          .where((c) => !occupied.contains(c))
          .toList();
      if (extraCandidates.isNotEmpty) {
        final extraCoord = extraCandidates[rng.nextInt(extraCandidates.length)];
        targetCounter++;
        targets.add(
          TargetDef(
            id: 't$targetCounter',
            coord: extraCoord,
            requiredColor: null,
          ),
        );
        occupied.add(extraCoord);
      }
    }

    // 4. Add walls and voids strictly outside `rayCells` and `occupied`.
    final freeBgCells = <CellCoord>[];
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        final coord = CellCoord(r, c);
        if (!occupied.contains(coord) && !rayCells.contains(coord)) {
          freeBgCells.add(coord);
        }
      }
    }
    freeBgCells.shuffle(rng);

    final wallCount = switch (difficulty) {
      EndlessDifficulty.easy => math.min(3, freeBgCells.length ~/ 3),
      EndlessDifficulty.medium => math.min(5, freeBgCells.length ~/ 3),
      EndlessDifficulty.hard => math.min(7, freeBgCells.length ~/ 3),
    };
    final walls = freeBgCells.take(wallCount).toSet();

    final remainingForVoids = freeBgCells.skip(wallCount).toList();
    final voidCount = difficulty == EndlessDifficulty.easy
        ? 0
        : math.min(difficulty == EndlessDifficulty.medium ? 2 : 3,
            remainingForVoids.length ~/ 3);
    final voids = remainingForVoids.take(voidCount).toSet();

    // 5. Scramble pieces into initialPieces and record exact SolutionPlacements.
    final staticBlocked = <CellCoord>{
      ...walls,
      ...voids,
      emitterCoord,
      ...targets.map((t) => t.coord),
      for (final p in portals) ...[p.a, p.b],
    };

    final openPlacementCells = <CellCoord>[];
    for (int r = 0; r < size; r++) {
      for (int c = 0; c < size; c++) {
        final coord = CellCoord(r, c);
        if (!staticBlocked.contains(coord)) {
          openPlacementCells.add(coord);
        }
      }
    }

    final usedInitCoords = <CellCoord>{};
    final initialPieces = <OpticalPiece>[];
    final solution = <SolutionPlacement>[];
    int parMoves = 0;

    // Decide which pieces are movable vs rotatable-only.
    final movableBudget = switch (difficulty) {
      EndlessDifficulty.easy => 1,
      EndlessDifficulty.medium => 2,
      EndlessDifficulty.hard => 3,
    };
    int movableAssigned = 0;

    for (final sp in solvedPieces) {
      if (sp.kind == PieceKind.filter) {
        // Filters are always movable-only and relocated away from solution cell.
        final candidates = openPlacementCells
            .where((c) => c != sp.coord && !usedInitCoords.contains(c))
            .toList();
        if (candidates.isEmpty) return null;
        final initCoord = candidates[rng.nextInt(candidates.length)];
        usedInitCoords.add(initCoord);
        initialPieces.add(
          OpticalPiece(
            id: sp.id,
            kind: sp.kind,
            coord: initCoord,
            movable: true,
            rotatable: false,
            filterColor: sp.filterColor,
          ),
        );
        solution.add(SolutionPlacement(pieceId: sp.id, coord: sp.coord));
        parMoves += 1;
        continue;
      }

      final shouldMove =
          movableAssigned < movableBudget && rng.nextDouble() < 0.65;
      if (shouldMove) {
        final candidates = openPlacementCells
            .where((c) =>
                c != sp.coord &&
                !usedInitCoords.contains(c) &&
                !solvedPieces.any((other) => other.coord == c))
            .toList();
        if (candidates.isNotEmpty) {
          movableAssigned++;
          final initCoord = candidates[rng.nextInt(candidates.length)];
          usedInitCoords.add(initCoord);
          final flipOrient = rng.nextBool();
          final initOrient =
              flipOrient ? sp.orientation.toggled : sp.orientation;
          initialPieces.add(
            OpticalPiece(
              id: sp.id,
              kind: sp.kind,
              coord: initCoord,
              orientation: initOrient,
              movable: true,
              rotatable: true,
            ),
          );
          solution.add(
            SolutionPlacement(
              pieceId: sp.id,
              coord: sp.coord,
              orientation: sp.orientation,
            ),
          );
          parMoves += 1 + (flipOrient ? 1 : 0);
          continue;
        }
      }

      // Rotatable-only piece stays on its solution cell with flipped orientation.
      if (usedInitCoords.contains(sp.coord)) return null;
      usedInitCoords.add(sp.coord);
      initialPieces.add(
        OpticalPiece(
          id: sp.id,
          kind: sp.kind,
          coord: sp.coord,
          orientation: sp.orientation.toggled,
          movable: false,
          rotatable: true,
        ),
      );
      solution.add(
        SolutionPlacement(
          pieceId: sp.id,
          coord: sp.coord,
          orientation: sp.orientation,
        ),
      );
      parMoves += 1;
    }

    if (parMoves < 2) return null;

    final candidate = LevelDefinition(
      id: 1000 + puzzleNumber,
      chapter: difficulty == EndlessDifficulty.easy
          ? 1
          : (difficulty == EndlessDifficulty.medium ? 2 : 3),
      title: '${difficulty.labelRu} #$puzzleNumber',
      rows: size,
      cols: size,
      parMoves: parMoves,
      walls: walls,
      voids: voids,
      emitters: [
        EmitterDef(
          id: 'e1',
          coord: emitterCoord,
          direction: edge == 0
              ? Direction.down
              : edge == 1
                  ? Direction.up
                  : edge == 2
                      ? Direction.right
                      : Direction.left,
          color: emitterColor,
        ),
      ],
      targets: targets,
      portals: portals,
      initialPieces: initialPieces,
      solution: solution,
    );

    // 6. Strict verification gate with RayTracer!
    final solvedTrace = RayTracer.trace(candidate, candidate.buildSolvedPieces());
    if (!solvedTrace.isSolved) return null;

    final initialTrace = RayTracer.trace(candidate, candidate.initialPieces);
    if (initialTrace.isSolved) return null;

    return candidate;
  }
}
