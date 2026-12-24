import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../engine/game_controller.dart';
import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';
import '../models/progress.dart';
import '../models/ray_result.dart';
import '../theme/app_theme.dart';

class LaserBoard extends StatefulWidget {
  final GameController controller;
  final VoidCallback? onPieceInteract;
  final VoidCallback? onPieceMove;
  final VoidCallback? onInvalidDrop;

  const LaserBoard({
    super.key,
    required this.controller,
    this.onPieceInteract,
    this.onPieceMove,
    this.onInvalidDrop,
  });

  @override
  State<LaserBoard> createState() => _LaserBoardState();
}

class _LaserBoardState extends State<LaserBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  String? _pointerPieceId;
  CellCoord? _pointerOriginCoord;
  Offset? _pointerDownPos;
  Offset? _dragPos;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  CellCoord? _coordForOffset(Offset pos, double cellSize, LevelDefinition level) {
    final col = (pos.dx / cellSize).floor();
    final row = (pos.dy / cellSize).floor();
    final coord = CellCoord(row, col);
    return level.inBounds(coord) ? coord : null;
  }

  void _handlePointerDown(PointerDownEvent event, double cellSize) {
    final level = widget.controller.level;
    final coord = _coordForOffset(event.localPosition, cellSize, level);
    if (coord == null) return;
    final piece = widget.controller.pieceAt(coord);
    _pointerOriginCoord = coord;
    _pointerDownPos = event.localPosition;
    _pointerPieceId = (piece != null && piece.movable) ? piece.id : null;
    _dragPos = event.localPosition;
    _isDragging = false;
  }

  void _handlePointerMove(PointerMoveEvent event, double cellSize) {
    if (_pointerPieceId == null || _pointerDownPos == null) return;
    final delta = (event.localPosition - _pointerDownPos!).distance;
    if (!_isDragging && delta > 9.0) {
      _isDragging = true;
      widget.controller.beginDrag(_pointerPieceId!);
    }
    if (_isDragging) {
      setState(() {
        _dragPos = event.localPosition;
      });
      final hover = _coordForOffset(
        event.localPosition,
        cellSize,
        widget.controller.level,
      );
      widget.controller.updateDragHover(hover);
    }
  }

  void _handlePointerUp(PointerUpEvent event, double cellSize) {
    final level = widget.controller.level;
    if (_isDragging) {
      final drop = _coordForOffset(event.localPosition, cellSize, level);
      final moved = widget.controller.endDrag(drop);
      if (moved) {
        (widget.onPieceMove ?? widget.onPieceInteract)?.call();
      } else if (drop != null && drop != _pointerOriginCoord) {
        widget.onInvalidDrop?.call();
      }
    } else if (_pointerOriginCoord != null) {
      final upCoord = _coordForOffset(event.localPosition, cellSize, level);
      if (upCoord == _pointerOriginCoord) {
        final acted = widget.controller.handleCellTap(upCoord!);
        if (acted) {
          widget.onPieceInteract?.call();
        }
      }
    }
    _clearPointer();
  }

  void _handlePointerCancel(PointerCancelEvent event) {
    if (_isDragging) {
      widget.controller.cancelDrag();
    }
    _clearPointer();
  }

  void _clearPointer() {
    if (_isDragging || _dragPos != null) {
      setState(() {
        _isDragging = false;
        _dragPos = null;
      });
    }
    _pointerPieceId = null;
    _pointerOriginCoord = null;
    _pointerDownPos = null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final level = widget.controller.level;
        final trace = widget.controller.displayTrace;

        return AspectRatio(
          aspectRatio: level.cols / level.rows,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.boardFrame,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: trace.isSolved
                    ? AppTheme.emerald.withValues(alpha: 0.75)
                    : AppTheme.tileEmptyBorder.withValues(alpha: 0.8),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: (trace.isSolved ? AppTheme.emerald : AppTheme.cyan)
                      .withValues(alpha: trace.isSolved ? 0.25 : 0.08),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cellSize = constraints.maxWidth / level.cols;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _handlePointerDown(e, cellSize),
                    onPointerMove: (e) => _handlePointerMove(e, cellSize),
                    onPointerUp: (e) => _handlePointerUp(e, cellSize),
                    onPointerCancel: _handlePointerCancel,
                    child: AnimatedBuilder(
                      animation: _animController,
                      builder: (context, _) {
                        return CustomPaint(
                          size: Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          ),
                          painter: _OpticalBoardPainter(
                            level: level,
                            pieces: widget.controller.pieces,
                            trace: trace,
                            phase: _animController.value,
                            selectedPieceId: widget.controller.selectedPieceId,
                            draggingPieceId: widget.controller.draggingPieceId,
                            dragHoverCoord: widget.controller.dragHoverCoord,
                            dragPointer: _isDragging ? _dragPos : null,
                            activeHint: widget.controller.activeHint,
                            canPlaceFn: widget.controller.canPlacePieceAt,
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _OpticalBoardPainter extends CustomPainter {
  final LevelDefinition level;
  final List<OpticalPiece> pieces;
  final RayTraceResult trace;
  final double phase;
  final String? selectedPieceId;
  final String? draggingPieceId;
  final CellCoord? dragHoverCoord;
  final Offset? dragPointer;
  final HintSuggestion? activeHint;
  final bool Function(String pieceId, CellCoord coord) canPlaceFn;

  const _OpticalBoardPainter({
    required this.level,
    required this.pieces,
    required this.trace,
    required this.phase,
    required this.selectedPieceId,
    required this.draggingPieceId,
    required this.dragHoverCoord,
    required this.dragPointer,
    required this.activeHint,
    required this.canPlaceFn,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = size.width / level.cols;
    final activeMovePieceId = draggingPieceId ?? selectedPieceId;

    // 1. Draw tiles (empty, wall, void)
    for (int r = 0; r < level.rows; r++) {
      for (int c = 0; c < level.cols; c++) {
        final coord = CellCoord(r, c);
        final rect = Rect.fromLTWH(
          c * cellSize,
          r * cellSize,
          cellSize,
          cellSize,
        );
        final inner = rect.deflate(cellSize * 0.055);
        final rrect = RRect.fromRectAndRadius(
          inner,
          Radius.circular(cellSize * 0.16),
        );

        if (level.walls.contains(coord)) {
          _drawWallTile(canvas, rrect, inner);
        } else if (level.voids.contains(coord)) {
          _drawVoidTile(canvas, rrect, inner);
        } else {
          final isDropCandidate = activeMovePieceId != null &&
              canPlaceFn(activeMovePieceId, coord);
          final isHover = dragHoverCoord == coord && isDropCandidate;
          _drawEmptyTile(canvas, rrect, isDropCandidate, isHover);
        }
      }
    }

    // 2. Draw portals
    for (final portal in level.portals) {
      _drawPortal(canvas, portal.a, portal.pairId, cellSize);
      _drawPortal(canvas, portal.b, portal.pairId, cellSize);
    }

    // 3. Draw laser beams & sparks beneath floating dragged piece
    _drawLaserBeams(canvas, cellSize);

    // 4. Draw emitters
    for (final emitter in level.emitters) {
      _drawEmitter(canvas, emitter, cellSize);
    }

    // 5. Draw target crystals
    for (final target in level.targets) {
      final isLit = trace.litTargetIds.contains(target.id);
      final isWrongColor = trace.wrongColorTargetIds.contains(target.id);
      _drawTarget(canvas, target, cellSize, isLit, isWrongColor);
    }

    // 6. Draw optical pieces on the board
    OpticalPiece? floatingPiece;
    for (final piece in pieces) {
      if (piece.id == draggingPieceId) {
        floatingPiece = piece;
        // Draw subtle ghost at hovered valid cell so live raytrace feels grounded
        if (dragHoverCoord != null && canPlaceFn(piece.id, dragHoverCoord!)) {
          final hoverCenter = Offset(
            (dragHoverCoord!.col + 0.5) * cellSize,
            (dragHoverCoord!.row + 0.5) * cellSize,
          );
          _drawPiece(
            canvas,
            piece,
            hoverCenter,
            cellSize,
            isSelected: false,
            opacity: 0.45,
          );
        }
        continue;
      }
      final center = Offset(
        (piece.coord.col + 0.5) * cellSize,
        (piece.coord.row + 0.5) * cellSize,
      );
      _drawPiece(
        canvas,
        piece,
        center,
        cellSize,
        isSelected: piece.id == selectedPieceId,
      );
    }

    // 7. Draw hint overlay if active
    if (activeHint != null) {
      _drawHintOverlay(canvas, activeHint!, cellSize);
    }

    // 8. Draw floating dragged piece under finger
    if (floatingPiece != null && dragPointer != null) {
      _drawPiece(
        canvas,
        floatingPiece,
        dragPointer! + Offset(0, -cellSize * 0.12),
        cellSize * 1.12,
        isSelected: true,
        opacity: 0.95,
      );
    }
  }

  void _drawEmptyTile(
    Canvas canvas,
    RRect rrect,
    bool isDropCandidate,
    bool isHover,
  ) {
    final fill = Paint()
      ..color = isHover
          ? AppTheme.cyan.withValues(alpha: 0.22)
          : AppTheme.tileEmpty;
    canvas.drawRRect(rrect, fill);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isHover ? 2.0 : (isDropCandidate ? 1.3 : 0.9)
      ..color = isHover
          ? AppTheme.cyan
          : isDropCandidate
              ? AppTheme.cyan.withValues(alpha: 0.45)
              : AppTheme.tileEmptyBorder.withValues(alpha: 0.65);
    canvas.drawRRect(rrect, border);
  }

  void _drawWallTile(Canvas canvas, RRect rrect, Rect inner) {
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF232F4D), AppTheme.tileWall],
      ).createShader(inner);
    canvas.drawRRect(rrect, fill);

    // Subtle diagonal machined texture
    canvas.save();
    canvas.clipRRect(rrect);
    final stripePaint = Paint()
      ..color = const Color(0xFF33436B).withValues(alpha: 0.3)
      ..strokeWidth = 1.4;
    final step = inner.width * 0.28;
    for (double d = -inner.height; d < inner.width + inner.height; d += step) {
      canvas.drawLine(
        Offset(inner.left + d, inner.top),
        Offset(inner.left + d - inner.height, inner.bottom),
        stripePaint,
      );
    }
    canvas.restore();

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppTheme.tileWallBevel.withValues(alpha: 0.75);
    canvas.drawRRect(rrect, border);
  }

  void _drawVoidTile(Canvas canvas, RRect rrect, Rect inner) {
    final fill = Paint()..color = AppTheme.tileVoid;
    canvas.drawRRect(rrect, fill);

    final dotPaint = Paint()
      ..color = AppTheme.tileEmptyBorder.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(rrect.deflate(inner.width * 0.14), dotPaint);

    // Small X-glass shimmer inside void
    final c = inner.center;
    final r = inner.width * 0.14;
    final xPaint = Paint()
      ..color = AppTheme.textMuted.withValues(alpha: 0.28)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(-r, -r), c + Offset(r, r), xPaint);
    canvas.drawLine(c + Offset(r, -r), c + Offset(-r, r), xPaint);
  }

  void _drawPortal(
    Canvas canvas,
    CellCoord coord,
    int pairId,
    double cellSize,
  ) {
    final center = Offset(
      (coord.col + 0.5) * cellSize,
      (coord.row + 0.5) * cellSize,
    );
    final color = AppTheme.portalColor(pairId);
    final radius = cellSize * 0.34;

    // Outer ambient glow
    final glow = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, radius * 1.1, glow);

    // Dark vortex core
    canvas.drawCircle(
      center,
      radius * 0.82,
      Paint()..color = AppTheme.bgDeep,
    );

    // Animated rotating arcs
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cellSize * 0.065
      ..strokeCap = StrokeCap.round;
    final angle = phase * math.pi * 2;
    final rect = Rect.fromCircle(center: center, radius: radius * 0.85);
    canvas.drawArc(rect, angle, math.pi * 0.72, false, arcPaint);
    canvas.drawArc(rect, angle + math.pi, math.pi * 0.72, false, arcPaint);

    final innerRect = Rect.fromCircle(center: center, radius: radius * 0.5);
    final innerArc = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = cellSize * 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(innerRect, -angle * 1.5, math.pi * 1.2, false, innerArc);
  }

  void _drawLaserBeams(Canvas canvas, double cellSize) {
    for (final seg in trace.segments) {
      final p1 = Offset(seg.x1 * cellSize, seg.y1 * cellSize);
      final p2 = Offset(seg.x2 * cellSize, seg.y2 * cellSize);
      final base = AppTheme.beamColor(seg.color);
      final glowColor = AppTheme.beamGlowColor(seg.color);

      // Wide outer bloom
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = glowColor.withValues(alpha: 0.42)
          ..strokeWidth = cellSize * 0.22
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );

      // Mid laser body
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = base
          ..strokeWidth = cellSize * 0.09
          ..strokeCap = StrokeCap.round,
      );

      // Hot core
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..strokeWidth = cellSize * 0.036
          ..strokeCap = StrokeCap.round,
      );

      // Animated energy pulse gliding along beam direction
      final t = (phase * 2.0) % 1.0;
      final pulsePos = Offset.lerp(p1, p2, t)!;
      canvas.drawCircle(
        pulsePos,
        cellSize * 0.06,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    // Sparks at reflection/impact vertices
    final sparkPulse = 0.8 + 0.25 * math.sin(phase * math.pi * 4);
    for (final spark in trace.sparks) {
      final pos = Offset(spark.x * cellSize, spark.y * cellSize);
      final base = AppTheme.beamColor(spark.color);
      canvas.drawCircle(
        pos,
        cellSize * 0.11 * sparkPulse,
        Paint()
          ..color = base.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        pos,
        cellSize * 0.045,
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawEmitter(Canvas canvas, EmitterDef emitter, double cellSize) {
    final center = Offset(
      (emitter.coord.col + 0.5) * cellSize,
      (emitter.coord.row + 0.5) * cellSize,
    );
    final color = AppTheme.beamColor(emitter.color);
    final r = cellSize * 0.34;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    double angle = 0;
    switch (emitter.direction) {
      case Direction.right:
        angle = 0;
      case Direction.down:
        angle = math.pi / 2;
      case Direction.left:
        angle = math.pi;
      case Direction.up:
        angle = -math.pi / 2;
    }
    canvas.rotate(angle);

    // Nozzle barrel
    final nozzle = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, -r * 0.36, r * 1.15, r * 0.72),
      Radius.circular(r * 0.2),
    );
    canvas.drawRRect(nozzle, Paint()..color = const Color(0xFF334267));
    canvas.drawRRect(
      nozzle,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Emitter housing
    canvas.drawCircle(
      Offset.zero,
      r * 0.82,
      Paint()..color = const Color(0xFF1F2A46),
    );
    canvas.drawCircle(
      Offset.zero,
      r * 0.82,
      Paint()
        ..color = const Color(0xFF536694)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Glowing energy core
    canvas.drawCircle(
      Offset.zero,
      r * 0.48,
      Paint()
        ..color = color.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(Offset.zero, r * 0.36, Paint()..color = color);
    canvas.drawCircle(Offset.zero, r * 0.16, Paint()..color = Colors.white);

    canvas.restore();
  }

  void _drawTarget(
    Canvas canvas,
    TargetDef target,
    double cellSize,
    bool isLit,
    bool isWrongColor,
  ) {
    final center = Offset(
      (target.coord.col + 0.5) * cellSize,
      (target.coord.row + 0.5) * cellSize,
    );
    final reqColor = AppTheme.beamColor(target.requiredColor ?? BeamColor.gold);
    final r = cellSize * 0.33;
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 2);

    // Corner targeting brackets so crystals are always unmistakably visible
    // as the level's goal targets (even when unlit after Reset).
    final bHalf = cellSize * 0.38;
    final bLen = cellSize * 0.14;
    final bracketPaint = Paint()
      ..color = isLit
          ? AppTheme.emerald.withValues(alpha: 0.9)
          : reqColor.withValues(alpha: 0.55 + 0.25 * pulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = cellSize * 0.042
      ..strokeCap = StrokeCap.round;

    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final corner = center + Offset(sx * bHalf, sy * bHalf);
        canvas.drawLine(corner, corner + Offset(-sx * bLen, 0), bracketPaint);
        canvas.drawLine(corner, corner + Offset(0, -sy * bLen), bracketPaint);
      }
    }

    // Radiant halo when energized, or gentle target beacon when waiting
    if (isLit) {
      canvas.drawCircle(
        center,
        r * (1.25 + 0.25 * pulse),
        Paint()
          ..color = reqColor.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(
        center,
        r * (1.12 + 0.18 * pulse),
        Paint()
          ..color = AppTheme.emerald.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    } else if (isWrongColor) {
      canvas.drawCircle(
        center,
        r * (1.1 + 0.15 * pulse),
        Paint()
          ..color = const Color(0xFFFF5252).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    } else {
      // Soft pulsing beacon around unlit target crystal
      canvas.drawCircle(
        center,
        r * (0.95 + 0.22 * pulse),
        Paint()
          ..color = reqColor.withValues(alpha: 0.35 * (1 - pulse * 0.5))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Diamond crystal shape (clearly filled even when unlit)
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r * 0.86, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r * 0.86, center.dy)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = isLit
            ? reqColor.withValues(alpha: 0.96)
            : reqColor.withValues(alpha: 0.34),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = isLit ? Colors.white : reqColor.withValues(alpha: 0.95)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLit ? 2.4 : 2.1,
    );

    // Inner crystal facet
    final inner = Path()
      ..moveTo(center.dx, center.dy - r * 0.48)
      ..lineTo(center.dx + r * 0.42, center.dy)
      ..lineTo(center.dx, center.dy + r * 0.48)
      ..lineTo(center.dx - r * 0.42, center.dy)
      ..close();
    canvas.drawPath(
      inner,
      Paint()
        ..color = isLit
            ? Colors.white.withValues(alpha: 0.95)
            : reqColor.withValues(alpha: 0.62),
    );
  }

  void _drawPiece(
    Canvas canvas,
    OpticalPiece piece,
    Offset center,
    double cellSize, {
    required bool isSelected,
    double opacity = 1.0,
  }) {
    final half = cellSize * 0.39;
    final frameRect = Rect.fromCenter(
      center: center,
      width: half * 2,
      height: half * 2,
    );
    final frameRRect = RRect.fromRectAndRadius(
      frameRect,
      Radius.circular(cellSize * 0.15),
    );

    // Pedestal style communicates capabilities instantly:
    // - Movable: luminous cyan border + corner grip dots
    // - Rotatable-only: warm gold/amber ring
    // - Fixed: muted dark gunmetal plate with rivets
    final Color frameStroke;
    final Color frameFill;
    if (isSelected) {
      frameStroke = Colors.white;
      frameFill = AppTheme.cyan.withValues(alpha: 0.22 * opacity);
    } else if (piece.movable) {
      frameStroke = AppTheme.cyan.withValues(alpha: 0.85 * opacity);
      frameFill = const Color(0xFF1F304D).withValues(alpha: 0.88 * opacity);
    } else if (piece.rotatable) {
      frameStroke = AppTheme.gold.withValues(alpha: 0.72 * opacity);
      frameFill = const Color(0xFF242B44).withValues(alpha: 0.85 * opacity);
    } else {
      frameStroke = const Color(0xFF4C5B80).withValues(alpha: 0.75 * opacity);
      frameFill = const Color(0xFF151C2F).withValues(alpha: 0.9 * opacity);
    }

    canvas.drawRRect(frameRRect, Paint()..color = frameFill);
    canvas.drawRRect(
      frameRRect,
      Paint()
        ..color = frameStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 2.4 : (piece.movable ? 1.8 : 1.4),
    );

    // Capability corner markers
    if (piece.movable) {
      final dotPaint = Paint()
        ..color = AppTheme.cyan.withValues(alpha: 0.85 * opacity);
      final d = half * 0.74;
      for (final ox in [-d, d]) {
        for (final oy in [-d, d]) {
          canvas.drawCircle(center + Offset(ox, oy), cellSize * 0.032, dotPaint);
        }
      }
    } else if (!piece.rotatable) {
      // Steel rivets for fixed pieces
      final rivet = Paint()
        ..color = const Color(0xFF6E7FA8).withValues(alpha: 0.8 * opacity);
      final d = half * 0.72;
      for (final ox in [-d, d]) {
        for (final oy in [-d, d]) {
          canvas.drawCircle(center + Offset(ox, oy), cellSize * 0.028, rivet);
        }
      }
    }

    // Draw the optical element itself
    switch (piece.kind) {
      case PieceKind.mirror:
        _drawMirrorBlade(canvas, center, cellSize, piece.orientation, opacity);
      case PieceKind.splitter:
        _drawSplitterPrism(canvas, center, cellSize, piece.orientation, opacity);
      case PieceKind.filter:
        _drawColorFilter(
          canvas,
          center,
          cellSize,
          piece.filterColor ?? BeamColor.cyan,
          opacity,
        );
    }
  }

  void _drawMirrorBlade(
    Canvas canvas,
    Offset center,
    double cellSize,
    MirrorOrientation orientation,
    double opacity,
  ) {
    final len = cellSize * 0.27;
    final p1 = orientation == MirrorOrientation.slash
        ? center + Offset(-len, len)
        : center + Offset(-len, -len);
    final p2 = orientation == MirrorOrientation.slash
        ? center + Offset(len, -len)
        : center + Offset(len, len);

    // Mirror backing shadow
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = const Color(0xFF7DA3D9).withValues(alpha: 0.45 * opacity)
        ..strokeWidth = cellSize * 0.13
        ..strokeCap = StrokeCap.round,
    );
    // Polished reflective glass edge
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = const Color(0xFFEAF4FF).withValues(alpha: opacity)
        ..strokeWidth = cellSize * 0.065
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSplitterPrism(
    Canvas canvas,
    Offset center,
    double cellSize,
    MirrorOrientation orientation,
    double opacity,
  ) {
    final r = cellSize * 0.25;
    // Translucent glass diamond housing
    final diamond = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = AppTheme.cyan.withValues(alpha: 0.16 * opacity),
    );
    canvas.drawPath(
      diamond,
      Paint()
        ..color = const Color(0xFFA6F2FF).withValues(alpha: 0.72 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Semi-reflective diagonal vane
    final len = cellSize * 0.26;
    final p1 = orientation == MirrorOrientation.slash
        ? center + Offset(-len, len)
        : center + Offset(-len, -len);
    final p2 = orientation == MirrorOrientation.slash
        ? center + Offset(len, -len)
        : center + Offset(len, len);

    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = AppTheme.cyan.withValues(alpha: 0.9 * opacity)
        ..strokeWidth = cellSize * 0.06
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      center,
      cellSize * 0.055,
      Paint()..color = Colors.white.withValues(alpha: 0.9 * opacity),
    );
  }

  void _drawColorFilter(
    Canvas canvas,
    Offset center,
    double cellSize,
    BeamColor color,
    double opacity,
  ) {
    final c = AppTheme.beamColor(color);
    final r = cellSize * 0.24;

    canvas.drawCircle(
      center,
      r * 1.1,
      Paint()
        ..color = c.withValues(alpha: 0.3 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()..color = c.withValues(alpha: 0.35 * opacity),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = c.withValues(alpha: 0.95 * opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cellSize * 0.065,
    );
    canvas.drawCircle(
      center,
      r * 0.38,
      Paint()..color = Colors.white.withValues(alpha: 0.88 * opacity),
    );
  }

  void _drawHintOverlay(
    Canvas canvas,
    HintSuggestion hint,
    double cellSize,
  ) {
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 4);
    final fromCenter = Offset(
      (hint.fromCol + 0.5) * cellSize,
      (hint.fromRow + 0.5) * cellSize,
    );
    final toCenter = Offset(
      (hint.toCol + 0.5) * cellSize,
      (hint.toRow + 0.5) * cellSize,
    );

    // Vivid emerald spotlight around the source piece (contrasts with gold & cyan)
    canvas.drawCircle(
      fromCenter,
      cellSize * (0.45 + 0.06 * pulse),
      Paint()
        ..color = AppTheme.emerald.withValues(alpha: 0.32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      fromCenter,
      cellSize * (0.44 + 0.04 * pulse),
      Paint()
        ..color = AppTheme.emerald
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    if (hint.needsMove) {
      // Destination highlight box
      final destRect = Rect.fromCenter(
        center: toCenter,
        width: cellSize * 0.86,
        height: cellSize * 0.86,
      );
      final destRRect = RRect.fromRectAndRadius(
        destRect,
        Radius.circular(cellSize * 0.16),
      );
      canvas.drawRRect(
        destRRect,
        Paint()..color = AppTheme.emerald.withValues(alpha: 0.22 + 0.12 * pulse),
      );
      canvas.drawRRect(
        destRRect,
        Paint()
          ..color = AppTheme.emerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );

      // Ghost preview of the required angle right inside the destination cell
      if (hint.targetOrientation != null) {
        final len = cellSize * 0.24;
        final o = hint.targetOrientation!;
        final gp1 = o == MirrorOrientation.slash
            ? toCenter + Offset(-len, len)
            : toCenter + Offset(-len, -len);
        final gp2 = o == MirrorOrientation.slash
            ? toCenter + Offset(len, -len)
            : toCenter + Offset(len, len);
        canvas.drawLine(
          gp1,
          gp2,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78)
            ..strokeWidth = cellSize * 0.075
            ..strokeCap = StrokeCap.round,
        );
      }

      // Directional guide line + arrowhead from source to destination
      final vec = toCenter - fromCenter;
      final dist = vec.distance;
      if (dist > 1) {
        final dir = vec / dist;
        final start = fromCenter + dir * (cellSize * 0.36);
        final end = toCenter - dir * (cellSize * 0.32);

        canvas.drawLine(
          start,
          end,
          Paint()
            ..color = AppTheme.emerald.withValues(alpha: 0.4)
            ..strokeWidth = 6.0
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawLine(
          start,
          end,
          Paint()
            ..color = AppTheme.emerald
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round,
        );

        // Arrowhead
        final perp = Offset(-dir.dy, dir.dx);
        final headSize = cellSize * 0.19;
        final tip = end + dir * (cellSize * 0.06);
        final arrow = Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            tip.dx - dir.dx * headSize + perp.dx * headSize * 0.65,
            tip.dy - dir.dy * headSize + perp.dy * headSize * 0.65,
          )
          ..lineTo(
            tip.dx - dir.dx * headSize - perp.dx * headSize * 0.65,
            tip.dy - dir.dy * headSize - perp.dy * headSize * 0.65,
          )
          ..close();
        canvas.drawPath(arrow, Paint()..color = AppTheme.emerald);
      }
    } else if (hint.needsRotate && hint.targetOrientation != null) {
      // Show target orientation ghost directly on the piece to rotate
      final len = cellSize * 0.28;
      final o = hint.targetOrientation!;
      final gp1 = o == MirrorOrientation.slash
          ? fromCenter + Offset(-len, len)
          : fromCenter + Offset(-len, -len);
      final gp2 = o == MirrorOrientation.slash
          ? fromCenter + Offset(len, -len)
          : fromCenter + Offset(len, len);
      canvas.drawLine(
        gp1,
        gp2,
        Paint()
          ..color = AppTheme.emerald.withValues(alpha: 0.85)
          ..strokeWidth = cellSize * 0.08
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OpticalBoardPainter oldDelegate) => true;
}
