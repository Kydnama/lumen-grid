import 'grid_types.dart';

class LevelProgress {
  final int stars; // 0..3
  final int bestMoves;

  const LevelProgress({
    required this.stars,
    required this.bestMoves,
  });

  Map<String, dynamic> toJson() => {
        'stars': stars,
        'bestMoves': bestMoves,
      };

  factory LevelProgress.fromJson(Map<String, dynamic> json) {
    return LevelProgress(
      stars: (json['stars'] as num?)?.toInt() ?? 0,
      bestMoves: (json['bestMoves'] as num?)?.toInt() ?? 0,
    );
  }
}

class HintSuggestion {
  final String pieceId;
  final PieceKind pieceKind;
  final int fromRow;
  final int fromCol;
  final int toRow;
  final int toCol;
  final MirrorOrientation? targetOrientation;
  final bool needsMove;
  final bool needsRotate;
  final String message;

  const HintSuggestion({
    required this.pieceId,
    required this.pieceKind,
    required this.fromRow,
    required this.fromCol,
    required this.toRow,
    required this.toCol,
    this.targetOrientation,
    required this.needsMove,
    required this.needsRotate,
    required this.message,
  });
}
