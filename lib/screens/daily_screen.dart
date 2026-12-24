import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../engine/game_controller.dart';
import '../engine/level_generator.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/laser_board.dart';

class DailyScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const DailyScreen({super.key, required this.progressStore});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  late final DateTime _today;
  late final GameController _controller;
  int _prevLitCount = 0;
  bool _usedHint = false;
  int _elapsedSeconds = 0;
  Timer? _clockTimer;
  Timer? _victoryTimer;

  @override
  void initState() {
    super.initState();
    _today = DateTime.now();
    _controller = GameController(LevelGenerator.generateDaily(_today));
    _prevLitCount = _controller.currentTrace.litTargetIds.length;
    _controller.addListener(_onControllerChanged);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_controller.isSolved) {
        setState(() => _elapsedSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _victoryTimer?.cancel();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  String _formatTime(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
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
      _clockTimer?.cancel();
      _hapticHeavy();
      SoundEngine.instance.playVictory();
      final moves = _controller.moves;
      final par = _controller.level.parMoves;

      _victoryTimer?.cancel();
      _victoryTimer = Timer(const Duration(milliseconds: 460), () async {
        if (!mounted) return;
        final stars = ProgressStore.computeStars(moves, par);
        final reward = await widget.progressStore.recordDailySolved(
          _today,
          earnedStars: stars,
          usedHint: _usedHint,
        );
        if (!mounted) return;
        _showVictory(reward, moves, par);
      });
    }
  }

  void _showVictory(CompletionReward reward, int moves, int parMoves) {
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
              color: AppTheme.emerald.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ИСПЫТАНИЕ ДНЯ ПРОЙДЕНО!',
                style: TextStyle(
                  color: AppTheme.emerald,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Серия дней: ${widget.progressStore.dailyCurrentStreak(_today)} 🔥',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Время: ${_formatTime(_elapsedSeconds)}  •  Ходы: $moves (≤ $parMoves)',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _RewardChip(
                    icon: Icons.bolt_rounded,
                    color: AppTheme.gold,
                    text: '+${reward.xpGained} XP',
                  ),
                  if (reward.hintsGained > 0)
                    _RewardChip(
                      icon: Icons.lightbulb_rounded,
                      color: AppTheme.cyan,
                      text: '+${reward.hintsGained} подсказки',
                    ),
                ],
              ),
              if (reward.newlyUnlocked.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...reward.newlyUnlocked.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '🏆 Достижение: ${a.titleRu}',
                      style: TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).maybePop();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.bgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Отлично!',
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

  Future<void> _requestHint() async {
    _hapticLight();
    if (_controller.activeHint != null) {
      if (_controller.applyActiveHint()) {
        SoundEngine.instance.playMove();
      }
      return;
    }
    if (widget.progressStore.hintCharges <= 0) {
      SoundEngine.instance.playInvalid();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Заряды подсказок закончились! Получайте их за 3★, достижения и серии.',
            ),
          ),
        );
      }
      return;
    }
    final hint = _controller.requestHint();
    if (hint != null) {
      _usedHint = true;
      await widget.progressStore.spendHintCharge();
      SoundEngine.instance.playHint();
    }
  }

  @override
  Widget build(BuildContext context) {
    final last7Days = List.generate(
      7,
      (i) => DateTime(_today.year, _today.month, _today.day)
          .subtract(Duration(days: 6 - i)),
    );

    return ListenableBuilder(
      listenable: Listenable.merge([_controller, widget.progressStore]),
      builder: (context, _) {
        final level = _controller.level;
        final trace = _controller.displayTrace;
        final isHint = _controller.activeHint != null;
        final bannerText = _controller.activeHint?.message ??
            (widget.progressStore.isDailyCompleted(_today)
                ? 'Сегодняшнее испытание уже пройдено — можно улучшить время!'
                : 'Решите головоломку дня и получите +120 XP и +2 подсказки!');

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            ),
            title: Column(
              children: [
                Text(
                  'ИСПЫТАНИЕ ДНЯ',
                  style: TextStyle(
                    color: AppTheme.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  level.title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: Text(
                    _formatTime(_elapsedSeconds),
                    style: TextStyle(
                      color: AppTheme.cyan,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                children: [
                  // 7-day calendar streak strip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.tileEmptyBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ...last7Days.map((d) {
                          final done = widget.progressStore.isDailyCompleted(d);
                          final isToday = d.day == _today.day &&
                              d.month == _today.month &&
                              d.year == _today.year;
                          return Column(
                            children: [
                              Text(
                                '${d.day}',
                                style: TextStyle(
                                  color: isToday
                                      ? AppTheme.gold
                                      : AppTheme.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: done
                                      ? AppTheme.emerald.withValues(alpha: 0.22)
                                      : AppTheme.bgSurface,
                                  border: Border.all(
                                    color: done
                                        ? AppTheme.emerald
                                        : isToday
                                            ? AppTheme.gold
                                            : AppTheme.tileEmptyBorder,
                                    width: isToday ? 1.8 : 1,
                                  ),
                                ),
                                child: done
                                    ? Icon(
                                        Icons.check_rounded,
                                        color: AppTheme.emerald,
                                        size: 16,
                                      )
                                    : null,
                              ),
                            ],
                          );
                        }),
                        Container(
                          width: 1,
                          height: 32,
                          color: AppTheme.tileEmptyBorder,
                        ),
                        Column(
                          children: [
                            const Text(
                              'Серия',
                              style: TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                            Text(
                              '${widget.progressStore.dailyCurrentStreak(_today)}🔥',
                              style: TextStyle(
                                color: AppTheme.gold,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isHint
                          ? AppTheme.emerald.withValues(alpha: 0.14)
                          : AppTheme.bgCard.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isHint
                            ? AppTheme.emerald.withValues(alpha: 0.7)
                            : AppTheme.tileEmptyBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isHint
                              ? Icons.lightbulb_rounded
                              : Icons.today_rounded,
                          color: isHint ? AppTheme.emerald : AppTheme.gold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$bannerText (${trace.litTargetIds.length}/${trace.totalTargets})',
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        if (isHint) ...[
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
                                horizontal: 10,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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

                  // Board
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

                  // Dock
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
                        _DailyBtn(
                          icon: Icons.undo_rounded,
                          label: 'Назад',
                          enabled: _controller.canUndo,
                          onTap: () {
                            _hapticLight();
                            SoundEngine.instance.playUndo();
                            _controller.undo();
                          },
                        ),
                        _DailyBtn(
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
                        _DailyBtn(
                          icon: isHint
                              ? Icons.auto_fix_high_rounded
                              : Icons.lightbulb_outline_rounded,
                          label: isHint
                              ? 'Выполнить'
                              : 'Подсказка (${widget.progressStore.hintCharges})',
                          accent: isHint ? AppTheme.emerald : AppTheme.gold,
                          onTap: _requestHint,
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

class _RewardChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _RewardChip({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final Color? accent;
  final VoidCallback onTap;

  const _DailyBtn({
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
            Icon(icon, color: color, size: 22),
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
