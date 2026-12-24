import 'package:flutter/foundation.dart';
import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';
import '../models/progress.dart';
import '../models/ray_result.dart';
import 'ray_tracer.dart';

class _BoardSnapshot {
  final List<OpticalPiece> pieces;
  final int moves;

  const _BoardSnapshot(this.pieces, this.moves);
}

class GameController extends ChangeNotifier {
  LevelDefinition _level;
  List<OpticalPiece> _pieces = [];
  final List<_BoardSnapshot> _undoStack = [];
  int _moves = 0;
  late RayTraceResult _currentTrace;

  String? _selectedPieceId;
  String? _draggingPieceId;
  CellCoord? _dragHoverCoord;
  HintSuggestion? _activeHint;
  bool _solvedNotified = false;

  GameController(this._level) {
    _loadLevelInternal(_level);
  }

  LevelDefinition get level => _level;
  List<OpticalPiece> get pieces => List.unmodifiable(_pieces);
  int get moves => _moves;
  bool get canUndo => _undoStack.isNotEmpty;
  String? get selectedPieceId => _selectedPieceId;
  String? get draggingPieceId => _draggingPieceId;
  CellCoord? get dragHoverCoord => _dragHoverCoord;
  HintSuggestion? get activeHint => _activeHint;
  bool get isSolved => _currentTrace.isSolved;
  bool get solvedNotified => _solvedNotified;

  void markSolvedNotified() {
    _solvedNotified = true;
  }

  RayTraceResult get currentTrace => _currentTrace;

  /// Live ray-trace preview: if dragging a piece over a valid empty cell,
  /// shows the real-time beam path at that preview cell before drop.
  RayTraceResult get displayTrace {
    final dragId = _draggingPieceId;
    final hover = _dragHoverCoord;
    if (dragId == null || hover == null) return _currentTrace;
    if (!canPlacePieceAt(dragId, hover)) return _currentTrace;

    final previewPieces = _pieces
        .map((p) => p.id == dragId ? p.copyWith(coord: hover) : p)
        .toList();
    return RayTracer.trace(_level, previewPieces);
  }

  void loadLevel(LevelDefinition nextLevel) {
    _loadLevelInternal(nextLevel);
    notifyListeners();
  }

  void _loadLevelInternal(LevelDefinition level) {
    _level = level;
    _pieces = List<OpticalPiece>.from(level.initialPieces);
    _undoStack.clear();
    _moves = 0;
    _selectedPieceId = null;
    _draggingPieceId = null;
    _dragHoverCoord = null;
    _activeHint = null;
    _solvedNotified = false;
    _currentTrace = RayTracer.trace(_level, _pieces);
  }

  OpticalPiece? pieceAt(CellCoord coord) {
    for (final p in _pieces) {
      if (p.coord == coord) return p;
    }
    return null;
  }

  OpticalPiece? pieceById(String id) {
    for (final p in _pieces) {
      if (p.id == id) return p;
    }
    return null;
  }

  bool canPlacePieceAt(String pieceId, CellCoord coord) {
    final piece = pieceById(pieceId);
    if (piece == null || !piece.movable) return false;
    if (_level.isStaticBlockedForPlacement(coord)) return false;
    final occupant = pieceAt(coord);
    if (occupant != null && occupant.id != pieceId) return false;
    return true;
  }

  void beginDrag(String pieceId) {
    final piece = pieceById(pieceId);
    if (piece == null || !piece.movable) return;
    _draggingPieceId = pieceId;
    _dragHoverCoord = piece.coord;
    _selectedPieceId = null;
    notifyListeners();
  }

  void updateDragHover(CellCoord? coord) {
    if (_draggingPieceId == null) return;
    if (coord == _dragHoverCoord) return;
    _dragHoverCoord = coord;
    notifyListeners();
  }

  /// Completes drag. Returns true if the piece actually moved to a new cell.
  bool endDrag(CellCoord? dropCoord) {
    final dragId = _draggingPieceId;
    _draggingPieceId = null;
    _dragHoverCoord = null;
    if (dragId == null) {
      notifyListeners();
      return false;
    }
    final piece = pieceById(dragId);
    if (piece == null ||
        dropCoord == null ||
        dropCoord == piece.coord ||
        !canPlacePieceAt(dragId, dropCoord)) {
      notifyListeners();
      return false;
    }
    return _commitMove(dragId, dropCoord);
  }

  void cancelDrag() {
    if (_draggingPieceId == null && _dragHoverCoord == null) return;
    _draggingPieceId = null;
    _dragHoverCoord = null;
    notifyListeners();
  }

  /// Handles tap on a board cell. Returns true if a game move was made.
  bool handleCellTap(CellCoord coord) {
    final tappedPiece = pieceAt(coord);

    // If a movable piece was selected for tap-to-move:
    if (_selectedPieceId != null) {
      final selected = pieceById(_selectedPieceId!);
      if (selected != null) {
        if (tappedPiece == null && canPlacePieceAt(selected.id, coord)) {
          _selectedPieceId = null;
          return _commitMove(selected.id, coord);
        }
        if (tappedPiece?.id == selected.id) {
          _selectedPieceId = null;
          if (selected.rotatable) {
            return rotatePiece(selected.id);
          }
          notifyListeners();
          return false;
        }
      }
      _selectedPieceId = null;
    }

    if (tappedPiece == null) {
      notifyListeners();
      return false;
    }

    if (tappedPiece.rotatable) {
      return rotatePiece(tappedPiece.id);
    }

    if (tappedPiece.movable) {
      _selectedPieceId = tappedPiece.id;
      notifyListeners();
      return false;
    }

    return false;
  }

  bool rotatePiece(String pieceId) {
    final idx = _pieces.indexWhere((p) => p.id == pieceId);
    if (idx == -1 || !_pieces[idx].rotatable) return false;

    _undoStack.add(_BoardSnapshot(List<OpticalPiece>.from(_pieces), _moves));
    _pieces[idx] = _pieces[idx].copyWith(
      orientation: _pieces[idx].orientation.toggled,
    );
    _moves++;
    _activeHint = null;
    _selectedPieceId = null;
    _currentTrace = RayTracer.trace(_level, _pieces);
    notifyListeners();
    return true;
  }

  bool _commitMove(String pieceId, CellCoord destination) {
    final idx = _pieces.indexWhere((p) => p.id == pieceId);
    if (idx == -1 || !canPlacePieceAt(pieceId, destination)) return false;

    _undoStack.add(_BoardSnapshot(List<OpticalPiece>.from(_pieces), _moves));
    _pieces[idx] = _pieces[idx].copyWith(coord: destination);
    _moves++;
    _activeHint = null;
    _selectedPieceId = null;
    _currentTrace = RayTracer.trace(_level, _pieces);
    notifyListeners();
    return true;
  }

  bool undo() {
    if (_undoStack.isEmpty) return false;
    final snap = _undoStack.removeLast();
    _pieces = snap.pieces;
    _moves = snap.moves;
    _selectedPieceId = null;
    _draggingPieceId = null;
    _dragHoverCoord = null;
    _activeHint = null;
    _currentTrace = RayTracer.trace(_level, _pieces);
    notifyListeners();
    return true;
  }

  void reset() {
    _loadLevelInternal(_level);
    notifyListeners();
  }

  CellCoord? _findOpenCellAvoiding(Set<CellCoord> avoid) {
    for (int r = 0; r < _level.rows; r++) {
      for (int c = 0; c < _level.cols; c++) {
        final coord = CellCoord(r, c);
        if (_level.isStaticBlockedForPlacement(coord)) continue;
        if (pieceAt(coord) != null) continue;
        if (avoid.contains(coord)) continue;
        return coord;
      }
    }
    for (int r = 0; r < _level.rows; r++) {
      for (int c = 0; c < _level.cols; c++) {
        final coord = CellCoord(r, c);
        if (_level.isStaticBlockedForPlacement(coord)) continue;
        if (pieceAt(coord) != null) continue;
        return coord;
      }
    }
    return null;
  }

  /// Generates a smart, guaranteed-actionable hint for any unsolved board.
  HintSuggestion? requestHint() {
    if (isSolved) return null;

    final solvedPieces = _level.buildSolvedPieces();
    final matchedPieceIds = <String>{};
    final unmatchedGoals = <OpticalPiece>[];

    // 1. Match pieces already satisfied in a compatible solution slot.
    for (final goal in solvedPieces) {
      final exact = _pieces.where((p) =>
          !matchedPieceIds.contains(p.id) &&
          p.sameSpecAs(goal) &&
          p.coord == goal.coord &&
          (!p.rotatable || p.orientation == goal.orientation));
      if (exact.isNotEmpty) {
        matchedPieceIds.add(exact.first.id);
      } else {
        unmatchedGoals.add(goal);
      }
    }

    // 2. Prefer a piece already on the right tile that only needs rotation.
    for (final goal in unmatchedGoals) {
      final sameCell = _pieces.where((p) =>
          !matchedPieceIds.contains(p.id) &&
          p.sameSpecAs(goal) &&
          p.coord == goal.coord &&
          p.rotatable &&
          p.orientation != goal.orientation);
      if (sameCell.isNotEmpty) {
        final piece = sameCell.first;
        _activeHint = HintSuggestion(
          pieceId: piece.id,
          pieceKind: piece.kind,
          fromRow: piece.coord.row,
          fromCol: piece.coord.col,
          toRow: goal.coord.row,
          toCol: goal.coord.col,
          targetOrientation: goal.orientation,
          needsMove: false,
          needsRotate: true,
          message: 'Нажмите на выделенную деталь, чтобы повернуть её.',
        );
        notifyListeners();
        return _activeHint;
      }
    }

    // 3. Suggest moving a matching movable piece into an UNOCCUPIED goal cell.
    for (final goal in unmatchedGoals) {
      if (pieceAt(goal.coord) != null) continue;
      final candidates = _pieces.where(
        (p) => !matchedPieceIds.contains(p.id) && p.sameSpecAs(goal) && p.movable,
      );
      if (candidates.isNotEmpty) {
        final piece = candidates.first;
        final needsRot = piece.rotatable && piece.orientation != goal.orientation;
        _activeHint = HintSuggestion(
          pieceId: piece.id,
          pieceKind: piece.kind,
          fromRow: piece.coord.row,
          fromCol: piece.coord.col,
          toRow: goal.coord.row,
          toCol: goal.coord.col,
          targetOrientation: piece.rotatable ? goal.orientation : null,
          needsMove: true,
          needsRotate: needsRot,
          message: needsRot
              ? 'Перетащите выделенную деталь по стрелке и поверните её.'
              : 'Перетащите выделенную деталь в подсвеченную клетку.',
        );
        notifyListeners();
        return _activeHint;
      }
    }

    // 4. If all goal cells are temporarily blocked by misplaced movable pieces,
    //    suggest clearing one blocker to a free cell.
    final goalCoords = {for (final g in unmatchedGoals) g.coord};
    for (final goal in unmatchedGoals) {
      final blocker = pieceAt(goal.coord);
      if (blocker != null && blocker.movable && !matchedPieceIds.contains(blocker.id)) {
        final freeCell = _findOpenCellAvoiding(goalCoords);
        if (freeCell != null) {
          _activeHint = HintSuggestion(
            pieceId: blocker.id,
            pieceKind: blocker.kind,
            fromRow: blocker.coord.row,
            fromCol: blocker.coord.col,
            toRow: freeCell.row,
            toCol: freeCell.col,
            targetOrientation: blocker.rotatable ? blocker.orientation : null,
            needsMove: true,
            needsRotate: false,
            message: 'Освободите клетку: перетащите выделенную деталь по стрелке.',
          );
          notifyListeners();
          return _activeHint;
        }
      }
    }

    // 5. Fallback: pick any movable piece whose current cell differs from its own solution cell.
    for (final goal in unmatchedGoals) {
      final exactIdPiece = pieceById(goal.id);
      if (exactIdPiece != null && exactIdPiece.rotatable && exactIdPiece.orientation != goal.orientation) {
        _activeHint = HintSuggestion(
          pieceId: exactIdPiece.id,
          pieceKind: exactIdPiece.kind,
          fromRow: exactIdPiece.coord.row,
          fromCol: exactIdPiece.coord.col,
          toRow: exactIdPiece.coord.row,
          toCol: exactIdPiece.coord.col,
          targetOrientation: goal.orientation,
          needsMove: false,
          needsRotate: true,
          message: 'Нажмите на выделенную деталь, чтобы повернуть её.',
        );
        notifyListeners();
        return _activeHint;
      }
    }

    return null;
  }

  /// Automatically performs one step of the currently displayed hint.
  bool applyActiveHint() {
    final hint = _activeHint;
    if (hint == null || isSolved) return false;
    final piece = pieceById(hint.pieceId);
    if (piece == null) {
      clearHint();
      return false;
    }

    if (hint.needsMove) {
      final dest = CellCoord(hint.toRow, hint.toCol);
      if (canPlacePieceAt(piece.id, dest)) {
        final moved = _commitMove(piece.id, dest);
        if (moved && hint.needsRotate && piece.rotatable) {
          // Immediately highlight the rotation step so player sees it or can apply again.
          requestHint();
        }
        return moved;
      }
    } else if (hint.needsRotate && piece.rotatable) {
      return rotatePiece(piece.id);
    }
    return false;
  }

  void clearHint() {
    if (_activeHint == null) return;
    _activeHint = null;
    notifyListeners();
  }
}
