import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_grid/engine/game_controller.dart';
import 'package:lumen_grid/engine/level_generator.dart';
import 'package:lumen_grid/engine/ray_tracer.dart';
import 'package:lumen_grid/main.dart';
import 'package:lumen_grid/models/grid_types.dart';
import 'package:lumen_grid/services/progress_store.dart';
import 'package:lumen_grid/theme/app_theme.dart';

void main() {
  group('Endless LevelGenerator stress tests (6x6, 7x7, 8x8, 9x9)', () {
    for (final diff in EndlessDifficulty.values) {
      test(
          'generates 20 verified solvable puzzles for ${diff.name} (${diff.gridSize}x${diff.gridSize})',
          () {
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

          controller.reset();
          expect(controller.currentTrace.totalTargets, level.targets.length);
        }
      });
    }

    test('generates deterministic valid Daily Challenge across all 7 weekdays',
        () {
      for (int day = 21; day <= 27; day++) {
        final date = DateTime(2026, 12, day);
        final a = LevelGenerator.generateDaily(date);
        final b = LevelGenerator.generateDaily(date);
        expect(a.rows, b.rows);
        expect(a.targets.length, b.targets.length);
        expect(RayTracer.trace(a, a.initialPieces).isSolved, isFalse);
        expect(RayTracer.trace(a, a.buildSolvedPieces()).isSolved, isTrue);
      }
    });
  });

  group('Meta progression: Ranks, Achievements, Hints, Themes, Daily, Blitz, Duel',
      () {
    test('tracks XP, ranks, achievements, hints, daily streak, blitz & duel',
        () async {
      final store = ProgressStore.inMemory();
      expect(store.hintCharges, 5);
      expect(store.currentRank.level, 1);
      expect(store.isThemeUnlocked(BoardThemeId.obsidian), isTrue);
      expect(store.isThemeUnlocked(BoardThemeId.cyberpunk), isFalse);

      // Spend 1 hint charge
      expect(await store.spendHintCharge(), isTrue);
      expect(store.hintCharges, 4);

      // Complete Daily Challenge
      final today = DateTime(2026, 12, 24);
      final dailyReward = await store.recordDailySolved(today);
      expect(store.isDailyCompleted(today), isTrue);
      expect(store.dailyCurrentStreak(today), 1);
      expect(dailyReward.xpGained, greaterThanOrEqualTo(120));
      expect(store.unlockedAchievements.contains('daily_first'), isTrue);

      // Blitz run
      await store.recordBlitzRun(score: 950, solved: 5);
      expect(store.blitzBestScore, 950);
      expect(store.blitzBestSolved, 5);
      expect(store.unlockedAchievements.contains('blitz_5'), isTrue);

      // Duel played
      await store.recordDuelPlayed(roundsCompleted: 3);
      expect(store.duelsPlayed, 1);
      expect(store.unlockedAchievements.contains('duel_first'), isTrue);

      // Endless Extra 9x9 win
      await store.recordEndlessSolved(difficulty: EndlessDifficulty.extra);
      expect(store.unlockedAchievements.contains('endless_extra_win'), isTrue);
      expect(store.xp, greaterThan(400));
      expect(store.currentRank.level, greaterThanOrEqualTo(3));
    });

    testWidgets(
        'opens EndlessScreen (6x6, 7x7, 8x8, 9x9) and DuelScreen from HomeScreen',
        (tester) async {
      final store = ProgressStore.inMemory();
      await tester.pumpWidget(LumenGridApp(progressStore: store));
      await tester.pump();

      // Open Endless
      expect(find.text('Бесконечный'), findsOneWidget);
      await tester.tap(find.text('Бесконечный'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('6×6'), findsOneWidget);
      expect(find.text('7×7'), findsOneWidget);
      expect(find.text('8×8'), findsOneWidget);
      expect(find.text('9×9'), findsOneWidget);

      await tester.tap(find.text('7×7'));
      await tester.pump();
      expect(find.textContaining('Средний #'), findsOneWidget);

      await tester.tap(find.text('9×9'));
      await tester.pump();
      expect(find.textContaining('Экстра #'), findsOneWidget);

      await tester.tap(find.textContaining('Подсказка'));
      await tester.pump();
      expect(find.text('Применить'), findsOneWidget);
      expect(store.hintCharges, 4);
    });

    testWidgets('launches Duel 1v1 flow from HomeScreen through handoff',
        (tester) async {
      final store = ProgressStore.inMemory();
      await tester.pumpWidget(LumenGridApp(progressStore: store));
      await tester.pump();

      await tester.tap(find.text('Дуэль 1 на 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('НАЧАТЬ ДУЭЛЬ'), findsOneWidget);
      await tester.ensureVisible(find.text('НАЧАТЬ ДУЭЛЬ'));
      await tester.tap(find.text('НАЧАТЬ ДУЭЛЬ'));
      await tester.pump();

      expect(find.text('РАУНД 1 • ЛИМИТ 60 СЕК'), findsOneWidget);
      expect(find.text('Игрок 1'), findsOneWidget);
    });
  });
}
