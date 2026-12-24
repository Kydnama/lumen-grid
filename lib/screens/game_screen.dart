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
  bool _usedHintThisRun = false;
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
      final usedHint = _usedHintThisRun;

      _victoryTimer?.cancel();
      _victoryTimer = Timer(const Duration(milliseconds: 460), () async {
        if (!mounted) return;
        final reward = await widget.progressStore.recordCompletion(
          levelId: level.id,
          moves: moves,
          parMoves: level.parMoves,
          usedHint: usedHint,
        );
        if (!mounted) return;
        _showVictoryDialog(
          levelId: level.id,
          levelTitle: level.title,
          moves: moves,
          parMoves: level.parMoves,
          reward: reward,
        );
      });
    }
  }

  void _showVictoryDialog({
    required int levelId,
    required String levelTitle,
    required int moves,
    required int parMoves,
    required CompletionReward reward,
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
        stars: reward.earnedStars,
        xpGained: reward.xpGained,
        hintsGained: reward.hintsGained,
        newlyUnlocked: reward.newlyUnlocked,
        hasNextLevel: hasNext,
        onReplay: () {
          Navigator.of(ctx).pop();
          _usedHintThisRun = false;
          _controller.reset();
          _prevLitCount = _controller.currentTrace.litTargetIds.length;
        },
        onNextLevel: hasNext
            ? () {
                Navigator.of(ctx).pop();
                _usedHintThisRun = false;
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

  void _showCrystalHelp() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 3),
        content: Text(
          'Кристаллы-мишени — главная цель уровня. Зажгите их все лазерным лучом, чтобы победить!',
        ),
      ),
    );
  }

  Future<void> _requestHint() async {
    _hapticLight();
    if (_controller.activeHint != null) {
      final applied = _controller.applyActiveHint();
      if (applied) {
        SoundEngine.instance.playMove();
        return;
      }
    }
    if (widget.progressStore.hintCharges <= 0) {
      SoundEngine.instance.playInvalid();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Нет зарядов подсказок! Проходите уровни на 3★, День или ачивки, чтобы пополнить.',
            ),
          ),
        );
      }
      return;
    }

    final hint = _controller.requestHint();
    if (hint != null) {
      _usedHintThisRun = true;
      await widget.progressStore.spendHintCharge();
      SoundEngine.instance.playHint();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Уровень уже решён!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, widget.progressStore]),
      builder: (context, _) {
        final level = _controller.level;
        final trace = _controller.displayTrace;
        final chapterInfo = kChapters.firstWhere((c) => c.id == level.chapter);
        final chapterAccent = AppTheme.beamColor(chapterInfo.accent);
        final isHintBanner = _controller.activeHint != null;
        final bannerText = _controller.activeHint?.message ??
            level.tip ??
            'Цель: зажгите все кристаллы-мишени на поле лучом лазера.';

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              children: [
                Text(
                  'УРОВЕНЬ ${level.id} • ${level.rows}×${level.cols}',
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
                  Row(
                    children: [
                      Expanded(
                        child: _HudPill(
                          icon: Icons.diamond_rounded,
                          iconColor: trace.isSolved
                              ? AppTheme.emerald
                              : chapterAccent,
                          label: 'Цели (кристаллы)',
                          value:
                              '${trace.litTargetIds.length} / ${trace.totalTargets}',
                          onTap: _showCrystalHelp,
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
                  const SizedBox(height: 10),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      key: ValueKey('$isHintBanner-$bannerText'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isHintBanner
                            ? AppTheme.emerald.withValues(alpha: 0.14)
                            : AppTheme.bgCard.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isHintBanner
                              ? AppTheme.emerald.withValues(alpha: 0.7)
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
                                ? AppTheme.emerald
                                : AppTheme.cyan,
                            size: 18,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              bannerText,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12.5,
                                height: 1.25,
                              ),
                            ),
                          ),
                          if (isHintBanner) ...[
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () {
                                _hapticLight();
                                SoundEngine.instance.playMove();
                                _controller.applyActiveHint();
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.emerald,
                                foregroundColor: AppTheme.bgDeep,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Применить',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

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
                          icon: isHintBanner
                              ? Icons.auto_fix_high_rounded
                              : Icons.lightbulb_outline_rounded,
                          label: isHintBanner
                              ? 'Выполнить'
                              : 'Подсказка (${widget.progressStore.hintCharges})',
                          accent: isHintBanner ? AppTheme.emerald : AppTheme.gold,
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
  final VoidCallback? onTap;

  const _HudPill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
