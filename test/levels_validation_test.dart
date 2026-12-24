import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_grid/data/levels.dart';
import 'package:lumen_grid/engine/game_controller.dart';
import 'package:lumen_grid/engine/ray_tracer.dart';
import 'package:lumen_grid/models/grid_types.dart';

void main() {
  group('All 40 levels validation', () {
    test('has 40 unique sequential levels across 4 chapters', () {
      expect(kLevels.length, 40);
      for (int i = 0; i < kLevels.length; i++) {
        expect(kLevels[i].id, i + 1);
      }
      expect(kLevels.where((l) => l.chapter == 1).length, 10);
      expect(kLevels.where((l) => l.chapter == 2).length, 10);
      expect(kLevels.where((l) => l.chapter == 3).length, 10);
      expect(kLevels.where((l) => l.chapter == 4).length, 10);
      expect(kLevels.where((l) => l.rows == 8 && l.cols == 8).length, 5);
      expect(kLevels.where((l) => l.rows == 9 && l.cols == 9).length, 5);
    });

    for (final level in kLevels) {
      test('Level ${level.id} (${level.title}) is valid, solvable, and hintable',
          () {
        final occupiedStatic = <CellCoord>{};

        for (final w in level.walls) {
          expect(level.inBounds(w), isTrue, reason: 'Wall $w out of bounds');
          expect(occupiedStatic.add(w), isTrue, reason: 'Duplicate static $w');
        }
        for (final v in level.voids) {
          expect(level.inBounds(v), isTrue, reason: 'Void $v out of bounds');
          expect(occupiedStatic.add(v), isTrue, reason: 'Overlap at $v');
        }
        for (final e in level.emitters) {
          expect(level.inBounds(e.coord), isTrue);
          expect(occupiedStatic.add(e.coord), isTrue,
              reason: 'Emitter overlap ${e.coord}');
        }
        for (final t in level.targets) {
          expect(level.inBounds(t.coord), isTrue);
          expect(occupiedStatic.add(t.coord), isTrue,
              reason: 'Target overlap ${t.coord}');
        }
        for (final p in level.portals) {
          expect(level.inBounds(p.a), isTrue);
          expect(level.inBounds(p.b), isTrue);
          expect(occupiedStatic.add(p.a), isTrue,
              reason: 'Portal A overlap ${p.a}');
          expect(occupiedStatic.add(p.b), isTrue,
              reason: 'Portal B overlap ${p.b}');
        }

        final initCoords = <CellCoord>{};
        final piecesById = {for (final p in level.initialPieces) p.id: p};
        for (final p in level.initialPieces) {
          expect(level.isStaticBlockedForPlacement(p.coord), isFalse,
              reason: 'Piece ${p.id} on blocked cell ${p.coord}');
          expect(initCoords.add(p.coord), isTrue,
              reason: 'Initial pieces overlap at ${p.coord}');
        }

        final initialTrace = RayTracer.trace(level, level.initialPieces);
        expect(initialTrace.isSolved, isFalse,
            reason: 'Level ${level.id} is already solved in initial state!');

        for (final s in level.solution) {
          final orig = piecesById[s.pieceId];
          expect(orig, isNotNull, reason: 'Unknown pieceId ${s.pieceId}');
          if (s.coord != orig!.coord) {
            expect(orig.movable, isTrue,
                reason: 'Solution moves non-movable piece ${orig.id}');
          }
          if (s.orientation != orig.orientation) {
            expect(orig.rotatable, isTrue,
                reason: 'Solution rotates non-rotatable piece ${orig.id}');
          }
          expect(level.isStaticBlockedForPlacement(s.coord), isFalse,
              reason: 'Solution places ${orig.id} on blocked cell ${s.coord}');
        }

        final solvedPieces = level.buildSolvedPieces();
        final solvedCoords = <CellCoord>{};
        for (final p in solvedPieces) {
          expect(solvedCoords.add(p.coord), isTrue,
              reason: 'Solved pieces overlap at ${p.coord}');
        }

        final solvedTrace = RayTracer.trace(level, solvedPieces);
        expect(solvedTrace.isSolved, isTrue,
            reason:
                'Level ${level.id} solution did not light all targets: lit=${solvedTrace.litTargetIds}/${level.targets.map((t) => t.id).toList()}');

        // Verify hints converge to a solved state cleanly!
        final controller = GameController(level);
        int guard = 0;
        while (!controller.isSolved && guard < 30) {
          guard++;
          if (controller.activeHint == null) {
            expect(controller.requestHint(), isNotNull,
                reason: 'Level ${level.id} returned null hint before solved');
          }
          expect(controller.applyActiveHint(), isTrue,
              reason: 'Level ${level.id} failed to apply active hint');
        }
        expect(controller.isSolved, isTrue,
            reason: 'Level ${level.id} hint loop did not solve level');

        // Verify reset keeps all targets intact.
        controller.reset();
        expect(controller.level.targets.length, level.targets.length);
        expect(controller.currentTrace.totalTargets, level.targets.length);
        expect(controller.moves, 0);
      });
    }
  });
}
