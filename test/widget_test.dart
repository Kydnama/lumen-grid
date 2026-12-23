import 'package:flutter_test/flutter_test.dart';
import 'package:lumen_grid/data/levels.dart';
import 'package:lumen_grid/engine/game_controller.dart';
import 'package:lumen_grid/main.dart';
import 'package:lumen_grid/models/grid_types.dart';
import 'package:lumen_grid/services/progress_store.dart';

void main() {
  group('GameController logic', () {
    test('rotates piece, solves Level 1, and supports undo/reset', () {
      final controller = GameController(levelById(1));
      expect(controller.isSolved, isFalse);
      expect(controller.moves, 0);

      // Tap rotatable mirror at (2, 2)
      final acted = controller.handleCellTap(const CellCoord(2, 2));
      expect(acted, isTrue);
      expect(controller.moves, 1);
      expect(controller.isSolved, isTrue);
      expect(controller.canUndo, isTrue);

      // Undo restores unsolved state and move count
      expect(controller.undo(), isTrue);
      expect(controller.moves, 0);
      expect(controller.isSolved, isFalse);

      // Hint points to rotating m1
      final hint = controller.requestHint();
      expect(hint, isNotNull);
      expect(hint!.pieceId, 'm1');
      expect(hint.needsRotate, isTrue);
      expect(hint.needsMove, isFalse);
    });

    test('supports live drag preview and drop validation on Level 3', () {
      final controller = GameController(levelById(3));
      expect(controller.isSolved, isFalse);

      // Cannot drop on a wall (3, 2)
      expect(controller.canPlacePieceAt('m1', const CellCoord(3, 2)), isFalse);
      // Can drop on empty (3, 1)
      expect(controller.canPlacePieceAt('m1', const CellCoord(3, 1)), isTrue);

      // Drag to (3, 1)
      controller.beginDrag('m1');
      controller.updateDragHover(const CellCoord(3, 1));
      final moved = controller.endDrag(const CellCoord(3, 1));
      expect(moved, isTrue);
      expect(controller.moves, 1);

      // Rotate at (3, 1) to solve Level 3
      controller.handleCellTap(const CellCoord(3, 1));
      expect(controller.moves, 2);
      expect(controller.isSolved, isTrue);
    });

    test('tap-to-select and tap-to-move works for movable-only color filters', () {
      final controller = GameController(levelById(21));
      expect(controller.isSolved, isFalse);

      // Tap filter at (0, 2) selects it
      controller.handleCellTap(const CellCoord(0, 2));
      expect(controller.selectedPieceId, 'fl1');

      // Tap empty cell (2, 2) moves filter and solves Level 21
      final moved = controller.handleCellTap(const CellCoord(2, 2));
      expect(moved, isTrue);
      expect(controller.isSolved, isTrue);
    });
  });

  group('ProgressStore logic', () {
    test('computes stars and unlocks next levels & chapters', () async {
      final store = ProgressStore.inMemory();
      expect(store.isLevelUnlocked(1), isTrue);
      expect(store.isLevelUnlocked(2), isFalse);
      expect(store.nextPlayableLevelId, 1);

      final stars = await store.recordCompletion(
        levelId: 1,
        moves: 1,
        parMoves: 1,
      );
      expect(stars, 3);
      expect(store.totalStars, 3);
      expect(store.isLevelUnlocked(2), isTrue);
      expect(store.nextPlayableLevelId, 2);

      // Worse replay does not downgrade best stars or best moves
      final worse = await store.recordCompletion(
        levelId: 1,
        moves: 5,
        parMoves: 1,
      );
      expect(worse, 1);
      expect(store.starsFor(1), 3);
      expect(store.bestMovesFor(1), 1);
    });
  });

  group('Widget smoke tests', () {
    testWidgets('launches HomeScreen, opens Level 1, and requests hint',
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
      expect(find.text('Подсказка'), findsOneWidget);

      await tester.tap(find.text('Подсказка'));
      await tester.pump();

      expect(find.text('Поверните выделенный элемент нажатием.'), findsOneWidget);
    });
  });
}
