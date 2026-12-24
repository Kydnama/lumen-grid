import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/levels.dart';
import '../models/progress.dart';
import 'sound_engine.dart';

class ProgressStore extends ChangeNotifier {
  static const _kProgressKey = 'lumen_grid_progress_v1';
  static const _kHapticsKey = 'lumen_grid_haptics_v1';
  static const _kSoundKey = 'lumen_grid_sound_v1';
  static const _kEndlessStatsKey = 'lumen_grid_endless_v1';

  final SharedPreferences? _prefs;
  final Map<int, LevelProgress> _progress = {};
  bool _hapticsEnabled = true;
  bool _soundEnabled = true;

  int _endlessSolvedTotal = 0;
  int _endlessCurrentStreak = 0;
  int _endlessBestStreak = 0;

  ProgressStore._(this._prefs);

  /// Loads persisted progress from SharedPreferences.
  static Future<ProgressStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = ProgressStore._(prefs);
    store._hydrate();
    SoundEngine.instance.enabled = store._soundEnabled;
    return store;
  }

  /// Creates an in-memory store for unit & widget testing.
  factory ProgressStore.inMemory({
    Map<int, LevelProgress>? initial,
    bool hapticsEnabled = true,
    bool soundEnabled = false,
  }) {
    final store = ProgressStore._(null);
    if (initial != null) {
      store._progress.addAll(initial);
    }
    store._hapticsEnabled = hapticsEnabled;
    store._soundEnabled = soundEnabled;
    SoundEngine.instance.enabled = soundEnabled;
    return store;
  }

  void _hydrate() {
    final prefs = _prefs;
    if (prefs == null) return;
    _hapticsEnabled = prefs.getBool(_kHapticsKey) ?? true;
    _soundEnabled = prefs.getBool(_kSoundKey) ?? true;

    final raw = prefs.getString(_kProgressKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final id = int.tryParse(entry.key);
          if (id != null && entry.value is Map<String, dynamic>) {
            _progress[id] =
                LevelProgress.fromJson(entry.value as Map<String, dynamic>);
          }
        }
      } catch (_) {
        // Ignore corrupt local state safely.
      }
    }

    final endlessRaw = prefs.getString(_kEndlessStatsKey);
    if (endlessRaw != null && endlessRaw.isNotEmpty) {
      try {
        final e = jsonDecode(endlessRaw) as Map<String, dynamic>;
        _endlessSolvedTotal = (e['solved'] as num?)?.toInt() ?? 0;
        _endlessCurrentStreak = (e['streak'] as num?)?.toInt() ?? 0;
        _endlessBestStreak = (e['bestStreak'] as num?)?.toInt() ?? 0;
      } catch (_) {
        // Ignore corrupt endless stats safely.
      }
    }
  }

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final encoded = jsonEncode({
      for (final e in _progress.entries) e.key.toString(): e.value.toJson(),
    });
    await prefs.setString(_kProgressKey, encoded);
    await prefs.setBool(_kHapticsKey, _hapticsEnabled);
    await prefs.setBool(_kSoundKey, _soundEnabled);
    await prefs.setString(
      _kEndlessStatsKey,
      jsonEncode({
        'solved': _endlessSolvedTotal,
        'streak': _endlessCurrentStreak,
        'bestStreak': _endlessBestStreak,
      }),
    );
  }

  bool get hapticsEnabled => _hapticsEnabled;
  bool get soundEnabled => _soundEnabled;
  int get endlessSolvedTotal => _endlessSolvedTotal;
  int get endlessCurrentStreak => _endlessCurrentStreak;
  int get endlessBestStreak => _endlessBestStreak;

  Future<void> setHapticsEnabled(bool enabled) async {
    if (_hapticsEnabled == enabled) return;
    _hapticsEnabled = enabled;
    notifyListeners();
    await _persist();
  }

  Future<void> setSoundEnabled(bool enabled) async {
    if (_soundEnabled == enabled) return;
    _soundEnabled = enabled;
    SoundEngine.instance.enabled = enabled;
    notifyListeners();
    await _persist();
  }

  Future<void> recordEndlessSolved() async {
    _endlessSolvedTotal++;
    _endlessCurrentStreak++;
    if (_endlessCurrentStreak > _endlessBestStreak) {
      _endlessBestStreak = _endlessCurrentStreak;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> recordEndlessSkipped() async {
    if (_endlessCurrentStreak == 0) return;
    _endlessCurrentStreak = 0;
    notifyListeners();
    await _persist();
  }

  LevelProgress? progressFor(int levelId) => _progress[levelId];

  int starsFor(int levelId) => _progress[levelId]?.stars ?? 0;

  int? bestMovesFor(int levelId) => _progress[levelId]?.bestMoves;

  bool isCompleted(int levelId) => starsFor(levelId) > 0;

  int get totalStars =>
      _progress.values.fold(0, (sum, p) => sum + p.stars);

  int get maxTotalStars => kLevels.length * 3;

  int get completedCount =>
      _progress.values.where((p) => p.stars > 0).length;

  int completedInChapter(int chapter) {
    return kLevels
        .where((l) => l.chapter == chapter && isCompleted(l.id))
        .length;
  }

  int starsInChapter(int chapter) {
    return kLevels
        .where((l) => l.chapter == chapter)
        .fold(0, (sum, l) => sum + starsFor(l.id));
  }

  bool isLevelUnlocked(int levelId) {
    // Always unlock the first level of every chapter (1, 11, 21, 31)
    // so players can jump straight into harder 8x8/9x9 puzzles anytime.
    if (levelId <= 1 || levelId == 11 || levelId == 21 || levelId == 31) {
      return true;
    }
    if (isCompleted(levelId) || isCompleted(levelId - 1)) return true;
    return false;
  }

  int get nextPlayableLevelId {
    for (final level in kLevels) {
      if (isLevelUnlocked(level.id) && !isCompleted(level.id)) {
        return level.id;
      }
    }
    return kLevels.last.id;
  }

  static int computeStars(int moves, int parMoves) {
    if (moves <= parMoves) return 3;
    if (moves <= parMoves + 2) return 2;
    return 1;
  }

  Future<int> recordCompletion({
    required int levelId,
    required int moves,
    required int parMoves,
  }) async {
    final earned = computeStars(moves, parMoves);
    final existing = _progress[levelId];
    final bestStars = existing == null
        ? earned
        : (earned > existing.stars ? earned : existing.stars);
    final bestMoves = existing == null
        ? moves
        : (moves < existing.bestMoves ? moves : existing.bestMoves);

    _progress[levelId] = LevelProgress(
      stars: bestStars,
      bestMoves: bestMoves,
    );
    notifyListeners();
    await _persist();
    return earned;
  }

  Future<void> resetAll() async {
    _progress.clear();
    _endlessSolvedTotal = 0;
    _endlessCurrentStreak = 0;
    _endlessBestStreak = 0;
    notifyListeners();
    await _persist();
  }
}
