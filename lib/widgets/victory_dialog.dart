import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class VictoryDialog extends StatelessWidget {
  final int levelId;
  final String levelTitle;
  final int moves;
  final int parMoves;
  final int stars;
  final bool hasNextLevel;
  final VoidCallback onReplay;
  final VoidCallback? onNextLevel;
  final VoidCallback onChapters;

  const VictoryDialog({
    super.key,
    required this.levelId,
    required this.levelTitle,
    required this.moves,
    required this.parMoves,
    required this.stars,
    required this.hasNextLevel,
    required this.onReplay,
    required this.onNextLevel,
    required this.onChapters,
  });

  @override
  Widget build(BuildContext context) {
    final headline = stars == 3
        ? 'Идеально!'
        : stars == 2
            ? 'Отлично!'
            : 'Уровень пройден!';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: AppTheme.emerald.withValues(alpha: 0.55),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.emerald.withValues(alpha: 0.2),
              blurRadius: 32,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.emerald.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'УРОВЕНЬ $levelId • $levelTitle',
                style: const TextStyle(
                  color: AppTheme.emerald,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              headline,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final earned = i < stars;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    earned ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: i == 1 ? 52 : 42,
                    color: earned ? AppTheme.gold : AppTheme.textMuted,
                    shadows: earned
                        ? [
                            Shadow(
                              color: AppTheme.goldGlow.withValues(alpha: 0.7),
                              blurRadius: 16,
                            ),
                          ]
                        : null,
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StatChip(label: 'Ходы', value: '$moves'),
                  Container(
                    width: 1,
                    height: 28,
                    color: AppTheme.tileEmptyBorder,
                  ),
                  _StatChip(label: 'Цель (3★)', value: '≤ $parMoves'),
                ],
              ),
            ),
            const SizedBox(height: 22),
            if (hasNextLevel && onNextLevel != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onNextLevel,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.bgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text(
                    'Следующий уровень',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReplay,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.tileEmptyBorder),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Заново'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onChapters,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.tileEmptyBorder),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.grid_view_rounded, size: 18),
                    label: const Text('Уровни'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
