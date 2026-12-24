import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_grid/data/levels.dart';
import 'package:lumen_grid/engine/game_controller.dart';
import 'package:lumen_grid/main.dart';
import 'package:lumen_grid/models/grid_types.dart';
import 'package:lumen_grid/services/progress_store.dart';

void main() {
  group('GameController logic', () {
    test('rotates piece, solves Level 1, and supports undo/reset/hint apply',
        () {
      final controller = GameController(levelById(1));
      expect(controller.isSolved, isFalse);
      expect(controller.moves, 0);

      final acted = controller.handleCellTap(const CellCoord(2, 2));
      expect(acted, isTrue);
      expect(controller.moves, 1);
      expect(controller.isSolved, isTrue);
      expect(controller.canUndo, isTrue);

      expect(controller.undo(), isTrue);
      expect(controller.moves, 0);
      expect(controller.isSolved, isFalse);

      final hint = controller.requestHint();
      expect(hint, isNotNull);
      expect(hint!.pieceId, 'm1');
      expect(hint.needsRotate, isTrue);
      expect(hint.needsMove, isFalse);

      expect(controller.applyActiveHint(), isTrue);
      expect(controller.isSolved, isTrue);
    });

    test('supports live drag preview and drop validation on Level 3', () {
      final controller = GameController(levelById(3));
      expect(controller.isSolved, isFalse);

      expect(controller.canPlacePieceAt('m1', const CellCoord(3, 2)), isFalse);
      expect(controller.canPlacePieceAt('m1', const CellCoord(3, 1)), isTrue);

      controller.beginDrag('m1');
      controller.updateDragHover(const CellCoord(3, 1));
      final moved = controller.endDrag(const CellCoord(3, 1));
      expect(moved, isTrue);
      expect(controller.moves, 1);

      controller.handleCellTap(const CellCoord(3, 1));
      expect(controller.moves, 2);
      expect(controller.isSolved, isTrue);
    });

    test('tap-to-select and tap-to-move works for movable-only color filters',
        () {
      final controller = GameController(levelById(21));
      expect(controller.isSolved, isFalse);

      controller.handleCellTap(const CellCoord(0, 2));
      expect(controller.selectedPieceId, 'fl1');

      final moved = controller.handleCellTap(const CellCoord(2, 2));
      expect(moved, isTrue);
      expect(controller.isSolved, isTrue);
    });
  });

  group('ProgressStore logic', () {
    test('computes stars, XP, hint charges, and unlocks chapter start levels',
        () async {
      final store = ProgressStore.inMemory();
      expect(store.isLevelUnlocked(1), isTrue);
      expect(store.isLevelUnlocked(11), isTrue);
      expect(store.isLevelUnlocked(21), isTrue);
      expect(store.isLevelUnlocked(31), isTrue);
      expect(store.isLevelUnlocked(2), isFalse);
      expect(store.nextPlayableLevelId, 1);

      final reward = await store.recordCompletion(
        levelId: 1,
        moves: 1,
        parMoves: 1,
      );
      expect(reward.earnedStars, 3);
      expect(reward.xpGained, greaterThan(0));
      expect(store.totalStars, 3);
      expect(store.isLevelUnlocked(2), isTrue);
      expect(store.nextPlayableLevelId, 2);

      final worse = await store.recordCompletion(
        levelId: 1,
        moves: 5,
        parMoves: 1,
      );
      expect(worse.earnedStars, 1);
      expect(store.starsFor(1), 3);
      expect(store.bestMovesFor(1), 1);
    });
  });

  group('Widget smoke tests', () {
    testWidgets(
        'launches HomeScreen, opens Level 1, and requests & applies hint',
        (tester) async {
      final store = ProgressStore.inMemory();
      await tester.pumpWidget(LumenGridApp(progressStore: store));
      await tester.pump();

      expect(find.text('LUMEN GRID'), findsOneWidget);
      expect(find.text('Начать игру'), findsOneWidget);

      await tester.tap(find.text('Начать игру'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Первый луч'), findsOneWidget);
      expect(find.textContaining('Подсказка'), findsOneWidget);

      await tester.tap(find.textContaining('Подсказка'));
      await tester.pump();

      expect(
        find.text('Нажмите на выделенную деталь, чтобы повернуть её.'),
        findsOneWidget,
      );
      expect(find.text('Применить'), findsOneWidget);
    });
  });
}
