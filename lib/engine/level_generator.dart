import 'dart:math' as math;
import '../data/levels.dart';
import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';
import 'ray_tracer.dart';

enum EndlessDifficulty {
  easy,
  medium,
  hard,
  extra;

  String get labelRu {
    switch (this) {
      case EndlessDifficulty.easy:
        return 'Лёгкий';
      case EndlessDifficulty.medium:
        return 'Средний';
      case EndlessDifficulty.hard:
        return 'Сложный';
      case EndlessDifficulty.extra:
        return 'Экстра';
    }
  }

  int get gridSize {
    switch (this) {
      case EndlessDifficulty.easy:
        return 6;
      case EndlessDifficulty.medium:
        return 7;
      case EndlessDifficulty.hard:
        return 8;
      case EndlessDifficulty.extra:
        return 9;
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
      case EndlessDifficulty.extra:
        return BeamColor.cyan;
    }
  }

  int get baseXp {
    switch (this) {
      case EndlessDifficulty.easy:
        return 25;
      case EndlessDifficulty.medium:
        return 40;
      case EndlessDifficulty.hard:
        return 60;
      case EndlessDifficulty.extra:
        return 90;
    }
  }
}

/// Constructive procedural puzzle generator for 6x6 (Easy), 7x7 (Medium),
/// 8x8 (Hard), and 9x9 (Extra) grids + deterministic Daily Challenge puzzles.
class LevelGenerator {
  const LevelGenerator._();

  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Generates a deterministic Daily Challenge puzzle unique to [date].
  static LevelDefinition generateDaily(DateTime date) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    // Rotate between 7x7 Medium and 8x8 Hard by weekday (weekends are Extra 9x9!)
    final diff = date.weekday == DateTime.sunday
        ? EndlessDifficulty.extra
        : (date.weekday >= DateTime.friday
            ? EndlessDifficulty.hard
            : EndlessDifficulty.medium);
    final raw = generate(
      difficulty: diff,
      seed: seed * 7919 + 1337,
      puzzleNumber: date.day,
    );
    return LevelDefinition(
      id: 9000 + date.day,
      chapter: raw.chapter,
      title: 'День ${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')} (${diff.gridSize}×${diff.gridSize})',
      tip: 'Ежедневное испытание: зажгите все кристаллы-мишени и получите +120 XP и +2 подсказки!',
      rows: raw.rows,
      cols: raw.cols,
      parMoves: raw.parMoves,
      walls: raw.walls,
      voids: raw.voids,
      emitters: raw.emitters,
      targets: raw.targets,
      portals: raw.portals,
      initialPieces: raw.initialPieces,
      solution: raw.solution,
    );
  }

  static LevelDefinition generate({
    required EndlessDifficulty difficulty,
    required int seed,
    int puzzleNumber = 1,
  }) {
    final rng = math.Random(seed);
    for (int attempt = 0; attempt < 150; attempt++) {
      final candidate = _tryGenerate(
        difficulty: difficulty,
        rng: rng,
        puzzleNumber: puzzleNumber,
      );
      if (candidate != null) return candidate;
    }

    final pool = kLevels.where((l) => l.rows == difficulty.gridSize).toList();
    final fallback = pool.isNotEmpty
        ? pool[seed.abs() % pool.length]
        : kLevels.last;
    return LevelDefinition(
      id: 1000 + puzzleNumber,
      chapter: fallback.chapter,
      title: '${difficulty.labelRu} #$puzzleNumber',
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
      EndlessDifficulty.easy => 3 + rng.nextInt(2), // 3..4 on 6x6
      EndlessDifficulty.medium => 4 + rng.nextInt(2), // 4..5 on 7x7
      EndlessDifficulty.hard => 5 + rng.nextInt(2), // 5..6 on 8x8
      EndlessDifficulty.extra => 6 + rng.nextInt(3), // 6..8 on 9x9
    };
    final maxSplitters = switch (difficulty) {
      EndlessDifficulty.easy => 0,
      EndlessDifficulty.medium => 1,
      EndlessDifficulty.hard => 1,
      EndlessDifficulty.extra => 2,
    };
    final maxPortals = switch (difficulty) {
      EndlessDifficulty.easy => 0,
      EndlessDifficulty.medium => 1,
      EndlessDifficulty.hard => 1,
      EndlessDifficulty.extra => 2,
    };
    final allowFilter =
        difficulty == EndlessDifficulty.hard || difficulty == EndlessDifficulty.extra;

    bool inBounds(CellCoord c) =>
        c.row >= 0 && c.row < size && c.col >= 0 && c.col < size;

    final edge = rng.nextInt(4);
    late CellCoord emitterCoord;
    late Direction curDir;
    switch (edge) {
      case 0:
        emitterCoord = CellCoord(0, rng.nextInt(size));
        curDir = Direction.down;
      case 1:
        emitterCoord = CellCoord(size - 1, rng.nextInt(size));
        curDir = Direction.up;
      case 2:
        emitterCoord = CellCoord(rng.nextInt(size), 0);
        curDir = Direction.right;
      default:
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

    int splittersPlaced = 0;
    int portalsPlaced = 0;
    int filtersPlaced = 0;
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

    for (int b = 0; b < bounces; b++) {
      final forward = scanForward(curCoord, curDir);
      if (forward.isEmpty) return null;

      final turnOptions = <(CellCoord, Direction, int)>[];
      for (int i = 0; i < forward.length; i++) {
        final cand = forward[i];
        if (size >= 8 &&
            forward.length >= 3 &&
            i == 0 &&
            rng.nextDouble() < 0.65) {
          continue;
        }
        for (final perp in perpendicular(curDir)) {
          final perpCells = scanForward(cand, perp);
          if (perpCells.length >= 2 ||
              (b == bounces - 1 && perpCells.isNotEmpty)) {
            turnOptions.add((cand, perp, i));
          }
        }
      }
      if (turnOptions.isEmpty) return null;

      final pick = turnOptions[rng.nextInt(turnOptions.length)];
      final turnCoord = pick.$1;
      final nextDir = pick.$2;
      final turnIdx = pick.$3;

      for (int i = 0; i <= turnIdx; i++) {
        rayCells.add(forward[i]);
      }

      if (allowFilter &&
          filtersPlaced == 0 &&
          b >= 2 &&
          turnIdx >= 2 &&
          rng.nextDouble() < 0.4) {
        final filterCell = forward[turnIdx - 1];
        if (!occupied.contains(filterCell)) {
          final nextColor =
              curColor == BeamColor.cyan ? BeamColor.magenta : BeamColor.cyan;
          pieceCounter++;
          solvedPieces.add(
            OpticalPiece(
              id: 'p$pieceCounter',
              kind: PieceKind.filter,
              coord: filterCell,
              movable: true,
              rotatable: false,
              filterColor: nextColor,
            ),
          );
          occupied.add(filterCell);
          curColor = nextColor;
          filtersPlaced++;
        }
      }

      bool makeSplitter = false;
      CellCoord? straightTargetCoord;
      if (splittersPlaced < maxSplitters && turnIdx + 1 < forward.length) {
        final remainingStraight = forward.sublist(turnIdx + 1);
        final freeStraight =
            remainingStraight.where((c) => !occupied.contains(c)).toList();
        if (freeStraight.isNotEmpty && rng.nextDouble() < 0.65) {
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
        splittersPlaced++;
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

      if (portalsPlaced < maxPortals &&
          b < bounces - 1 &&
          rng.nextDouble() < 0.55) {
        final afterTurn = scanForward(curCoord, curDir);
        if (afterTurn.isNotEmpty) {
          final portalA = afterTurn[rng.nextInt(math.min(2, afterTurn.length))];
          final bCandidates = <CellCoord>[];
          for (int r = 0; r < size; r++) {
            for (int c = 0; c < size; c++) {
              final candB = CellCoord(r, c);
              if (occupied.contains(candB) ||
                  rayCells.contains(candB) ||
                  candB == portalA) {
                continue;
              }
              final dist = (candB.row - portalA.row).abs() +
                  (candB.col - portalA.col).abs();
              if (dist < 3) continue;
              if (scanForward(candB, curDir).length >= 2) {
                bCandidates.add(candB);
              }
            }
          }
          if (bCandidates.isNotEmpty) {
            final portalB = bCandidates[rng.nextInt(bCandidates.length)];
            for (final stepCell in afterTurn) {
              rayCells.add(stepCell);
              if (stepCell == portalA) break;
            }
            occupied.add(portalA);
            occupied.add(portalB);
            rayCells.add(portalB);
            portals.add(
              PortalDef(pairId: portalsPlaced, a: portalA, b: portalB),
            );
            portalsPlaced++;
            curCoord = portalB;
          }
        }
      }
    }

    final finalLeg = scanForward(curCoord, curDir);
    if (finalLeg.isEmpty) return null;

    int targetStartIdx = 0;
    final maxFilters = difficulty == EndlessDifficulty.extra ? 2 : 1;
    if (allowFilter && filtersPlaced < maxFilters && finalLeg.length >= 2) {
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
      filtersPlaced++;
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

    final desiredTargets = switch (difficulty) {
      EndlessDifficulty.easy => 2,
      EndlessDifficulty.medium => 3,
      EndlessDifficulty.hard => 3,
      EndlessDifficulty.extra => 4,
    };
    if (targets.length < desiredTargets) {
      final extraCandidates =
          rayCells.where((c) => !occupied.contains(c)).toList()..shuffle(rng);
      for (final extraCoord in extraCandidates) {
        if (targets.length >= desiredTargets) break;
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
      EndlessDifficulty.easy => math.min(5, freeBgCells.length ~/ 3),
      EndlessDifficulty.medium => math.min(7, freeBgCells.length ~/ 3),
      EndlessDifficulty.hard => math.min(10, freeBgCells.length ~/ 3),
      EndlessDifficulty.extra => math.min(14, freeBgCells.length ~/ 3),
    };
    final walls = freeBgCells.take(wallCount).toSet();

    final remainingForVoids = freeBgCells.skip(wallCount).toList();
    final voidCount = switch (difficulty) {
      EndlessDifficulty.easy => math.min(2, remainingForVoids.length ~/ 5),
      EndlessDifficulty.medium => math.min(3, remainingForVoids.length ~/ 4),
      EndlessDifficulty.hard => math.min(5, remainingForVoids.length ~/ 4),
      EndlessDifficulty.extra => math.min(7, remainingForVoids.length ~/ 4),
    };
    final voids = remainingForVoids.take(voidCount).toSet();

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

    final movableBudget = switch (difficulty) {
      EndlessDifficulty.easy => 2,
      EndlessDifficulty.medium => 2,
      EndlessDifficulty.hard => 3,
      EndlessDifficulty.extra => 4,
    };
    int movableAssigned = 0;

    for (final sp in solvedPieces) {
      if (sp.kind == PieceKind.filter) {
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

    final minPar = switch (difficulty) {
      EndlessDifficulty.easy => 3,
      EndlessDifficulty.medium => 4,
      EndlessDifficulty.hard => 5,
      EndlessDifficulty.extra => 6,
    };
    if (parMoves < minPar) return null;

    final candidate = LevelDefinition(
      id: 1000 + puzzleNumber,
      chapter: difficulty == EndlessDifficulty.easy
          ? 1
          : (difficulty == EndlessDifficulty.medium
              ? 2
              : (difficulty == EndlessDifficulty.hard ? 3 : 4)),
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

    final solvedTrace = RayTracer.trace(candidate, candidate.buildSolvedPieces());
    if (!solvedTrace.isSolved) return null;

    final initialTrace = RayTracer.trace(candidate, candidate.initialPieces);
    if (initialTrace.isSolved) return null;

    return candidate;
  }
}
