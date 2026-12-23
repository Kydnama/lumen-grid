import '../models/grid_types.dart';
import '../models/level_definition.dart';
import '../models/piece.dart';

const List<ChapterInfo> kChapters = [
  ChapterInfo(
    id: 1,
    title: 'Отражение',
    subtitle: 'Зеркала, стены и перемещение оптики',
    accent: BeamColor.gold,
  ),
  ChapterInfo(
    id: 2,
    title: 'Расщепление',
    subtitle: 'Призмы, стеклянные проёмы и порталы',
    accent: BeamColor.cyan,
  ),
  ChapterInfo(
    id: 3,
    title: 'Спектр',
    subtitle: 'Цветные фильтры и встречные лучи',
    accent: BeamColor.magenta,
  ),
];

final List<LevelDefinition> kLevels = [
  // ===========================================================================
  // CHAPTER 1 — ОТРАЖЕНИЕ (1–10)
  // ===========================================================================
  LevelDefinition(
    id: 1,
    chapter: 1,
    title: 'Первый луч',
    tip: 'Нажмите на зеркало, чтобы повернуть его и направить луч в кристалл.',
    rows: 5,
    cols: 5,
    parMoves: 1,
    walls: {CellCoord(0, 0), CellCoord(4, 4)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(2, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 2)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 2,
    chapter: 1,
    title: 'Зигзаг',
    tip: 'Соедините два отражения, чтобы провести луч через всё поле.',
    rows: 5,
    cols: 5,
    parMoves: 2,
    walls: {CellCoord(0, 4), CellCoord(4, 0), CellCoord(2, 1), CellCoord(2, 3)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(4, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 2),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 2),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 2),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(4, 2),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 3,
    chapter: 1,
    title: 'Обход стены',
    tip: 'Зеркала с голубой рамкой можно перетаскивать на пустые клетки и вращать нажатием.',
    rows: 5,
    cols: 5,
    parMoves: 2,
    walls: {CellCoord(3, 2), CellCoord(2, 2)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(3, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(1, 3)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(3, 1),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 4,
    chapter: 1,
    title: 'Коридор',
    rows: 5,
    cols: 5,
    parMoves: 3,
    walls: {CellCoord(2, 1), CellCoord(2, 2), CellCoord(2, 3)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(4, 0), direction: Direction.up),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(4, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 3),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(0, 4),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 5,
    chapter: 1,
    title: 'Два кристалла',
    tip: 'Луч проходит сквозь кристаллы — зажгите оба одним лучом!',
    rows: 5,
    cols: 5,
    parMoves: 3,
    walls: {CellCoord(2, 1), CellCoord(2, 2)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(2, 3)),
      TargetDef(id: 't2', coord: CellCoord(4, 1)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 3),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 6,
    chapter: 1,
    title: 'Улитка',
    rows: 5,
    cols: 5,
    parMoves: 4,
    walls: {CellCoord(1, 2), CellCoord(3, 2)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(2, 2)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm3',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 4),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(4, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm3',
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 7,
    chapter: 1,
    title: 'Сквозь лабиринт',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(2, 0),
      CellCoord(4, 2),
      CellCoord(2, 4),
      CellCoord(0, 3),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(5, 0), direction: Direction.up),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(3, 2)),
      TargetDef(id: 't2', coord: CellCoord(1, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 5),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm3',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(3, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm3',
        coord: CellCoord(1, 3),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 8,
    chapter: 1,
    title: 'Двойной рикошет',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(1, 1),
      CellCoord(2, 3),
      CellCoord(3, 3),
      CellCoord(3, 1),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 2), direction: Direction.down),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(4, 1)),
      TargetDef(id: 't2', coord: CellCoord(1, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm3',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(5, 2),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm3',
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 9,
    chapter: 1,
    title: 'Зеркальный крест',
    rows: 6,
    cols: 6,
    parMoves: 5,
    walls: {CellCoord(2, 2), CellCoord(3, 2), CellCoord(4, 3)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(2, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(4, 1)),
      TargetDef(id: 't2', coord: CellCoord(3, 4)),
      TargetDef(id: 't3', coord: CellCoord(2, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 1),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'f2',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 4),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'f3',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 3),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm3',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 5),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(5, 4),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm3',
        coord: CellCoord(2, 3),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 10,
    chapter: 1,
    title: 'Испытание Света',
    rows: 6,
    cols: 6,
    parMoves: 5,
    walls: {
      CellCoord(1, 1),
      CellCoord(2, 1),
      CellCoord(2, 4),
      CellCoord(4, 2),
      CellCoord(4, 4),
      CellCoord(5, 0),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.down),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(3, 2)),
      TargetDef(id: 't2', coord: CellCoord(0, 4)),
      TargetDef(id: 't3', coord: CellCoord(5, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 2),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm3',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 1),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm4',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(3, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm3',
        coord: CellCoord(0, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm4',
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  // ===========================================================================
  // CHAPTER 2 — РАСЩЕПЛЕНИЕ (11–20)
  // ===========================================================================
  LevelDefinition(
    id: 11,
    chapter: 2,
    title: 'Призма',
    tip: 'Полупрозрачная призма расщепляет луч: часть идёт прямо, а часть отражается под 90°.',
    rows: 5,
    cols: 5,
    parMoves: 1,
    walls: {CellCoord(0, 0), CellCoord(4, 4)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(2, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(2, 4)),
      TargetDef(id: 't2', coord: CellCoord(0, 2)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 12,
    chapter: 2,
    title: 'Две ветви',
    rows: 5,
    cols: 5,
    parMoves: 2,
    walls: {CellCoord(1, 1), CellCoord(1, 3)},
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 2), direction: Direction.down),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(4, 0)),
      TargetDef(id: 't2', coord: CellCoord(4, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'f2',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 0),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(0, 4),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 13,
    chapter: 2,
    title: 'Стеклянная пропасть',
    tip: 'Над тёмными проёмами луч проходит свободно, но ставить на них детали нельзя.',
    rows: 5,
    cols: 5,
    parMoves: 2,
    voids: {
      CellCoord(2, 1),
      CellCoord(2, 2),
      CellCoord(2, 3),
      CellCoord(1, 2),
      CellCoord(3, 2),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(4, 0), direction: Direction.up),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 4)),
      TargetDef(id: 't2', coord: CellCoord(2, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 0),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 14,
    chapter: 2,
    title: 'Портал',
    tip: 'Луч, вошедший в портал, выходит из парного портала в том же направлении.',
    rows: 5,
    cols: 5,
    parMoves: 2,
    walls: {
      CellCoord(0, 2),
      CellCoord(1, 2),
      CellCoord(2, 2),
      CellCoord(3, 2),
      CellCoord(4, 2),
    },
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(1, 1), b: CellCoord(3, 3)),
    ],
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(4, 0), direction: Direction.up),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 4)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(3, 4),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 15,
    chapter: 2,
    title: 'Сквозь стену',
    rows: 6,
    cols: 6,
    parMoves: 3,
    walls: {
      CellCoord(0, 2),
      CellCoord(1, 2),
      CellCoord(2, 2),
      CellCoord(3, 2),
      CellCoord(4, 2),
      CellCoord(5, 2),
    },
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(2, 1), b: CellCoord(4, 3)),
    ],
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.down),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(2, 5)),
      TargetDef(id: 't2', coord: CellCoord(4, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 0),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(5, 5),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 4),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(2, 0),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(2, 4),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 16,
    chapter: 2,
    title: 'Каскад призм',
    rows: 6,
    cols: 6,
    parMoves: 3,
    walls: {CellCoord(1, 4), CellCoord(5, 4)},
    voids: {
      CellCoord(1, 2),
      CellCoord(2, 2),
      CellCoord(3, 3),
      CellCoord(3, 4),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 5)),
      TargetDef(id: 't2', coord: CellCoord(3, 5)),
      TargetDef(id: 't3', coord: CellCoord(5, 2)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(5, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(0, 2),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 17,
    chapter: 2,
    title: 'Двойной телепорт',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(2, 0),
      CellCoord(2, 1),
      CellCoord(2, 2),
      CellCoord(2, 3),
      CellCoord(2, 4),
      CellCoord(2, 5),
    },
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(1, 3), b: CellCoord(3, 1)),
      PortalDef(pairId: 1, a: CellCoord(3, 4), b: CellCoord(1, 5)),
    ],
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(5, 5)),
      TargetDef(id: 't2', coord: CellCoord(0, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 3),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(5, 4),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 3),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(5, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(5, 4),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 18,
    chapter: 2,
    title: 'Остров в пустоте',
    rows: 6,
    cols: 6,
    parMoves: 4,
    voids: {
      CellCoord(1, 1),
      CellCoord(1, 2),
      CellCoord(1, 3),
      CellCoord(1, 4),
      CellCoord(4, 1),
      CellCoord(4, 2),
      CellCoord(4, 3),
      CellCoord(4, 4),
      CellCoord(2, 1),
      CellCoord(3, 1),
      CellCoord(2, 4),
      CellCoord(3, 4),
    },
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(0, 2), direction: Direction.down),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 5)),
      TargetDef(id: 't2', coord: CellCoord(5, 2)),
      TargetDef(id: 't3', coord: CellCoord(2, 3)),
      TargetDef(id: 't4', coord: CellCoord(5, 0)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 5),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 19,
    chapter: 2,
    title: 'Петля времени',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(2, 1),
      CellCoord(2, 2),
      CellCoord(4, 1),
      CellCoord(4, 4),
    },
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(5, 5), b: CellCoord(1, 0)),
    ],
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(5, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(0, 3)),
      TargetDef(id: 't2', coord: CellCoord(3, 5)),
      TargetDef(id: 't3', coord: CellCoord(1, 5)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(3, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(1, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(5, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(1, 4),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(3, 4),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 20,
    chapter: 2,
    title: 'Две стороны зеркала',
    tip: 'Зеркало отражает лучи с обеих своих сторон одновременно!',
    rows: 7,
    cols: 7,
    parMoves: 5,
    walls: {
      CellCoord(1, 1),
      CellCoord(5, 1),
      CellCoord(1, 5),
      CellCoord(5, 5),
    },
    voids: {CellCoord(2, 3), CellCoord(3, 3), CellCoord(4, 3)},
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(0, 2), b: CellCoord(6, 4)),
    ],
    emitters: const [
      EmitterDef(id: 'e1', coord: CellCoord(3, 0), direction: Direction.right),
    ],
    targets: const [
      TargetDef(id: 't1', coord: CellCoord(1, 2)),
      TargetDef(id: 't2', coord: CellCoord(3, 6)),
      TargetDef(id: 't3', coord: CellCoord(4, 6)),
      TargetDef(id: 't4', coord: CellCoord(6, 0)),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(6, 1),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(3, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 6),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(3, 2),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(3, 4),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  // ===========================================================================
  // CHAPTER 3 — СПЕКТР (21–30)
  // ===========================================================================
  LevelDefinition(
    id: 21,
    chapter: 3,
    title: 'Цветовой фильтр',
    tip: 'Фильтр перекрашивает луч. Цветные кристаллы зажигаются только лучом своего цвета.',
    rows: 5,
    cols: 5,
    parMoves: 1,
    walls: {CellCoord(1, 2), CellCoord(3, 2)},
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(2, 0),
        direction: Direction.right,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(2, 4),
        requiredColor: BeamColor.cyan,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 2),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(2, 2),
      ),
    ],
  ),

  LevelDefinition(
    id: 22,
    chapter: 3,
    title: 'Два спектра',
    rows: 5,
    cols: 5,
    parMoves: 2,
    walls: {CellCoord(1, 3), CellCoord(3, 3)},
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(0, 1),
        direction: Direction.down,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(4, 1),
        requiredColor: BeamColor.gold,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(2, 4),
        requiredColor: BeamColor.cyan,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 4),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(2, 3),
      ),
    ],
  ),

  LevelDefinition(
    id: 23,
    chapter: 3,
    title: 'Хроматика',
    rows: 5,
    cols: 5,
    parMoves: 3,
    walls: {CellCoord(1, 3), CellCoord(3, 1)},
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(2, 0),
        direction: Direction.right,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(0, 4),
        requiredColor: BeamColor.magenta,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(4, 4),
        requiredColor: BeamColor.cyan,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'f2',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 2),
        movable: false,
        rotatable: false,
        filterColor: BeamColor.magenta,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(2, 3),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(4, 0),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(2, 3),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(3, 3),
      ),
    ],
  ),

  LevelDefinition(
    id: 24,
    chapter: 3,
    title: 'Встречные лучи',
    rows: 6,
    cols: 6,
    parMoves: 3,
    walls: {CellCoord(2, 2), CellCoord(3, 3)},
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(0, 1),
        direction: Direction.down,
        color: BeamColor.cyan,
      ),
      EmitterDef(
        id: 'e2',
        coord: CellCoord(5, 4),
        direction: Direction.up,
        color: BeamColor.magenta,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(4, 5),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(1, 0),
        requiredColor: BeamColor.magenta,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(4, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(1, 4),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 25,
    chapter: 3,
    title: 'Перекраска',
    tip: 'Один луч можно перекрашивать последовательно, пропуская через несколько фильтров.',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(2, 2),
      CellCoord(2, 3),
      CellCoord(3, 2),
      CellCoord(3, 3),
    },
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(0, 0),
        direction: Direction.right,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(0, 3),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(5, 2),
        requiredColor: BeamColor.magenta,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(5, 0),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(4, 0),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.magenta,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(5, 5),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(0, 2),
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(3, 5),
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(5, 5),
        orientation: MirrorOrientation.slash,
      ),
    ],
  ),

  LevelDefinition(
    id: 26,
    chapter: 3,
    title: 'Цветовой портал',
    rows: 6,
    cols: 6,
    parMoves: 4,
    walls: {
      CellCoord(0, 2),
      CellCoord(1, 2),
      CellCoord(2, 2),
      CellCoord(3, 2),
      CellCoord(4, 2),
      CellCoord(5, 2),
    },
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(1, 1), b: CellCoord(4, 3)),
    ],
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(5, 0),
        direction: Direction.up,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(1, 5),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(4, 5),
        requiredColor: BeamColor.magenta,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(3, 0),
        movable: false,
        rotatable: false,
        filterColor: BeamColor.magenta,
      ),
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 4),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(5, 5),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(0, 5),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(1, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(4, 4),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(2, 4),
      ),
    ],
  ),

  LevelDefinition(
    id: 27,
    chapter: 3,
    title: 'Трёхцветие',
    rows: 6,
    cols: 6,
    parMoves: 5,
    walls: {
      CellCoord(1, 1),
      CellCoord(1, 5),
      CellCoord(5, 1),
      CellCoord(5, 5),
    },
    voids: {CellCoord(2, 2), CellCoord(3, 3)},
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(0, 3),
        direction: Direction.down,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(5, 3),
        requiredColor: BeamColor.gold,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(2, 0),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't3',
        coord: CellCoord(4, 5),
        requiredColor: BeamColor.magenta,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 5),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(5, 0),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.magenta,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(4, 3),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(2, 1),
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(4, 4),
      ),
    ],
  ),

  LevelDefinition(
    id: 28,
    chapter: 3,
    title: 'Зеркальный обмен',
    rows: 6,
    cols: 6,
    parMoves: 5,
    walls: {
      CellCoord(1, 2),
      CellCoord(3, 2),
      CellCoord(1, 4),
      CellCoord(3, 4),
    },
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(0, 1),
        direction: Direction.down,
        color: BeamColor.cyan,
      ),
      EmitterDef(
        id: 'e2',
        coord: CellCoord(5, 5),
        direction: Direction.up,
        color: BeamColor.magenta,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(0, 3),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(5, 3),
        requiredColor: BeamColor.magenta,
      ),
      TargetDef(
        id: 't3',
        coord: CellCoord(5, 1),
        requiredColor: BeamColor.cyan,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'm2',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 5),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 1),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(2, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 'm2',
        coord: CellCoord(2, 5),
        orientation: MirrorOrientation.backslash,
      ),
    ],
  ),

  LevelDefinition(
    id: 29,
    chapter: 3,
    title: 'Лабиринт призмы',
    rows: 7,
    cols: 7,
    parMoves: 6,
    walls: {
      CellCoord(1, 3),
      CellCoord(3, 3),
      CellCoord(5, 3),
      CellCoord(3, 5),
    },
    voids: {CellCoord(2, 3), CellCoord(4, 3)},
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(0, 4), b: CellCoord(2, 0)),
    ],
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(6, 1),
        direction: Direction.up,
        color: BeamColor.gold,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(2, 6),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(4, 6),
        requiredColor: BeamColor.magenta,
      ),
      TargetDef(
        id: 't3',
        coord: CellCoord(6, 5),
        requiredColor: BeamColor.gold,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'f1',
        kind: PieceKind.mirror,
        coord: CellCoord(6, 2),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: false,
      ),
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 1),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(5, 0),
        orientation: MirrorOrientation.slash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(4, 2),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 6),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.cyan,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(5, 6),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.magenta,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 1),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(2, 2),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(4, 2),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(2, 4),
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(4, 4),
      ),
    ],
  ),

  LevelDefinition(
    id: 30,
    chapter: 3,
    title: 'Великая Призма',
    rows: 7,
    cols: 7,
    parMoves: 6,
    walls: {
      CellCoord(1, 1),
      CellCoord(1, 5),
      CellCoord(5, 1),
      CellCoord(5, 5),
      CellCoord(2, 2),
      CellCoord(2, 4),
      CellCoord(4, 2),
      CellCoord(4, 4),
    },
    voids: {CellCoord(3, 1), CellCoord(3, 5)},
    portals: const [
      PortalDef(pairId: 0, a: CellCoord(0, 6), b: CellCoord(3, 0)),
    ],
    emitters: const [
      EmitterDef(
        id: 'e1',
        coord: CellCoord(2, 0),
        direction: Direction.up,
        color: BeamColor.cyan,
      ),
      EmitterDef(
        id: 'e2',
        coord: CellCoord(6, 6),
        direction: Direction.left,
        color: BeamColor.magenta,
      ),
    ],
    targets: const [
      TargetDef(
        id: 't1',
        coord: CellCoord(3, 6),
        requiredColor: BeamColor.cyan,
      ),
      TargetDef(
        id: 't2',
        coord: CellCoord(6, 0),
        requiredColor: BeamColor.magenta,
      ),
      TargetDef(
        id: 't3',
        coord: CellCoord(1, 3),
        requiredColor: BeamColor.gold,
      ),
      TargetDef(
        id: 't4',
        coord: CellCoord(4, 3),
        requiredColor: BeamColor.gold,
      ),
    ],
    initialPieces: const [
      OpticalPiece(
        id: 'm1',
        kind: PieceKind.mirror,
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.backslash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's1',
        kind: PieceKind.splitter,
        coord: CellCoord(4, 0),
        orientation: MirrorOrientation.backslash,
        movable: true,
        rotatable: true,
      ),
      OpticalPiece(
        id: 's2',
        kind: PieceKind.splitter,
        coord: CellCoord(6, 3),
        orientation: MirrorOrientation.slash,
        movable: false,
        rotatable: true,
      ),
      OpticalPiece(
        id: 'fl1',
        kind: PieceKind.filter,
        coord: CellCoord(0, 2),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.gold,
      ),
      OpticalPiece(
        id: 'fl2',
        kind: PieceKind.filter,
        coord: CellCoord(6, 5),
        movable: true,
        rotatable: false,
        filterColor: BeamColor.gold,
      ),
    ],
    solution: const [
      SolutionPlacement(
        pieceId: 'm1',
        coord: CellCoord(0, 0),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's1',
        coord: CellCoord(3, 3),
        orientation: MirrorOrientation.slash,
      ),
      SolutionPlacement(
        pieceId: 's2',
        coord: CellCoord(6, 3),
        orientation: MirrorOrientation.backslash,
      ),
      SolutionPlacement(
        pieceId: 'fl1',
        coord: CellCoord(2, 3),
      ),
      SolutionPlacement(
        pieceId: 'fl2',
        coord: CellCoord(5, 3),
      ),
    ],
  ),
];

LevelDefinition levelById(int id) =>
    kLevels.firstWhere((l) => l.id == id, orElse: () => kLevels.first);
