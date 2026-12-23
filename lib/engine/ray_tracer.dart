import 'dart:collection';
import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';
import '../models/ray_result.dart';

class _RayKey {
  final CellCoord coord;
  final Direction dir;
  final BeamColor color;

  const _RayKey(this.coord, this.dir, this.color);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _RayKey &&
          coord == other.coord &&
          dir == other.dir &&
          color == other.color;

  @override
  int get hashCode => Object.hash(coord, dir, color);
}

/// Pure, deterministic optical ray-tracing engine.
class RayTracer {
  const RayTracer._();

  static RayTraceResult trace(
    LevelDefinition level,
    List<OpticalPiece> pieces,
  ) {
    final pieceByCoord = <CellCoord, OpticalPiece>{
      for (final p in pieces) p.coord: p,
    };
    final emitterCoords = <CellCoord>{
      for (final e in level.emitters) e.coord,
    };
    final targetByCoord = <CellCoord, TargetDef>{
      for (final t in level.targets) t.coord: t,
    };
    final portalPartner = <CellCoord, CellCoord>{};
    for (final portal in level.portals) {
      portalPartner[portal.a] = portal.b;
      portalPartner[portal.b] = portal.a;
    }

    final segments = <BeamSegment>[];
    final sparks = <SparkPoint>[];
    final litTargets = <String>{};
    final wrongColorTargets = <String>{};

    final visited = <_RayKey>{};
    final queue = Queue<_RayKey>();

    for (final emitter in level.emitters) {
      final key = _RayKey(emitter.coord, emitter.direction, emitter.color);
      if (visited.add(key)) {
        queue.add(key);
      }
    }

    const maxSteps = 2000;
    int steps = 0;

    while (queue.isNotEmpty && steps < maxSteps) {
      steps++;
      final current = queue.removeFirst();
      final from = current.coord;
      final dir = current.dir;
      final color = current.color;

      final startX = from.col + 0.5;
      final startY = from.row + 0.5;
      final next = from.step(dir);

      // Out of bounds: terminate cleanly at outer edge of `from`.
      if (!level.inBounds(next)) {
        final endX = startX + dir.dCol * 0.5;
        final endY = startY + dir.dRow * 0.5;
        segments.add(BeamSegment(
          x1: startX,
          y1: startY,
          x2: endX,
          y2: endY,
          color: color,
        ));
        continue;
      }

      // Wall or emitter housing blocks the beam at the cell boundary.
      if (level.walls.contains(next) || emitterCoords.contains(next)) {
        final endX = startX + dir.dCol * 0.5;
        final endY = startY + dir.dRow * 0.5;
        segments.add(BeamSegment(
          x1: startX,
          y1: startY,
          x2: endX,
          y2: endY,
          color: color,
        ));
        sparks.add(SparkPoint(x: endX, y: endY, color: color));
        continue;
      }

      // Beam reaches center of `next`.
      final endX = next.col + 0.5;
      final endY = next.row + 0.5;
      segments.add(BeamSegment(
        x1: startX,
        y1: startY,
        x2: endX,
        y2: endY,
        color: color,
      ));

      // Check target crystal at `next` (beam passes through crystal).
      final target = targetByCoord[next];
      if (target != null) {
        if (target.requiredColor == null || target.requiredColor == color) {
          litTargets.add(target.id);
        } else {
          wrongColorTargets.add(target.id);
        }
        final cont = _RayKey(next, dir, color);
        if (visited.add(cont)) {
          queue.add(cont);
        }
        continue;
      }

      // Check portal at `next`.
      final partner = portalPartner[next];
      if (partner != null) {
        sparks.add(SparkPoint(x: endX, y: endY, color: color));
        sparks.add(
          SparkPoint(x: partner.col + 0.5, y: partner.row + 0.5, color: color),
        );
        final outKey = _RayKey(partner, dir, color);
        if (visited.add(outKey)) {
          queue.add(outKey);
        }
        continue;
      }

      // Check optical piece at `next`.
      final piece = pieceByCoord[next];
      if (piece != null) {
        switch (piece.kind) {
          case PieceKind.mirror:
            final reflected = piece.orientation.reflect(dir);
            sparks.add(SparkPoint(x: endX, y: endY, color: color));
            final nextKey = _RayKey(next, reflected, color);
            if (visited.add(nextKey)) {
              queue.add(nextKey);
            }
            break;
          case PieceKind.splitter:
            final reflected = piece.orientation.reflect(dir);
            sparks.add(SparkPoint(x: endX, y: endY, color: color));
            final reflectedKey = _RayKey(next, reflected, color);
            if (visited.add(reflectedKey)) {
              queue.add(reflectedKey);
            }
            final straightKey = _RayKey(next, dir, color);
            if (visited.add(straightKey)) {
              queue.add(straightKey);
            }
            break;
          case PieceKind.filter:
            final tinted = piece.filterColor ?? color;
            sparks.add(SparkPoint(x: endX, y: endY, color: tinted));
            final tintedKey = _RayKey(next, dir, tinted);
            if (visited.add(tintedKey)) {
              queue.add(tintedKey);
            }
            break;
        }
        continue;
      }

      // Empty or void cell: beam continues straight.
      final straight = _RayKey(next, dir, color);
      if (visited.add(straight)) {
        queue.add(straight);
      }
    }

    // Remove targets from wrongColorTargets if they ALSO received the right color.
    wrongColorTargets.removeAll(litTargets);

    return RayTraceResult(
      segments: segments,
      sparks: sparks,
      litTargetIds: litTargets,
      wrongColorTargetIds: wrongColorTargets,
      totalTargets: level.targets.length,
    );
  }
}
