import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_grid/engine/game_controller.dart';
import 'package:lumen_grid/engine/level_generator.dart';
import 'package:lumen_grid/engine/ray_tracer.dart';
import 'package:lumen_grid/main.dart';
import 'package:lumen_grid/models/grid_types.dart';
import 'package:lumen_grid/services/progress_store.dart';

void main() {
  group('Endless LevelGenerator stress tests (6x6, 8x8, 9x9)', () {
    for (final diff in EndlessDifficulty.values) {
      test('generates 20 verified solvable puzzles for ${diff.name} (${diff.gridSize}x${diff.gridSize})', () {
        for (int i = 0; i < 20; i++) {
          final level = LevelGenerator.generate(
            difficulty: diff,
            seed: 42000 + diff.index * 1000 + i * 37,
            puzzleNumber: i + 1,
          );

          expect(level.rows, diff.gridSize);
          expect(level.cols, diff.gridSize);
          expect(level.targets, isNotEmpty);

          final initTrace = RayTracer.trace(level, level.initialPieces);
          expect(initTrace.isSolved, isFalse,
              reason: '${diff.name} seed $i was solved at start');

          final coords = <CellCoord>{};
          for (final p in level.initialPieces) {
            expect(level.isStaticBlockedForPlacement(p.coord), isFalse);
            expect(coords.add(p.coord), isTrue);
          }

          final solvedPieces = level.buildSolvedPieces();
          final solvedCoords = <CellCoord>{};
          for (final p in solvedPieces) {
            expect(level.isStaticBlockedForPlacement(p.coord), isFalse);
            expect(solvedCoords.add(p.coord), isTrue);
          }
          final solvedTrace = RayTracer.trace(level, solvedPieces);
          expect(solvedTrace.isSolved, isTrue,
              reason: '${diff.name} seed $i solution failed to light targets');

          // Hints must converge to a full solution!
          final controller = GameController(level);
          int guard = 0;
          while (!controller.isSolved && guard < 40) {
            guard++;
            if (controller.activeHint == null) {
              expect(controller.requestHint(), isNotNull);
            }
            expect(controller.applyActiveHint(), isTrue);
          }
          expect(controller.isSolved, isTrue);

          // Reset preserves all target crystals.
          controller.reset();
          expect(controller.currentTrace.totalTargets, level.targets.length);
        }
      });
    }
  });

  group('EndlessScreen & ProgressStore endless stats', () {
    test('tracks endless solved count, streak, and best streak', () async {
      final store = ProgressStore.inMemory();
      expect(store.endlessSolvedTotal, 0);
      expect(store.endlessCurrentStreak, 0);
      expect(store.endlessBestStreak, 0);

      await store.recordEndlessSolved();
      await store.recordEndlessSolved();
      expect(store.endlessSolvedTotal, 2);
      expect(store.endlessCurrentStreak, 2);
      expect(store.endlessBestStreak, 2);

      await store.recordEndlessSkipped();
      expect(store.endlessCurrentStreak, 0);
      expect(store.endlessBestStreak, 2);
    });

    testWidgets('opens EndlessScreen and switches between 6x6, 8x8, and 9x9',
        (tester) async {
      final store = ProgressStore.inMemory();
      await tester.pumpWidget(LumenGridApp(progressStore: store));
      await tester.pump();

      expect(find.text('Бесконечный генератор'), findsOneWidget);
      await tester.tap(find.text('Бесконечный генератор'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('БЕСКОНЕЧНЫЙ РЕЖИМ'), findsOneWidget);
      expect(find.text('Лёгкий 6×6'), findsOneWidget);
      expect(find.text('Сложный 8×8'), findsOneWidget);
      expect(find.text('Экстра 9×9'), findsOneWidget);

      await tester.tap(find.text('Сложный 8×8'));
      await tester.pump();
      expect(find.textContaining('Сложный #'), findsOneWidget);

      await tester.tap(find.text('Экстра 9×9'));
      await tester.pump();
      expect(find.textContaining('Экстра #'), findsOneWidget);

      // Tap Подсказка and verify Apply button appears!
      await tester.tap(find.text('Подсказка'));
      await tester.pump();
      expect(find.text('Применить'), findsOneWidget);
    });
  });
}
