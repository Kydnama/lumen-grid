import 'grid_types.dart';

class EmitterDef {
  final String id;
  final CellCoord coord;
  final Direction direction;
  final BeamColor color;

  const EmitterDef({
    required this.id,
    required this.coord,
    required this.direction,
    this.color = BeamColor.gold,
  });
}

class TargetDef {
  final String id;
  final CellCoord coord;
  /// When null, any beam color activates this crystal.
  final BeamColor? requiredColor;

  const TargetDef({
    required this.id,
    required this.coord,
    this.requiredColor,
  });
}

class PortalDef {
  final int pairId;
  final CellCoord a;
  final CellCoord b;

  const PortalDef({
    required this.pairId,
    required this.a,
    required this.b,
  });
}

class OpticalPiece {
  final String id;
  final PieceKind kind;
  final CellCoord coord;
  final MirrorOrientation orientation;
  final bool movable;
  final bool rotatable;
  final BeamColor? filterColor;

  const OpticalPiece({
    required this.id,
    required this.kind,
    required this.coord,
    this.orientation = MirrorOrientation.slash,
    this.movable = false,
    this.rotatable = true,
    this.filterColor,
  });

  OpticalPiece copyWith({
    CellCoord? coord,
    MirrorOrientation? orientation,
  }) {
    return OpticalPiece(
      id: id,
      kind: kind,
      coord: coord ?? this.coord,
      orientation: orientation ?? this.orientation,
      movable: movable,
      rotatable: rotatable,
      filterColor: filterColor,
    );
  }

  /// Whether two pieces are functionally interchangeable for hints and matching.
  bool sameSpecAs(OpticalPiece other) {
    return kind == other.kind &&
        movable == other.movable &&
        rotatable == other.rotatable &&
        filterColor == other.filterColor;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpticalPiece &&
          id == other.id &&
          kind == other.kind &&
          coord == other.coord &&
          orientation == other.orientation &&
          movable == other.movable &&
          rotatable == other.rotatable &&
          filterColor == other.filterColor;

  @override
  int get hashCode =>
      Object.hash(id, kind, coord, orientation, movable, rotatable, filterColor);
}
