import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/levels.dart';
import '../engine/game_controller.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/how_to_play_sheet.dart';
import '../widgets/laser_board.dart';
import '../widgets/victory_dialog.dart';
import 'chapters_screen.dart';

class GameScreen extends StatefulWidget {
  final int initialLevelId;
  final ProgressStore progressStore;

  const GameScreen({
    super.key,
    required this.initialLevelId,
    required this.progressStore,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _controller;
  int _prevLitCount = 0;
  Timer? _victoryTimer;

  @override
  void initState() {
    super.initState();
    _controller = GameController(levelById(widget.initialLevelId));
    _prevLitCount = _controller.currentTrace.litTargetIds.length;
    _controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _victoryTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _hapticLight() {
    if (widget.progressStore.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _hapticHeavy() {
    if (widget.progressStore.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void _onControllerChanged() {
    final litNow = _controller.currentTrace.litTargetIds.length;
    if (litNow > _prevLitCount && !_controller.isSolved) {
      SoundEngine.instance.playTargetLit();
    }
    _prevLitCount = litNow;

    if (_controller.isSolved && !_controller.solvedNotified) {
      _controller.markSolvedNotified();
      _hapticHeavy();
      SoundEngine.instance.playVictory();
      final level = _controller.level;
      final moves = _controller.moves;

      _victoryTimer?.cancel();
      _victoryTimer = Timer(const Duration(milliseconds: 460), () async {
        if (!mounted) return;
        final earnedStars = await widget.progressStore.recordCompletion(
          levelId: level.id,
          moves: moves,
          parMoves: level.parMoves,
        );
        if (!mounted) return;
        _showVictoryDialog(
          levelId: level.id,
          levelTitle: level.title,
          moves: moves,
          parMoves: level.parMoves,
          stars: earnedStars,
        );
      });
    }
  }

  void _showVictoryDialog({
    required int levelId,
    required String levelTitle,
    required int moves,
    required int parMoves,
    required int stars,
  }) {
    final hasNext = levelId < kLevels.length;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VictoryDialog(
        levelId: levelId,
        levelTitle: levelTitle,
        moves: moves,
        parMoves: parMoves,
        stars: stars,
        hasNextLevel: hasNext,
        onReplay: () {
          Navigator.of(ctx).pop();
          _controller.reset();
          _prevLitCount = _controller.currentTrace.litTargetIds.length;
        },
        onNextLevel: hasNext
            ? () {
                Navigator.of(ctx).pop();
                _controller.loadLevel(levelById(levelId + 1));
                _prevLitCount = _controller.currentTrace.litTargetIds.length;
              }
            : null,
        onChapters: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) =>
                  ChaptersScreen(progressStore: widget.progressStore),
            ),
          );
        },
      ),
    );
  }

  void _openHowToPlay() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const HowToPlaySheet(),
    );
  }

  void _requestHint() {
    _hapticLight();
    SoundEngine.instance.playHint();
    final hint = _controller.requestHint();
    if (hint == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Уровень уже решён!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final level = _controller.level;
        final trace = _controller.displayTrace;
        final chapterInfo = kChapters.firstWhere((c) => c.id == level.chapter);
        final chapterAccent = AppTheme.beamColor(chapterInfo.accent);
        final bannerText = _controller.activeHint?.message ?? level.tip;
        final isHintBanner = _controller.activeHint != null;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              children: [
                Text(
                  'УРОВЕНЬ ${level.id} • ГЛАВА ${level.chapter}',
                  style: TextStyle(
                    color: chapterAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  level.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: _openHowToPlay,
                tooltip: 'Правила',
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(
                children: [
                  // HUD Stats row
                  Row(
                    children: [
                      Expanded(
                        child: _HudPill(
                          icon: Icons.diamond_rounded,
                          iconColor: trace.isSolved
                              ? AppTheme.emerald
                              : chapterAccent,
                          label: 'Кристаллы',
                          value:
                              '${trace.litTargetIds.length} / ${trace.totalTargets}',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HudPill(
                          icon: Icons.touch_app_rounded,
                          iconColor: AppTheme.gold,
                          label: 'Ходы (3★ ≤ ${level.parMoves})',
                          value: '${_controller.moves}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tip or Active Hint Banner
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: bannerText != null
                        ? Container(
                            key: ValueKey('$isHintBanner-$bannerText'),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isHintBanner
                                  ? AppTheme.gold.withValues(alpha: 0.14)
                                  : AppTheme.bgCard.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isHintBanner
                                    ? AppTheme.gold.withValues(alpha: 0.6)
                                    : AppTheme.tileEmptyBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isHintBanner
                                      ? Icons.lightbulb_rounded
                                      : Icons.auto_awesome_rounded,
                                  color: isHintBanner
                                      ? AppTheme.gold
                                      : AppTheme.cyan,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    bannerText,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 13,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox(height: 6),
                  ),

                  // Optical Grid Board
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 460,
                          maxHeight: 460,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: LaserBoard(
                            controller: _controller,
                            onPieceInteract: () {
                              _hapticLight();
                              SoundEngine.instance.playRotate();
                            },
                            onPieceMove: () {
                              _hapticLight();
                              SoundEngine.instance.playMove();
                            },
                            onInvalidDrop: () {
                              _hapticLight();
                              SoundEngine.instance.playInvalid();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Action Dock
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.bgSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.tileEmptyBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _DockButton(
                          icon: Icons.undo_rounded,
                          label: 'Назад',
                          enabled: _controller.canUndo,
                          onTap: () {
                            _hapticLight();
                            SoundEngine.instance.playUndo();
                            _controller.undo();
                          },
                        ),
                        _DockButton(
                          icon: Icons.refresh_rounded,
                          label: 'Заново',
                          enabled: _controller.moves > 0,
                          onTap: () {
                            _hapticLight();
                            SoundEngine.instance.playUndo();
                            _controller.reset();
                            _prevLitCount =
                                _controller.currentTrace.litTargetIds.length;
                          },
                        ),
                        _DockButton(
                          icon: Icons.lightbulb_outline_rounded,
                          label: 'Подсказка',
                          accent: AppTheme.gold,
                          onTap: _requestHint,
                        ),
                        _DockButton(
                          icon: Icons.grid_view_rounded,
                          label: 'Уровни',
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => ChaptersScreen(
                                  progressStore: widget.progressStore,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HudPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.tileEmptyBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final Color? accent;
  final VoidCallback onTap;

  const _DockButton({
    required this.icon,
    required this.label,
    this.enabled = true,
    this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = !enabled
        ? AppTheme.textMuted.withValues(alpha: 0.45)
        : (accent ?? AppTheme.textPrimary);

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
