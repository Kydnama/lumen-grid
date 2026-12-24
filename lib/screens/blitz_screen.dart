import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../engine/game_controller.dart';
import '../engine/level_generator.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/laser_board.dart';

enum _BlitzState { ready, running, finished }

class BlitzScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const BlitzScreen({super.key, required this.progressStore});

  @override
  State<BlitzScreen> createState() => _BlitzScreenState();
}

class _BlitzScreenState extends State<BlitzScreen> {
  static const int _initialSeconds = 180; // 3 minutes

  _BlitzState _state = _BlitzState.ready;
  GameController? _controller;
  Timer? _countdownTimer;
  Timer? _nextPuzzleTimer;

  int _secondsLeft = _initialSeconds;
  int _score = 0;
  int _solvedCount = 0;
  int _combo = 0;
  int _puzzleIndex = 0;
  int _prevLitCount = 0;
  String? _bonusFlash;
  CompletionReward? _finalReward;

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nextPuzzleTimer?.cancel();
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  EndlessDifficulty _difficultyForIndex(int idx) {
    if (idx <= 2) return EndlessDifficulty.easy; // 6x6
    if (idx <= 5) return EndlessDifficulty.medium; // 7x7
    return EndlessDifficulty.hard; // 8x8
  }

  void _startBlitz() {
    _countdownTimer?.cancel();
    _nextPuzzleTimer?.cancel();
    setState(() {
      _state = _BlitzState.running;
      _secondsLeft = _initialSeconds;
      _score = 0;
      _solvedCount = 0;
      _combo = 0;
      _puzzleIndex = 0;
      _bonusFlash = null;
      _finalReward = null;
    });
    _spawnNextPuzzle();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _state != _BlitzState.running) return;
      if (_secondsLeft <= 1) {
        _finishBlitz();
      } else {
        setState(() => _secondsLeft--);
        if (_secondsLeft <= 10) {
          SoundEngine.instance.playUndo();
        }
      }
    });
  }

  void _spawnNextPuzzle() {
    _puzzleIndex++;
    final diff = _difficultyForIndex(_puzzleIndex);
    final seed =
        DateTime.now().millisecondsSinceEpoch + _puzzleIndex * 4517;
    final level = LevelGenerator.generate(
      difficulty: diff,
      seed: seed,
      puzzleNumber: _puzzleIndex,
    );
    if (_controller == null) {
      _controller = GameController(level);
      _controller!.addListener(_onControllerChanged);
    } else {
      _controller!.loadLevel(level);
    }
    _prevLitCount = _controller!.currentTrace.litTargetIds.length;
    setState(() {});
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (ctrl == null || _state != _BlitzState.running) return;

    final litNow = ctrl.currentTrace.litTargetIds.length;
    if (litNow > _prevLitCount && !ctrl.isSolved) {
      SoundEngine.instance.playTargetLit();
    }
    _prevLitCount = litNow;

    if (ctrl.isSolved && !ctrl.solvedNotified) {
      ctrl.markSolvedNotified();
      if (widget.progressStore.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }
      SoundEngine.instance.playVictory();

      final stars =
          ProgressStore.computeStars(ctrl.moves, ctrl.level.parMoves);
      final timeBonus = stars == 3 ? 18 : 12;
      _combo++;
      final diff = _difficultyForIndex(_puzzleIndex);
      final points = (100 * diff.gridSize ~/ 6 + stars * 30) *
          (10 + (_combo - 1).clamp(0, 10) * 2) ~/
          10;

      setState(() {
        _solvedCount++;
        _score += points;
        _secondsLeft = (_secondsLeft + timeBonus).clamp(0, 300);
        _bonusFlash = '+$points очков • +$timeBonus сек! (x$_combo)';
      });

      _nextPuzzleTimer?.cancel();
      _nextPuzzleTimer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted || _state != _BlitzState.running) return;
        _spawnNextPuzzle();
      });
    }
  }

  void _skipPuzzle() {
    if (_state != _BlitzState.running) return;
    SoundEngine.instance.playInvalid();
    setState(() {
      _combo = 0;
      _secondsLeft = (_secondsLeft - 10).clamp(1, 300);
      _bonusFlash = 'Пропуск: -10 сек';
    });
    _spawnNextPuzzle();
  }

  Future<void> _finishBlitz() async {
    _countdownTimer?.cancel();
    _nextPuzzleTimer?.cancel();
    SoundEngine.instance.playVictory();
    setState(() {
      _secondsLeft = 0;
      _state = _BlitzState.finished;
    });
    final reward = await widget.progressStore.recordBlitzRun(
      score: _score,
      solved: _solvedCount,
    );
    if (mounted) {
      setState(() => _finalReward = reward);
    }
  }

  String _formatClock(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: const Text(
          'Блиц 3 минуты',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: switch (_state) {
            _BlitzState.ready => _buildReady(),
            _BlitzState.running => _buildRunning(),
            _BlitzState.finished => _buildFinished(),
          },
        ),
      ),
    );
  }

  Widget _buildReady() {
    final store = widget.progressStore;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.magenta.withValues(alpha: 0.16),
            border: Border.all(
              color: AppTheme.magenta.withValues(alpha: 0.7),
              width: 1.8,
            ),
          ),
          child: Icon(Icons.timer_rounded, color: AppTheme.magenta, size: 42),
        ),
        const SizedBox(height: 20),
        const Text(
          'Режим Блиц',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Решите максимум головоломок за 3 минуты!\n'
          '• +12 сек за решение (+18 сек за 3★)\n'
          '• Комбо-множитель очков за серию без пропусков\n'
          '• Поле постепенно растёт: 6×6 → 7×7 → 8×8',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _RecordCard(
                label: 'Рекорд очков',
                value: '${store.blitzBestScore}',
                color: AppTheme.gold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RecordCard(
                label: 'Макс. уровней',
                value: '${store.blitzBestSolved}',
                color: AppTheme.cyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _startBlitz,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.magenta,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 26),
            label: const Text(
              'СТАРТ БЛИЦА',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRunning() {
    final ctrl = _controller!;
    final lowTime = _secondsLeft <= 20;
    final progress = (_secondsLeft / _initialSeconds).clamp(0.0, 1.0);

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final trace = ctrl.displayTrace;
        return Column(
          children: [
            // Timer & Score header
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: lowTime
                          ? const Color(0xFFFF5252).withValues(alpha: 0.18)
                          : AppTheme.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: lowTime
                            ? const Color(0xFFFF5252)
                            : AppTheme.tileEmptyBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.timer_rounded,
                          color: lowTime
                              ? const Color(0xFFFF5252)
                              : AppTheme.magenta,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatClock(_secondsLeft),
                          style: TextStyle(
                            color: lowTime
                                ? const Color(0xFFFF5252)
                                : AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RecordCard(
                    label: 'Очки',
                    value: '$_score',
                    color: AppTheme.gold,
                    compact: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _RecordCard(
                    label: 'Решено',
                    value: '$_solvedCount',
                    color: AppTheme.emerald,
                    compact: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppTheme.bgSurface,
                color: lowTime ? const Color(0xFFFF5252) : AppTheme.magenta,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _bonusFlash ??
                  '${ctrl.level.title} (${ctrl.level.rows}×${ctrl.level.cols}) • Цели: ${trace.litTargetIds.length}/${trace.totalTargets}',
              style: TextStyle(
                color: _bonusFlash != null
                    ? AppTheme.emerald
                    : AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: LaserBoard(
                      controller: ctrl,
                      onPieceInteract: () {
                        if (widget.progressStore.hapticsEnabled) {
                          HapticFeedback.selectionClick();
                        }
                        SoundEngine.instance.playRotate();
                      },
                      onPieceMove: () {
                        if (widget.progressStore.hapticsEnabled) {
                          HapticFeedback.selectionClick();
                        }
                        SoundEngine.instance.playMove();
                      },
                      onInvalidDrop: () => SoundEngine.instance.playInvalid(),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.tileEmptyBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  TextButton.icon(
                    onPressed: ctrl.canUndo
                        ? () {
                            SoundEngine.instance.playUndo();
                            ctrl.undo();
                          }
                        : null,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Назад'),
                  ),
                  TextButton.icon(
                    onPressed: ctrl.moves > 0
                        ? () {
                            SoundEngine.instance.playUndo();
                            ctrl.reset();
                            _prevLitCount =
                                ctrl.currentTrace.litTargetIds.length;
                          }
                        : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Заново'),
                  ),
                  TextButton.icon(
                    onPressed: _skipPuzzle,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.magenta,
                    ),
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: const Text('Пропуск (-10с)'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFinished() {
    final store = widget.progressStore;
    final reward = _finalReward;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.emoji_events_rounded, color: AppTheme.gold, size: 64),
        const SizedBox(height: 12),
        const Text(
          'Время вышло!',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _RecordCard(
                label: 'Очки за забег',
                value: '$_score',
                color: AppTheme.gold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RecordCard(
                label: 'Решено уровней',
                value: '$_solvedCount',
                color: AppTheme.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Личный рекорд: ${store.blitzBestScore} очков (${store.blitzBestSolved} ур.)',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        if (reward != null) ...[
          const SizedBox(height: 12),
          Text(
            '+${reward.xpGained} XP${reward.hintsGained > 0 ? '  •  +${reward.hintsGained} подсказка' : ''}',
            style: TextStyle(
              color: AppTheme.cyan,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          for (final a in reward.newlyUnlocked)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '🏆 Достижение: ${a.titleRu}',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _startBlitz,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: AppTheme.bgDeep,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.replay_rounded),
            label: const Text(
              'Новый забег',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool compact;

  const _RecordCard({
    required this.label,
    required this.value,
    required this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 16,
        vertical: compact ? 8 : 14,
      ),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.tileEmptyBorder),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: compact ? 10 : 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: compact ? 17 : 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
