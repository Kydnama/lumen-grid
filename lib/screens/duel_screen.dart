import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../engine/game_controller.dart';
import '../engine/level_generator.dart';
import '../models/level_definition.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/laser_board.dart';

enum _DuelPhase { setup, handoff, playing, finished }

class _TurnRecord {
  final int round;
  final int limitSeconds;
  final bool solved;
  final double elapsedSeconds;
  final int moves;

  const _TurnRecord({
    required this.round,
    required this.limitSeconds,
    required this.solved,
    required this.elapsedSeconds,
    required this.moves,
  });
}

class DuelScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const DuelScreen({super.key, required this.progressStore});

  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

class _DuelScreenState extends State<DuelScreen> {
  final TextEditingController _p1NameCtrl = TextEditingController(text: 'Игрок 1');
  final TextEditingController _p2NameCtrl = TextEditingController(text: 'Игрок 2');

  EndlessDifficulty _difficulty = EndlessDifficulty.easy;
  int _startSeconds = 60;
  bool _sameBoardPerRound = false;

  _DuelPhase _phase = _DuelPhase.setup;
  int _round = 1;
  int _activePlayer = 1; // 1 or 2
  int _roundSeed = 0;

  final List<_TurnRecord> _p1Records = [];
  final List<_TurnRecord> _p2Records = [];

  GameController? _controller;
  Timer? _tickTimer;
  Timer? _endTurnTimer;
  int _remainingDeciseconds = 600; // tenths of a second for crisp stats
  int _turnLimitSeconds = 60;
  int _prevLitCount = 0;

  String _winnerTitle = '';
  String _winnerReason = '';
  CompletionReward? _duelReward;

  @override
  void dispose() {
    _tickTimer?.cancel();
    _endTurnTimer?.cancel();
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _p1NameCtrl.dispose();
    _p2NameCtrl.dispose();
    super.dispose();
  }

  String get _p1Name =>
      _p1NameCtrl.text.trim().isEmpty ? 'Игрок 1' : _p1NameCtrl.text.trim();
  String get _p2Name =>
      _p2NameCtrl.text.trim().isEmpty ? 'Игрок 2' : _p2NameCtrl.text.trim();
  String get _activeName => _activePlayer == 1 ? _p1Name : _p2Name;

  /// Round 1 = startSeconds (60s), Round 2 = 50s, Round 3 = 40s, min 15s.
  int _limitForRound(int round) {
    final limit = _startSeconds - (round - 1) * 10;
    return limit < 15 ? 15 : limit;
  }

  void _startMatch() {
    _tickTimer?.cancel();
    _endTurnTimer?.cancel();
    setState(() {
      _round = 1;
      _activePlayer = 1;
      _roundSeed = DateTime.now().millisecondsSinceEpoch;
      _p1Records.clear();
      _p2Records.clear();
      _winnerTitle = '';
      _winnerReason = '';
      _duelReward = null;
      _turnLimitSeconds = _limitForRound(1);
      _phase = _DuelPhase.handoff;
    });
  }

  void _beginTurn() {
    final limit = _limitForRound(_round);
    final seed = _sameBoardPerRound
        ? _roundSeed + _round * 1009
        : _roundSeed + _round * 1009 + _activePlayer * 7919;

    final LevelDefinition level = LevelGenerator.generate(
      difficulty: _difficulty,
      seed: seed,
      puzzleNumber: _round,
    );

    if (_controller == null) {
      _controller = GameController(level);
      _controller!.addListener(_onControllerChanged);
    } else {
      _controller!.loadLevel(level);
    }
    _prevLitCount = _controller!.currentTrace.litTargetIds.length;

    setState(() {
      _turnLimitSeconds = limit;
      _remainingDeciseconds = limit * 10;
      _phase = _DuelPhase.playing;
    });

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || _phase != _DuelPhase.playing) return;
      if (_remainingDeciseconds <= 1) {
        _completeTurn(solved: false);
      } else {
        setState(() => _remainingDeciseconds--);
        if (_remainingDeciseconds <= 100 && _remainingDeciseconds % 10 == 0) {
          SoundEngine.instance.playUndo();
        }
      }
    });
  }

  void _onControllerChanged() {
    final ctrl = _controller;
    if (ctrl == null || _phase != _DuelPhase.playing) return;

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
      _tickTimer?.cancel();
      _endTurnTimer?.cancel();
      _endTurnTimer = Timer(const Duration(milliseconds: 450), () {
        if (!mounted || _phase != _DuelPhase.playing) return;
        _completeTurn(solved: true);
      });
    }
  }

  void _completeTurn({required bool solved}) {
    _tickTimer?.cancel();
    _endTurnTimer?.cancel();
    if (!solved) {
      SoundEngine.instance.playInvalid();
    }

    final elapsed = ((_turnLimitSeconds * 10 - _remainingDeciseconds) / 10.0)
        .clamp(0.1, _turnLimitSeconds.toDouble());
    final rec = _TurnRecord(
      round: _round,
      limitSeconds: _turnLimitSeconds,
      solved: solved,
      elapsedSeconds: solved ? elapsed : _turnLimitSeconds.toDouble(),
      moves: _controller?.moves ?? 0,
    );

    if (_activePlayer == 1) {
      _p1Records.add(rec);
      setState(() {
        _activePlayer = 2;
        _phase = _DuelPhase.handoff;
      });
      return;
    }

    // Player 2 finished this round -> evaluate sudden death or advance!
    _p2Records.add(rec);
    final p1Last = _p1Records.last;
    final p2Last = _p2Records.last;

    if (p1Last.solved && !p2Last.solved) {
      _declareWinner(
        winner: _p1Name,
        reason: '$_p2Name не успел пройти Раунд $_round за $_turnLimitSeconds сек!',
      );
      return;
    }
    if (!p1Last.solved && p2Last.solved) {
      _declareWinner(
        winner: _p2Name,
        reason: '$_p1Name не успел пройти Раунд $_round, а $_p2Name справился!',
      );
      return;
    }
    if (!p1Last.solved && !p2Last.solved) {
      _declareWinnerByStats();
      return;
    }

    // Both solved -> advance to next round with 10s less time!
    setState(() {
      _round++;
      _activePlayer = 1;
      _turnLimitSeconds = _limitForRound(_round);
      _phase = _DuelPhase.handoff;
    });
  }

  int _solvedCount(List<_TurnRecord> list) =>
      list.where((r) => r.solved).length;

  double _totalSolvedTime(List<_TurnRecord> list) => list
      .where((r) => r.solved)
      .fold(0.0, (sum, r) => sum + r.elapsedSeconds);

  int _totalSolvedMoves(List<_TurnRecord> list) =>
      list.where((r) => r.solved).fold(0, (sum, r) => sum + r.moves);

  void _declareWinnerByStats() {
    final s1 = _solvedCount(_p1Records);
    final s2 = _solvedCount(_p2Records);
    final t1 = _totalSolvedTime(_p1Records);
    final t2 = _totalSolvedTime(_p2Records);
    final m1 = _totalSolvedMoves(_p1Records);
    final m2 = _totalSolvedMoves(_p2Records);

    if (s1 == 0 && s2 == 0) {
      _declareWinner(
        winner: 'Ничья!',
        reason: 'Оба игрока не успели пройти Раунд $_round.',
      );
      return;
    }
    if (t1 < t2 - 0.05) {
      _declareWinner(
        winner: _p1Name,
        reason:
            'Оба не прошли Раунд $_round — победа по лучшей сумме времени (${t1.toStringAsFixed(1)}с против ${t2.toStringAsFixed(1)}с)!',
      );
    } else if (t2 < t1 - 0.05) {
      _declareWinner(
        winner: _p2Name,
        reason:
            'Оба не прошли Раунд $_round — победа по лучшей сумме времени (${t2.toStringAsFixed(1)}с против ${t1.toStringAsFixed(1)}с)!',
      );
    } else if (m1 < m2) {
      _declareWinner(
        winner: _p1Name,
        reason: 'Равное время — победа по меньшему числу ходов ($m1 против $m2)!',
      );
    } else if (m2 < m1) {
      _declareWinner(
        winner: _p2Name,
        reason: 'Равное время — победа по меньшему числу ходов ($m2 против $m1)!',
      );
    } else {
      _declareWinner(
        winner: 'Ничья!',
        reason: 'Абсолютно равные показатели у обоих игроков!',
      );
    }
  }

  Future<void> _declareWinner({
    required String winner,
    required String reason,
  }) async {
    SoundEngine.instance.playVictory();
    setState(() {
      _winnerTitle = winner;
      _winnerReason = reason;
      _phase = _DuelPhase.finished;
    });
    final reward = await widget.progressStore.recordDuelPlayed(
      roundsCompleted: _round,
    );
    if (mounted) {
      setState(() => _duelReward = reward);
    }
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
          'Дуэль 1 на 1',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: switch (_phase) {
            _DuelPhase.setup => _buildSetup(),
            _DuelPhase.handoff => _buildHandoff(),
            _DuelPhase.playing => _buildPlaying(),
            _DuelPhase.finished => _buildFinished(),
          },
        ),
      ),
    );
  }

  Widget _buildSetup() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.groups_rounded, color: AppTheme.gold, size: 22),
                    const SizedBox(width: 8),
                    const Text(
                      'Соревнование на одном телефоне',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Игроки ходят по очереди. В 1-м раунде даётся стартовое время (например, 60 сек), в каждом следующем — на 10 сек меньше. Если соперник не успел пройти раунд — игра останавливается и объявляется победитель!',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Имена игроков',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _p1NameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Игрок 1',
                    filled: true,
                    fillColor: AppTheme.bgCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _p2NameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Игрок 2',
                    filled: true,
                    fillColor: AppTheme.bgCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Сложность поля',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: EndlessDifficulty.values.map((d) {
              final selected = d == _difficulty;
              final c = AppTheme.beamColor(d.accent);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () => setState(() => _difficulty = d),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? c.withValues(alpha: 0.2)
                            : AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? c : AppTheme.tileEmptyBorder,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${d.gridSize}×${d.gridSize}',
                            style: TextStyle(
                              color: selected ? c : AppTheme.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            d.labelRu,
                            style: TextStyle(
                              color: selected ? c : AppTheme.textSecondary,
                              fontSize: 10,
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
          const SizedBox(height: 18),
          const Text(
            'Стартовое время (далее −10 сек каждый раунд)',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [45, 60, 90].map((sec) {
              final selected = sec == _startSeconds;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () => setState(() => _startSeconds = sec),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.gold.withValues(alpha: 0.2)
                            : AppTheme.bgCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AppTheme.gold
                              : AppTheme.tileEmptyBorder,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Text(
                        '$sec сек',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected
                              ? AppTheme.gold
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Одинаковая головоломка в раунде',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: const Text(
              'Выкл. — разные поля равной сложности (можно смотреть игру друг друга)',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            value: _sameBoardPerRound,
            activeThumbColor: AppTheme.cyan,
            onChanged: (v) => setState(() => _sameBoardPerRound = v),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _startMatch,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: AppTheme.bgDeep,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.sports_esports_rounded),
              label: const Text(
                'НАЧАТЬ ДУЭЛЬ',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandoff() {
    final accent = _activePlayer == 1 ? AppTheme.gold : AppTheme.cyan;
    final p1Last = _activePlayer == 2 && _p1Records.isNotEmpty
        ? _p1Records.last
        : null;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.55)),
          ),
          child: Text(
            'РАУНД $_round • ЛИМИТ $_turnLimitSeconds СЕК',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 1.0,
            ),
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Передайте телефон игроку:',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Text(
          _activeName,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: accent,
            fontSize: 34,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 18),
        if (p1Last != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: p1Last.solved
                    ? AppTheme.emerald.withValues(alpha: 0.5)
                    : const Color(0xFFFF5252).withValues(alpha: 0.6),
              ),
            ),
            child: Text(
              p1Last.solved
                  ? '$_p1Name прошёл раунд за ${p1Last.elapsedSeconds.toStringAsFixed(1)} сек (${p1Last.moves} ходов).'
                  : '$_p1Name НЕ успел пройти раунд! Решите этот уровень, чтобы сразу победить!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _beginTurn,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: AppTheme.bgDeep,
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 26),
            label: Text(
              'Я ГОТОВ • СТАРТ ($_turnLimitSecondsс)',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaying() {
    final ctrl = _controller!;
    final accent = _activePlayer == 1 ? AppTheme.gold : AppTheme.cyan;
    final secLeft = (_remainingDeciseconds / 10.0);
    final lowTime = _remainingDeciseconds <= 100;
    final progress =
        (_remainingDeciseconds / (_turnLimitSeconds * 10)).clamp(0.0, 1.0);

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final trace = ctrl.displayTrace;
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'РАУНД $_round • ${_difficulty.gridSize}×${_difficulty.gridSize}',
                        style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        _activeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: lowTime
                        ? const Color(0xFFFF5252).withValues(alpha: 0.2)
                        : AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: lowTime ? const Color(0xFFFF5252) : accent,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    '${secLeft.toStringAsFixed(1)} с',
                    style: TextStyle(
                      color: lowTime ? const Color(0xFFFF5252) : accent,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: AppTheme.bgSurface,
                color: lowTime ? const Color(0xFFFF5252) : accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Цели: ${trace.litTargetIds.length}/${trace.totalTargets}  •  Ходы: ${ctrl.moves}',
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton.icon(
                  onPressed: ctrl.canUndo
                      ? () {
                          SoundEngine.instance.playUndo();
                          ctrl.undo();
                        }
                      : null,
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: const Text('Назад'),
                ),
                OutlinedButton.icon(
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
                TextButton(
                  onPressed: () => _completeTurn(solved: false),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFFF6B6B),
                  ),
                  child: const Text('Сдаться'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildFinished() {
    final s1 = _solvedCount(_p1Records);
    final s2 = _solvedCount(_p2Records);
    final t1 = _totalSolvedTime(_p1Records);
    final t2 = _totalSolvedTime(_p2Records);
    final m1 = _totalSolvedMoves(_p1Records);
    final m2 = _totalSolvedMoves(_p2Records);
    final reward = _duelReward;

    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 8),
          Icon(Icons.emoji_events_rounded, color: AppTheme.gold, size: 64),
          const SizedBox(height: 10),
          Text(
            _winnerTitle == 'Ничья!' ? 'НИЧЬЯ!' : 'ПОБЕДИТЕЛЬ: $_winnerTitle',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.gold,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _winnerReason,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),

          // Summary scoreboard
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.tileEmptyBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Показатель',
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _p1Name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _p2Name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.cyan,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                _ScoreRow('Раунды', '$s1', '$s2'),
                _ScoreRow(
                  'Сумма времени',
                  '${t1.toStringAsFixed(1)} с',
                  '${t2.toStringAsFixed(1)} с',
                ),
                _ScoreRow('Всего ходов', '$m1', '$m2'),
                const Divider(height: 18),
                for (int i = 0; i < _p1Records.length; i++)
                  _ScoreRow(
                    'Раунд ${i + 1} (${_p1Records[i].limitSeconds}с)',
                    _p1Records[i].solved
                        ? '${_p1Records[i].elapsedSeconds.toStringAsFixed(1)}с'
                        : '✕ Время',
                    i < _p2Records.length
                        ? (_p2Records[i].solved
                            ? '${_p2Records[i].elapsedSeconds.toStringAsFixed(1)}с'
                            : '✕ Время')
                        : '—',
                  ),
              ],
            ),
          ),

          if (reward != null) ...[
            const SizedBox(height: 12),
            Text(
              '+${reward.xpGained} XP за дуэль',
              style: TextStyle(
                color: AppTheme.emerald,
                fontWeight: FontWeight.w800,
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

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _startMatch,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.gold,
                foregroundColor: AppTheme.bgDeep,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.replay_rounded),
              label: const Text(
                'Реванш',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => setState(() => _phase = _DuelPhase.setup),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Настройки дуэли'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final String v1;
  final String v2;

  const _ScoreRow(this.label, this.v1, this.v2);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              v1,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v2,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
