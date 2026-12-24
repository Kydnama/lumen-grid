import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/levels.dart';
import '../engine/level_generator.dart';
import '../models/meta_models.dart';
import '../models/progress.dart';
import '../theme/app_theme.dart';
import 'sound_engine.dart';

class CompletionReward {
  final int earnedStars;
  final int xpGained;
  final int hintsGained;
  final List<AchievementDef> newlyUnlocked;

  const CompletionReward({
    required this.earnedStars,
    required this.xpGained,
    required this.hintsGained,
    required this.newlyUnlocked,
  });
}

class ProgressStore extends ChangeNotifier {
  static const _kProgressKey = 'lumen_grid_progress_v1';
  static const _kHapticsKey = 'lumen_grid_haptics_v1';
  static const _kSoundKey = 'lumen_grid_sound_v1';
  static const _kEndlessStatsKey = 'lumen_grid_endless_v1';
  static const _kMetaKey = 'lumen_grid_meta_v2';

  static const int initialHintCharges = 5;

  final SharedPreferences? _prefs;
  final Map<int, LevelProgress> _progress = {};
  bool _hapticsEnabled = true;
  bool _soundEnabled = true;

  int _endlessSolvedTotal = 0;
  int _endlessCurrentStreak = 0;
  int _endlessBestStreak = 0;
  int _endlessExtraWins = 0;

  // Meta progression (v1.2.0)
  int _xp = 0;
  int _hintCharges = initialHintCharges;
  BoardThemeId _selectedTheme = BoardThemeId.obsidian;
  final Set<String> _unlockedAchievements = {};
  final Set<String> _dailyCompletedDates = {};
  int _dailyBestStreak = 0;
  int _blitzBestScore = 0;
  int _blitzBestSolved = 0;
  int _duelsPlayed = 0;
  int _noHintWins = 0;

  ProgressStore._(this._prefs);

  /// Loads persisted progress from SharedPreferences.
  static Future<ProgressStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final store = ProgressStore._(prefs);
    store._hydrate();
    SoundEngine.instance.enabled = store._soundEnabled;
    AppTheme.setPalette(store._selectedTheme);
    return store;
  }

  /// Creates an in-memory store for unit & widget testing.
  factory ProgressStore.inMemory({
    Map<int, LevelProgress>? initial,
    bool hapticsEnabled = true,
    bool soundEnabled = false,
    int hintCharges = initialHintCharges,
  }) {
    final store = ProgressStore._(null);
    if (initial != null) {
      store._progress.addAll(initial);
    }
    store._hapticsEnabled = hapticsEnabled;
    store._soundEnabled = soundEnabled;
    store._hintCharges = hintCharges;
    SoundEngine.instance.enabled = soundEnabled;
    AppTheme.setPalette(store._selectedTheme);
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
      } catch (_) {}
    }

    final endlessRaw = prefs.getString(_kEndlessStatsKey);
    if (endlessRaw != null && endlessRaw.isNotEmpty) {
      try {
        final e = jsonDecode(endlessRaw) as Map<String, dynamic>;
        _endlessSolvedTotal = (e['solved'] as num?)?.toInt() ?? 0;
        _endlessCurrentStreak = (e['streak'] as num?)?.toInt() ?? 0;
        _endlessBestStreak = (e['bestStreak'] as num?)?.toInt() ?? 0;
        _endlessExtraWins = (e['extraWins'] as num?)?.toInt() ?? 0;
      } catch (_) {}
    }

    final metaRaw = prefs.getString(_kMetaKey);
    if (metaRaw != null && metaRaw.isNotEmpty) {
      try {
        final m = jsonDecode(metaRaw) as Map<String, dynamic>;
        _xp = (m['xp'] as num?)?.toInt() ?? 0;
        _hintCharges = (m['hints'] as num?)?.toInt() ?? initialHintCharges;
        _selectedTheme = BoardThemeId.fromName(m['theme'] as String?);
        _dailyBestStreak = (m['dailyBestStreak'] as num?)?.toInt() ?? 0;
        _blitzBestScore = (m['blitzBestScore'] as num?)?.toInt() ?? 0;
        _blitzBestSolved = (m['blitzBestSolved'] as num?)?.toInt() ?? 0;
        _duelsPlayed = (m['duelsPlayed'] as num?)?.toInt() ?? 0;
        _noHintWins = (m['noHintWins'] as num?)?.toInt() ?? 0;
        final ach = m['achievements'];
        if (ach is List) {
          _unlockedAchievements.addAll(ach.whereType<String>());
        }
        final daily = m['dailyDates'];
        if (daily is List) {
          _dailyCompletedDates.addAll(daily.whereType<String>());
        }
      } catch (_) {}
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
        'extraWins': _endlessExtraWins,
      }),
    );
    await prefs.setString(
      _kMetaKey,
      jsonEncode({
        'xp': _xp,
        'hints': _hintCharges,
        'theme': _selectedTheme.name,
        'dailyBestStreak': _dailyBestStreak,
        'blitzBestScore': _blitzBestScore,
        'blitzBestSolved': _blitzBestSolved,
        'duelsPlayed': _duelsPlayed,
        'noHintWins': _noHintWins,
        'achievements': _unlockedAchievements.toList(),
        'dailyDates': _dailyCompletedDates.toList(),
      }),
    );
  }

  // ---------------------------------------------------------------------------
  // Basic getters
  // ---------------------------------------------------------------------------

  bool get hapticsEnabled => _hapticsEnabled;
  bool get soundEnabled => _soundEnabled;
  int get endlessSolvedTotal => _endlessSolvedTotal;
  int get endlessCurrentStreak => _endlessCurrentStreak;
  int get endlessBestStreak => _endlessBestStreak;
  int get endlessExtraWins => _endlessExtraWins;
  int get xp => _xp;
  int get hintCharges => _hintCharges;
  BoardThemeId get selectedTheme => _selectedTheme;
  Set<String> get unlockedAchievements => Set.unmodifiable(_unlockedAchievements);
  Set<String> get dailyCompletedDates => Set.unmodifiable(_dailyCompletedDates);
  int get dailyBestStreak => _dailyBestStreak;
  int get blitzBestScore => _blitzBestScore;
  int get blitzBestSolved => _blitzBestSolved;
  int get duelsPlayed => _duelsPlayed;
  int get noHintWins => _noHintWins;

  // ---------------------------------------------------------------------------
  // Ranks & Themes
  // ---------------------------------------------------------------------------

  RankInfo get currentRank {
    RankInfo current = kRanks.first;
    for (final r in kRanks) {
      if (_xp >= r.minXp) current = r;
    }
    return current;
  }

  RankInfo? get nextRank {
    for (final r in kRanks) {
      if (r.minXp > _xp) return r;
    }
    return null;
  }

  double get rankProgress {
    final cur = currentRank;
    final next = nextRank;
    if (next == null) return 1.0;
    final span = next.minXp - cur.minXp;
    if (span <= 0) return 1.0;
    return ((_xp - cur.minXp) / span).clamp(0.0, 1.0);
  }

  bool isThemeUnlocked(BoardThemeId id) {
    final palette = AppTheme.paletteById(id);
    return totalStars >= palette.requiredStars;
  }

  Future<bool> selectTheme(BoardThemeId id) async {
    if (!isThemeUnlocked(id)) return false;
    _selectedTheme = id;
    AppTheme.setPalette(id);
    notifyListeners();
    await _persist();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Hint economy
  // ---------------------------------------------------------------------------

  Future<bool> spendHintCharge() async {
    if (_hintCharges <= 0) return false;
    _hintCharges--;
    notifyListeners();
    await _persist();
    return true;
  }

  Future<void> grantHintCharges(int amount) async {
    if (amount <= 0) return;
    _hintCharges += amount;
    notifyListeners();
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // Campaign Progress
  // ---------------------------------------------------------------------------

  LevelProgress? progressFor(int levelId) => _progress[levelId];

  int starsFor(int levelId) => _progress[levelId]?.stars ?? 0;

  int? bestMovesFor(int levelId) => _progress[levelId]?.bestMoves;

  bool isCompleted(int levelId) => starsFor(levelId) > 0;

  int get totalStars => _progress.values.fold(0, (sum, p) => sum + p.stars);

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

  Future<CompletionReward> recordCompletion({
    required int levelId,
    required int moves,
    required int parMoves,
    bool usedHint = false,
  }) async {
    final earned = computeStars(moves, parMoves);
    final existing = _progress[levelId];
    final prevStars = existing?.stars ?? 0;
    final bestStars = earned > prevStars ? earned : prevStars;
    final bestMoves = existing == null
        ? moves
        : (moves < existing.bestMoves ? moves : existing.bestMoves);

    _progress[levelId] = LevelProgress(
      stars: bestStars,
      bestMoves: bestMoves,
    );

    // XP & Hint charge rewards
    int xpGain = prevStars == 0 ? 45 + earned * 15 : (earned > prevStars ? 25 : 10);
    int hintsGain = 0;
    if (!usedHint) {
      _noHintWins++;
      xpGain += 10;
    }
    // First-time 3-star completion grants +1 hint charge!
    if (earned == 3 && prevStars < 3) {
      hintsGain += 1;
    }

    _xp += xpGain;
    _hintCharges += hintsGain;

    final unlocked = _evaluateAchievements();
    for (final a in unlocked) {
      xpGain += a.rewardXp;
      hintsGain += a.rewardHints;
    }

    notifyListeners();
    await _persist();
    return CompletionReward(
      earnedStars: earned,
      xpGained: xpGain,
      hintsGained: hintsGain,
      newlyUnlocked: unlocked,
    );
  }

  // ---------------------------------------------------------------------------
  // Endless Mode
  // ---------------------------------------------------------------------------

  Future<CompletionReward> recordEndlessSolved({
    EndlessDifficulty difficulty = EndlessDifficulty.medium,
    int earnedStars = 3,
    bool usedHint = false,
  }) async {
    _endlessSolvedTotal++;
    _endlessCurrentStreak++;
    if (_endlessCurrentStreak > _endlessBestStreak) {
      _endlessBestStreak = _endlessCurrentStreak;
    }
    if (difficulty == EndlessDifficulty.extra) {
      _endlessExtraWins++;
    }
    if (!usedHint) {
      _noHintWins++;
    }

    int xpGain = difficulty.baseXp + (earnedStars == 3 ? 15 : 0);
    int hintsGain = 0;
    if (_endlessCurrentStreak % 3 == 0) {
      hintsGain += 1;
    }

    _xp += xpGain;
    _hintCharges += hintsGain;

    final unlocked = _evaluateAchievements();
    for (final a in unlocked) {
      xpGain += a.rewardXp;
      hintsGain += a.rewardHints;
    }

    notifyListeners();
    await _persist();
    return CompletionReward(
      earnedStars: earnedStars,
      xpGained: xpGain,
      hintsGained: hintsGain,
      newlyUnlocked: unlocked,
    );
  }

  Future<void> recordEndlessSkipped() async {
    if (_endlessCurrentStreak == 0) return;
    _endlessCurrentStreak = 0;
    notifyListeners();
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // Daily Challenge
  // ---------------------------------------------------------------------------

  bool isDailyCompleted(DateTime date) =>
      _dailyCompletedDates.contains(LevelGenerator.dateKey(date));

  int dailyCurrentStreak([DateTime? now]) {
    final today = now ?? DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!isDailyCompleted(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int streak = 0;
    while (isDailyCompleted(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<CompletionReward> recordDailySolved(
    DateTime date, {
    int earnedStars = 3,
    bool usedHint = false,
  }) async {
    final key = LevelGenerator.dateKey(date);
    final isFirstTimeToday = _dailyCompletedDates.add(key);
    final streak = dailyCurrentStreak(date);
    if (streak > _dailyBestStreak) {
      _dailyBestStreak = streak;
    }
    if (!usedHint && isFirstTimeToday) {
      _noHintWins++;
    }

    int xpGain = isFirstTimeToday ? 120 : 20;
    int hintsGain = isFirstTimeToday ? 2 : 0;

    _xp += xpGain;
    _hintCharges += hintsGain;

    final unlocked = _evaluateAchievements();
    for (final a in unlocked) {
      xpGain += a.rewardXp;
      hintsGain += a.rewardHints;
    }

    notifyListeners();
    await _persist();
    return CompletionReward(
      earnedStars: earnedStars,
      xpGained: xpGain,
      hintsGained: hintsGain,
      newlyUnlocked: unlocked,
    );
  }

  // ---------------------------------------------------------------------------
  // Blitz (Time Attack) & Party Duel
  // ---------------------------------------------------------------------------

  Future<CompletionReward> recordBlitzRun({
    required int score,
    required int solved,
  }) async {
    if (score > _blitzBestScore) _blitzBestScore = score;
    if (solved > _blitzBestSolved) _blitzBestSolved = solved;

    int xpGain = solved * 20;
    int hintsGain = solved >= 5 ? 1 : 0;
    _xp += xpGain;
    _hintCharges += hintsGain;

    final unlocked = _evaluateAchievements();
    for (final a in unlocked) {
      xpGain += a.rewardXp;
      hintsGain += a.rewardHints;
    }

    notifyListeners();
    await _persist();
    return CompletionReward(
      earnedStars: solved >= 5 ? 3 : (solved >= 2 ? 2 : 1),
      xpGained: xpGain,
      hintsGained: hintsGain,
      newlyUnlocked: unlocked,
    );
  }

  Future<CompletionReward> recordDuelPlayed({int roundsCompleted = 1}) async {
    _duelsPlayed++;
    int xpGain = 50 + roundsCompleted * 15;
    int hintsGain = 0;
    _xp += xpGain;

    final unlocked = _evaluateAchievements();
    for (final a in unlocked) {
      xpGain += a.rewardXp;
      hintsGain += a.rewardHints;
    }

    notifyListeners();
    await _persist();
    return CompletionReward(
      earnedStars: 3,
      xpGained: xpGain,
      hintsGained: hintsGain,
      newlyUnlocked: unlocked,
    );
  }

  // ---------------------------------------------------------------------------
  // Achievements evaluation
  // ---------------------------------------------------------------------------

  List<AchievementDef> _evaluateAchievements() {
    final checks = <String, bool>{
      'first_light': completedCount >= 1,
      'chapter_1': completedInChapter(1) >= 10,
      'chapter_2': completedInChapter(2) >= 10,
      'chapter_3': completedInChapter(3) >= 10,
      'chapter_4': completedInChapter(4) >= 10,
      'stars_15': totalStars >= 15,
      'stars_45': totalStars >= 45,
      'stars_90': totalStars >= 90,
      'no_hints_5': _noHintWins >= 5,
      'endless_5': _endlessSolvedTotal >= 5,
      'endless_streak_5': _endlessBestStreak >= 5,
      'endless_extra_win': _endlessExtraWins >= 1,
      'daily_first': _dailyCompletedDates.isNotEmpty,
      'daily_streak_3': _dailyBestStreak >= 3,
      'blitz_5': _blitzBestSolved >= 5,
      'duel_first': _duelsPlayed >= 1,
    };

    final newlyUnlocked = <AchievementDef>[];
    for (final entry in checks.entries) {
      if (entry.value && _unlockedAchievements.add(entry.key)) {
        final def = achievementById(entry.key);
        if (def != null) {
          _xp += def.rewardXp;
          _hintCharges += def.rewardHints;
          newlyUnlocked.add(def);
        }
      }
    }
    return newlyUnlocked;
  }

  Future<void> resetAll() async {
    _progress.clear();
    _endlessSolvedTotal = 0;
    _endlessCurrentStreak = 0;
    _endlessBestStreak = 0;
    _endlessExtraWins = 0;
    _xp = 0;
    _hintCharges = initialHintCharges;
    _selectedTheme = BoardThemeId.obsidian;
    AppTheme.setPalette(_selectedTheme);
    _unlockedAchievements.clear();
    _dailyCompletedDates.clear();
    _dailyBestStreak = 0;
    _blitzBestScore = 0;
    _blitzBestSolved = 0;
    _duelsPlayed = 0;
    _noHintWins = 0;
    notifyListeners();
    await _persist();
  }
}
