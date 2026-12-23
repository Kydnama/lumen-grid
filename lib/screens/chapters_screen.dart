import 'package:material_ui/material_ui.dart';
import '../data/levels.dart';
import '../models/level_definition.dart';
import '../services/progress_store.dart';
import '../theme/app_theme.dart';
import 'game_screen.dart';

class ChaptersScreen extends StatelessWidget {
  final ProgressStore progressStore;

  const ChaptersScreen({super.key, required this.progressStore});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Главы и уровни',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          ListenableBuilder(
            listenable: progressStore,
            builder: (context, _) {
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.star_rounded, color: AppTheme.gold, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${progressStore.totalStars}/${progressStore.maxTotalStars}',
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: progressStore,
        builder: (context, _) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            itemCount: kChapters.length,
            separatorBuilder: (_, _) => const SizedBox(height: 18),
            itemBuilder: (context, idx) {
              final chapter = kChapters[idx];
              final levels =
                  kLevels.where((l) => l.chapter == chapter.id).toList();
              return _ChapterCard(
                chapter: chapter,
                levels: levels,
                progressStore: progressStore,
                onSelectLevel: (levelId) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GameScreen(
                        initialLevelId: levelId,
                        progressStore: progressStore,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  final ChapterInfo chapter;
  final List<LevelDefinition> levels;
  final ProgressStore progressStore;
  final ValueChanged<int> onSelectLevel;

  const _ChapterCard({
    required this.chapter,
    required this.levels,
    required this.progressStore,
    required this.onSelectLevel,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.beamColor(chapter.accent);
    final completed = progressStore.completedInChapter(chapter.id);
    final stars = progressStore.starsInChapter(chapter.id);
    final maxStars = levels.length * 3;
    final nextId = progressStore.nextPlayableLevelId;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'ГЛАВА ${chapter.id}',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const Spacer(),
              Icon(Icons.star_rounded, color: AppTheme.gold, size: 16),
              const SizedBox(width: 4),
              Text(
                '$stars / $maxStars',
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            chapter.title,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            chapter.subtitle,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: levels.isEmpty ? 0 : completed / levels.length,
              minHeight: 5,
              backgroundColor: AppTheme.bgSurface,
              color: accent,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: levels.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final level = levels[index];
              final unlocked = progressStore.isLevelUnlocked(level.id);
              final levelStars = progressStore.starsFor(level.id);
              final isCurrent = level.id == nextId;

              return InkWell(
                onTap: unlocked ? () => onSelectLevel(level.id) : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: !unlocked
                        ? AppTheme.bgSurface.withValues(alpha: 0.6)
                        : isCurrent
                            ? accent.withValues(alpha: 0.2)
                            : AppTheme.tileEmpty,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: !unlocked
                          ? AppTheme.tileEmptyBorder.withValues(alpha: 0.35)
                          : isCurrent
                              ? accent
                              : levelStars > 0
                                  ? AppTheme.emerald.withValues(alpha: 0.55)
                                  : AppTheme.tileEmptyBorder,
                      width: isCurrent ? 1.8 : 1.1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!unlocked)
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: AppTheme.textMuted,
                        )
                      else ...[
                        Text(
                          '${level.id}',
                          style: TextStyle(
                            color: isCurrent ? accent : AppTheme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (s) {
                            return Icon(
                              s < levelStars
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              size: 11,
                              color: s < levelStars
                                  ? AppTheme.gold
                                  : AppTheme.textMuted.withValues(alpha: 0.6),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
