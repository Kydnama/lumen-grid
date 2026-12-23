import 'grid_types.dart';

class BeamSegment {
  /// Grid-space start coordinates (x = col + 0.5 for center).
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final BeamColor color;

  const BeamSegment({
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.color,
  });
}

class SparkPoint {
  final double x;
  final double y;
  final BeamColor color;

  const SparkPoint({
    required this.x,
    required this.y,
    required this.color,
  });
}

class RayTraceResult {
  final List<BeamSegment> segments;
  final List<SparkPoint> sparks;
  final Set<String> litTargetIds;
  final Set<String> wrongColorTargetIds;
  final int totalTargets;

  const RayTraceResult({
    required this.segments,
    required this.sparks,
    required this.litTargetIds,
    required this.wrongColorTargetIds,
    required this.totalTargets,
  });

  bool get isSolved =>
      totalTargets > 0 && litTargetIds.length == totalTargets;
}
