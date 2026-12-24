import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../engine/game_controller.dart';
import '../engine/level_generator.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/how_to_play_sheet.dart';
import '../widgets/laser_board.dart';

class EndlessScreen extends StatefulWidget {
  final ProgressStore progressStore;
  final EndlessDifficulty initialDifficulty;

  const EndlessScreen({
    super.key,
    required this.progressStore,
    this.initialDifficulty = EndlessDifficulty.medium,
  });

  @override
  State<EndlessScreen> createState() => _EndlessScreenState();
}

class _EndlessScreenState extends State<EndlessScreen> {
  late EndlessDifficulty _difficulty;
  late GameController _controller;
  int _puzzleCounter = 1;
  int _seedBase = DateTime.now().millisecondsSinceEpoch;
  int _prevLitCount = 0;
  bool _usedHintThisRun = false;
  Timer? _victoryTimer;

  @override
  void initState() {
    super.initState();
    _difficulty = widget.initialDifficulty;
    final first = LevelGenerator.generate(
      difficulty: _difficulty,
      seed: _seedBase + _puzzleCounter * 997,
      puzzleNumber: _puzzleCounter,
    );
    _controller = GameController(first);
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

  void _loadNextPuzzle({bool skipped = false}) {
    _victoryTimer?.cancel();
    if (skipped) {
      widget.progressStore.recordEndlessSkipped();
    }
    _usedHintThisRun = false;
    _puzzleCounter++;
    _seedBase = DateTime.now().millisecondsSinceEpoch + _puzzleCounter * 3137;
    final next = LevelGenerator.generate(
      difficulty: _difficulty,
      seed: _seedBase,
      puzzleNumber: _puzzleCounter,
    );
    _controller.loadLevel(next);
    _prevLitCount = _controller.currentTrace.litTargetIds.length;
  }

  void _switchDifficulty(EndlessDifficulty nextDifficulty) {
    if (_difficulty == nextDifficulty) return;
    _hapticLight();
    setState(() {
      _difficulty = nextDifficulty;
    });
    _loadNextPuzzle(skipped: false);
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
      final moves = _controller.moves;
      final par = _controller.level.parMoves;
      final diff = _difficulty;
      final usedHint = _usedHintThisRun;

      _victoryTimer?.cancel();
      _victoryTimer = Timer(const Duration(milliseconds: 460), () async {
        if (!mounted) return;
        final stars = ProgressStore.computeStars(moves, par);
        final reward = await widget.progressStore.recordEndlessSolved(
          difficulty: diff,
          earnedStars: stars,
          usedHint: usedHint,
        );
        if (!mounted) return;
        _showSolvedDialog(moves: moves, parMoves: par, reward: reward);
      });
    }
  }

  void _showSolvedDialog({
    required int moves,
    required int parMoves,
    required CompletionReward reward,
  }) {
    final stars = reward.earnedStars;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppTheme.emerald.withValues(alpha: 0.6),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.emerald.withValues(alpha: 0.22),
                blurRadius: 30,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'СЕРИЯ: ${widget.progressStore.endlessCurrentStreak} 🔥',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                stars == 3 ? 'Безупречно!' : 'Головоломка решена!',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final earned = i < stars;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(
                      earned ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: i == 1 ? 46 : 36,
                      color: earned ? AppTheme.gold : AppTheme.textMuted,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(
                'Ходы: $moves  •  Цель (3★): ≤ $parMoves',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '+${reward.xpGained} XP${reward.hintsGained > 0 ? '  •  +${reward.hintsGained} 💡' : ''}',
                style: TextStyle(
                  color: AppTheme.cyan,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              for (final a in reward.newlyUnlocked)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    '🏆 Достижение: ${a.titleRu}',
                    style: TextStyle(
                      color: AppTheme.gold,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _loadNextPuzzle();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.bgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text(
                    'Новый уровень',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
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
              'Заряды подсказок закончились! Получайте их за 3★, серии из 3 побед и Испытание дня.',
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
        final accent = AppTheme.beamColor(_difficulty.accent);
        final isHintBanner = _controller.activeHint != null;
        final bannerText = _controller.activeHint?.message ??
            'Цель: зажгите все кристаллы-мишени лучом лазера.';

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              children: [
                Text(
                  'БЕСКОНЕЧНЫЙ РЕЖИМ',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                children: [
                  // 4 Difficulty selector chips: 6x6, 7x7, 8x8, 9x9
                  Row(
                    children: EndlessDifficulty.values.map((diff) {
                      final selected = diff == _difficulty;
                      final c = AppTheme.beamColor(diff.accent);
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            onTap: () => _switchDifficulty(diff),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? c.withValues(alpha: 0.2)
                                    : AppTheme.bgCard,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? c
                                      : AppTheme.tileEmptyBorder,
                                  width: selected ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '${diff.gridSize}×${diff.gridSize}',
                                    style: TextStyle(
                                      color: selected
                                          ? c
                                          : AppTheme.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    diff.labelRu,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: selected
                                          ? c
                                          : AppTheme.textSecondary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 9),

                  // Streak / Targets / Moves bar
                  Row(
                    children: [
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.local_fire_department_rounded,
                          color: AppTheme.gold,
                          label: 'Серия / Рекорд',
                          value:
                              '${widget.progressStore.endlessCurrentStreak} / ${widget.progressStore.endlessBestStreak}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.diamond_rounded,
                          color: trace.isSolved ? AppTheme.emerald : accent,
                          label: 'Цели',
                          value:
                              '${trace.litTargetIds.length} / ${trace.totalTargets}',
                          onTap: _showCrystalHelp,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MiniStat(
                          icon: Icons.touch_app_rounded,
                          color: AppTheme.cyan,
                          label: 'Ходы (≤${level.parMoves})',
                          value: '${_controller.moves}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Goal or Interactive Hint Banner
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      key: ValueKey('$isHintBanner-$bannerText'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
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
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              bannerText,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 12.5,
                                height: 1.2,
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

                  // Interactive Board
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 460,
                          maxHeight: 460,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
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

                  // Bottom Dock
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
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
                        _EndlessDockBtn(
                          icon: Icons.undo_rounded,
                          label: 'Назад',
                          enabled: _controller.canUndo,
                          onTap: () {
                            _hapticLight();
                            SoundEngine.instance.playUndo();
                            _controller.undo();
                          },
                        ),
                        _EndlessDockBtn(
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
                        _EndlessDockBtn(
                          icon: isHintBanner
                              ? Icons.auto_fix_high_rounded
                              : Icons.lightbulb_outline_rounded,
                          label: isHintBanner
                              ? 'Выполнить'
                              : 'Подсказка (${widget.progressStore.hintCharges})',
                          accent: isHintBanner ? AppTheme.emerald : AppTheme.gold,
                          onTap: _requestHint,
                        ),
                        _EndlessDockBtn(
                          icon: Icons.skip_next_rounded,
                          label: 'Другой',
                          accent: AppTheme.cyan,
                          onTap: () {
                            _hapticLight();
                            SoundEngine.instance.playMove();
                            _loadNextPuzzle(skipped: true);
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

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _MiniStat({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.tileEmptyBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 15),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EndlessDockBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final Color? accent;
  final VoidCallback onTap;

  const _EndlessDockBtn({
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
