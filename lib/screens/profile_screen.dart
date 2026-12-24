import 'package:material_ui/material_ui.dart';
import '../models/meta_models.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final ProgressStore progressStore;
  final int initialTab;

  const ProfileScreen({
    super.key,
    required this.progressStore,
    this.initialTab = 0,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: ListenableBuilder(
        listenable: progressStore,
        builder: (context, _) {
          return Scaffold(
            appBar: AppBar(
              title: const Text(
                'Профиль и награды',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              bottom: TabBar(
                indicatorColor: AppTheme.gold,
                labelColor: AppTheme.gold,
                unselectedLabelColor: AppTheme.textSecondary,
                tabs: const [
                  Tab(icon: Icon(Icons.emoji_events_rounded), text: 'Ранг и ачивки'),
                  Tab(icon: Icon(Icons.palette_rounded), text: 'Темы и скины'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _RankAndAchievementsTab(store: progressStore),
                _ThemesTab(store: progressStore),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RankAndAchievementsTab extends StatelessWidget {
  final ProgressStore store;

  const _RankAndAchievementsTab({required this.store});

  @override
  Widget build(BuildContext context) {
    final rank = store.currentRank;
    final next = store.nextRank;
    final unlocked = store.unlockedAchievements;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Rank card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.55),
              width: 1.4,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.gold.withValues(alpha: 0.16),
                      border: Border.all(color: AppTheme.gold, width: 1.5),
                    ),
                    child: Icon(rank.icon, color: AppTheme.gold, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'РАНГ ${rank.level} / ${kRanks.length}',
                          style: TextStyle(
                            color: AppTheme.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          rank.titleRu,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          next != null
                              ? '${store.xp} / ${next.minXp} XP до «${next.titleRu}»'
                              : '${store.xp} XP • Максимальный ранг!',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: store.rankProgress,
                  minHeight: 7,
                  backgroundColor: AppTheme.bgSurface,
                  color: AppTheme.gold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MiniKpi('Звёзды', '${store.totalStars}★', AppTheme.gold),
                  _MiniKpi('Подсказки', '${store.hintCharges}💡', AppTheme.cyan),
                  _MiniKpi('Дни подряд', '${store.dailyBestStreak}🔥', AppTheme.emerald),
                  _MiniKpi('Блиц', '${store.blitzBestScore}', AppTheme.magenta),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Достижения',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${unlocked.length} / ${kAchievements.length}',
              style: TextStyle(
                color: AppTheme.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...kAchievements.map((a) {
          final isUnlocked = unlocked.contains(a.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isUnlocked
                  ? AppTheme.bgCard
                  : AppTheme.bgSurface.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isUnlocked
                    ? AppTheme.emerald.withValues(alpha: 0.65)
                    : AppTheme.tileEmptyBorder.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (isUnlocked ? AppTheme.emerald : AppTheme.textMuted)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isUnlocked ? a.icon : Icons.lock_outline_rounded,
                    color: isUnlocked ? AppTheme.emerald : AppTheme.textMuted,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.titleRu,
                        style: TextStyle(
                          color: isUnlocked
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        a.descRu,
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '+${a.rewardXp} XP',
                      style: TextStyle(
                        color: isUnlocked ? AppTheme.emerald : AppTheme.gold,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '+${a.rewardHints} 💡',
                      style: TextStyle(
                        color: AppTheme.cyan,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _ThemesTab extends StatelessWidget {
  final ProgressStore store;

  const _ThemesTab({required this.store});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.tileEmptyBorder),
          ),
          child: Row(
            children: [
              Icon(Icons.star_rounded, color: AppTheme.gold, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'У вас ${store.totalStars} ★ из ${store.maxTotalStars}. Собирайте звёзды в кампании, чтобы открывать новые темы доски и цвета лучей!',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...kOpticalPalettes.map((palette) {
          final unlocked = store.isThemeUnlocked(palette.id);
          final selected = store.selectedTheme == palette.id;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: palette.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? palette.gold
                    : palette.tileEmptyBorder.withValues(alpha: 0.8),
                width: selected ? 2.2 : 1.1,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: unlocked
                  ? () async {
                      SoundEngine.instance.playTargetLit();
                      await store.selectTheme(palette.id);
                    }
                  : () {
                      SoundEngine.instance.playInvalid();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Нужно ${palette.requiredStars} ★ (сейчас ${store.totalStars} ★)',
                          ),
                        ),
                      );
                    },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Color swatch preview
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: palette.bgDeep,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.tileEmptyBorder),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _SwatchDot(palette.gold),
                              const SizedBox(width: 4),
                              _SwatchDot(palette.cyan),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _SwatchDot(palette.magenta),
                              const SizedBox(width: 4),
                              _SwatchDot(palette.emerald),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            palette.nameRu,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            palette.subtitleRu,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (selected)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.emerald.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Активна',
                          style: TextStyle(
                            color: palette.emerald,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      )
                    else if (unlocked)
                      Text(
                        'Выбрать',
                        style: TextStyle(
                          color: palette.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: AppTheme.textMuted,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${palette.requiredStars}★',
                            style: TextStyle(
                              color: palette.gold,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SwatchDot extends StatelessWidget {
  final Color color;

  const _SwatchDot(this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 4)],
      ),
    );
  }
}

class _MiniKpi extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniKpi(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
        ),
      ],
    );
  }
}
