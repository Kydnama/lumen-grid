import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/levels.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/how_to_play_sheet.dart';
import 'blitz_screen.dart';
import 'chapters_screen.dart';
import 'daily_screen.dart';
import 'duel_screen.dart';
import 'endless_screen.dart';
import 'game_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProgressStore progressStore;

  const HomeScreen({super.key, required this.progressStore});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  void _openLevel(int levelId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          initialLevelId: levelId,
          progressStore: widget.progressStore,
        ),
      ),
    );
  }

  void _openEndless() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EndlessScreen(progressStore: widget.progressStore),
      ),
    );
  }

  void _openDaily() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DailyScreen(progressStore: widget.progressStore),
      ),
    );
  }

  void _openBlitz() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlitzScreen(progressStore: widget.progressStore),
      ),
    );
  }

  void _openDuel() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DuelScreen(progressStore: widget.progressStore),
      ),
    );
  }

  void _openChapters() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChaptersScreen(progressStore: widget.progressStore),
      ),
    );
  }

  void _openProfile({int initialTab = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          progressStore: widget.progressStore,
          initialTab: initialTab,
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

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return ListenableBuilder(
          listenable: widget.progressStore,
          builder: (context, _) {
            return Container(
              decoration: BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: AppTheme.tileEmptyBorder)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.textMuted,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Настройки',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Звуковые эффекты',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Кристальные перезвоны, щелчки и фанфары победы',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      value: widget.progressStore.soundEnabled,
                      activeThumbColor: AppTheme.cyan,
                      onChanged: (v) async {
                        await widget.progressStore.setSoundEnabled(v);
                        if (v) SoundEngine.instance.playTargetLit();
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Виброотклик',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Лёгкая вибрация при вращении и победе',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      value: widget.progressStore.hapticsEnabled,
                      activeThumbColor: AppTheme.gold,
                      onChanged: (v) =>
                          widget.progressStore.setHapticsEnabled(v),
                    ),
                    Divider(color: AppTheme.tileEmptyBorder),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: Color(0xFFFF6B6B),
                      ),
                      title: const Text(
                        'Сбросить прогресс',
                        style: TextStyle(
                          color: Color(0xFFFF6B6B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Удалить звёзды, достижения, ранги и серии',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            backgroundColor: AppTheme.bgCard,
                            title: const Text('Сбросить прогресс?'),
                            content: const Text(
                              'Все пройденные уровни, звёзды, достижения и рекорды будут очищены.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(dCtx).pop(false),
                                child: const Text('Отмена'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF5252),
                                ),
                                onPressed: () => Navigator.of(dCtx).pop(true),
                                child: const Text('Сбросить'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await widget.progressStore.resetAll();
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _HeroBackdropPainter(phase: _bgController.value),
                );
              },
            ),
          ),
          SafeArea(
            child: ListenableBuilder(
              listenable: widget.progressStore,
              builder: (context, _) {
                final store = widget.progressStore;
                final nextId = store.nextPlayableLevelId;
                final hasStarted = store.completedCount > 0;
                final rank = store.currentRank;
                final dailyDone = store.isDailyCompleted(DateTime.now());

                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    children: [
                      // Top meta bar: Rank pill, Stars, Hint Charges, Settings
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _openProfile(initialTab: 0),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.bgCard.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppTheme.gold.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(rank.icon,
                                        color: AppTheme.gold, size: 17),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${rank.titleRu} • ${store.xp} XP',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _BadgePill(
                            icon: Icons.star_rounded,
                            iconColor: AppTheme.gold,
                            text: '${store.totalStars}',
                            onTap: () => _openProfile(initialTab: 1),
                          ),
                          const SizedBox(width: 6),
                          _BadgePill(
                            icon: Icons.lightbulb_rounded,
                            iconColor: AppTheme.cyan,
                            text: '${store.hintCharges}',
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: _openSettings,
                            tooltip: 'Настройки',
                            style: IconButton.styleFrom(
                              backgroundColor:
                                  AppTheme.bgCard.withValues(alpha: 0.85),
                              side: BorderSide(color: AppTheme.tileEmptyBorder),
                              padding: const EdgeInsets.all(8),
                              minimumSize: const Size(38, 38),
                            ),
                            icon: const Icon(
                              Icons.tune_rounded,
                              color: AppTheme.textPrimary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),

                      const Spacer(flex: 2),

                      // Hero Emblem & Title
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppTheme.gold.withValues(alpha: 0.35),
                              AppTheme.cyan.withValues(alpha: 0.12),
                              Colors.transparent,
                            ],
                          ),
                          border: Border.all(
                            color: AppTheme.gold.withValues(alpha: 0.65),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          Icons.diamond_outlined,
                          size: 36,
                          color: AppTheme.gold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'LUMEN GRID',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Кампания: ${store.completedCount}/${kLevels.length}  •  Ачивки: ${store.unlockedAchievements.length}/16',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const Spacer(flex: 2),

                      // Primary CTA — Campaign
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _openLevel(nextId),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.gold,
                            foregroundColor: AppTheme.bgDeep,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 8,
                            shadowColor:
                                AppTheme.goldGlow.withValues(alpha: 0.5),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 26),
                          label: Text(
                            hasStarted
                                ? 'Продолжить • Уровень $nextId'
                                : 'Начать игру',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2x2 Game Modes Grid
                      Row(
                        children: [
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.all_inclusive_rounded,
                              accent: AppTheme.cyan,
                              title: 'Бесконечный',
                              subtitle: '6×6 • 7×7 • 8×8 • 9×9',
                              onTap: _openEndless,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ModeCard(
                              icon: dailyDone
                                  ? Icons.verified_rounded
                                  : Icons.today_rounded,
                              accent:
                                  dailyDone ? AppTheme.emerald : AppTheme.gold,
                              title: 'День',
                              subtitle: dailyDone
                                  ? 'Пройдено ✓ (${store.dailyCurrentStreak()}🔥)'
                                  : '+120 XP • +2 💡',
                              onTap: _openDaily,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.timer_rounded,
                              accent: AppTheme.magenta,
                              title: 'Блиц 3 мин',
                              subtitle: store.blitzBestScore > 0
                                  ? 'Рекорд: ${store.blitzBestScore}'
                                  : 'На время и очки',
                              onTap: _openBlitz,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ModeCard(
                              icon: Icons.groups_rounded,
                              accent: AppTheme.emerald,
                              title: 'Дуэль 1 на 1',
                              subtitle: 'С другом: 60с → 50с…',
                              onTap: _openDuel,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Compact Bottom Row
                      Row(
                        children: [
                          Expanded(
                            child: _FooterBtn(
                              icon: Icons.grid_view_rounded,
                              label: 'Главы',
                              onTap: _openChapters,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _FooterBtn(
                              icon: Icons.palette_rounded,
                              label: 'Темы',
                              onTap: () => _openProfile(initialTab: 1),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _FooterBtn(
                              icon: Icons.help_outline_rounded,
                              label: 'Правила',
                              onTap: _openHowToPlay,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        decoration: BoxDecoration(
          color: AppTheme.bgCard.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: accent, size: 21),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accent.withValues(alpha: 0.9),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FooterBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTheme.bgCard.withValues(alpha: 0.72),
        foregroundColor: AppTheme.textPrimary,
        side: BorderSide(color: AppTheme.tileEmptyBorder),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;
  final VoidCallback? onTap;

  const _BadgePill({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.bgCard.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.tileEmptyBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 15),
            const SizedBox(width: 4),
            Text(
              text,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBackdropPainter extends CustomPainter {
  final double phase;

  const _HeroBackdropPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppTheme.tileEmptyBorder.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    const spacing = 46.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final pulse = 0.65 + 0.35 * math.sin(phase * math.pi * 2);
    final pA = Offset(0, size.height * 0.24);
    final pB = Offset(size.width * 0.52, size.height * 0.38);
    final pC = Offset(size.width, size.height * 0.18);
    final pD = Offset(size.width * 0.22, size.height * 0.78);
    final pE = Offset(size.width, size.height * 0.66);

    _drawGlowBeam(canvas, pA, pB, AppTheme.gold, 0.28 * pulse);
    _drawGlowBeam(canvas, pB, pC, AppTheme.cyan, 0.24 * pulse);
    _drawGlowBeam(canvas, pB, pD, AppTheme.magenta, 0.22 * pulse);
    _drawGlowBeam(canvas, pD, pE, AppTheme.cyan, 0.18 * pulse);

    for (final node in [pB, pD]) {
      canvas.drawCircle(
        node,
        14,
        Paint()
          ..color = AppTheme.gold.withValues(alpha: 0.22 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.drawCircle(
        node,
        4,
        Paint()..color = Colors.white.withValues(alpha: 0.7),
      );
    }
  }

  void _drawGlowBeam(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double alpha,
  ) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color.withValues(alpha: alpha * 1.6)
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroBackdropPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
