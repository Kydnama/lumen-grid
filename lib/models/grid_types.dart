enum Direction {
  up,
  right,
  down,
  left;

  int get dRow {
    switch (this) {
      case Direction.up:
        return -1;
      case Direction.right:
        return 0;
      case Direction.down:
        return 1;
      case Direction.left:
        return 0;
    }
  }

  int get dCol {
    switch (this) {
      case Direction.up:
        return 0;
      case Direction.right:
        return 1;
      case Direction.down:
        return 0;
      case Direction.left:
        return -1;
    }
  }

  Direction get opposite {
    switch (this) {
      case Direction.up:
        return Direction.down;
      case Direction.right:
        return Direction.left;
      case Direction.down:
        return Direction.up;
      case Direction.left:
        return Direction.right;
    }
  }
}

enum BeamColor {
  gold,
  cyan,
  magenta;

  String get labelRu {
    switch (this) {
      case BeamColor.gold:
        return 'Золотой';
      case BeamColor.cyan:
        return 'Голубой';
      case BeamColor.magenta:
        return 'Розовый';
    }
  }
}

/// Diagonal orientation for mirrors and splitters.
/// [slash] = `/` (bottom-left to top-right)
/// [backslash] = `\` (top-left to bottom-right)
enum MirrorOrientation {
  slash,
  backslash;

  MirrorOrientation get toggled =>
      this == MirrorOrientation.slash
          ? MirrorOrientation.backslash
          : MirrorOrientation.slash;

  Direction reflect(Direction incoming) {
    if (this == MirrorOrientation.slash) {
      switch (incoming) {
        case Direction.right:
          return Direction.up;
        case Direction.up:
          return Direction.right;
        case Direction.left:
          return Direction.down;
        case Direction.down:
          return Direction.left;
      }
    } else {
      switch (incoming) {
        case Direction.right:
          return Direction.down;
        case Direction.down:
          return Direction.right;
        case Direction.left:
          return Direction.up;
        case Direction.up:
          return Direction.left;
      }
    }
  }
}

class CellCoord {
  final int row;
  final int col;

  const CellCoord(this.row, this.col);

  CellCoord step(Direction dir) => CellCoord(row + dir.dRow, col + dir.dCol);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CellCoord && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row, $col)';
}

enum PieceKind {
  mirror,
  splitter,
  filter,
}
