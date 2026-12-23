import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/levels.dart';
import '../services/progress_store.dart';
import '../services/sound_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/how_to_play_sheet.dart';
import 'chapters_screen.dart';
import 'endless_screen.dart';
import 'game_screen.dart';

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

  void _openChapters() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChaptersScreen(progressStore: widget.progressStore),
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
              decoration: const BoxDecoration(
                color: AppTheme.bgSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                      onChanged: (v) => widget.progressStore.setHapticsEnabled(v),
                    ),
                    const Divider(color: AppTheme.tileEmptyBorder),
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
                        'Удалить все локальные звёзды и рекорды',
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
                              'Все пройденные уровни, звёзды и серия бесконечного режима будут очищены.',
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

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Column(
                    children: [
                      // Top bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _BadgePill(
                            icon: Icons.star_rounded,
                            iconColor: AppTheme.gold,
                            text: '${store.totalStars} / ${store.maxTotalStars}',
                          ),
                          Row(
                            children: [
                              if (store.endlessBestStreak > 0) ...[
                                _BadgePill(
                                  icon: Icons.local_fire_department_rounded,
                                  iconColor: AppTheme.cyan,
                                  text: '${store.endlessBestStreak}',
                                ),
                                const SizedBox(width: 8),
                              ],
                              IconButton(
                                onPressed: _openSettings,
                                tooltip: 'Настройки',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      AppTheme.bgCard.withValues(alpha: 0.8),
                                  side: const BorderSide(
                                    color: AppTheme.tileEmptyBorder,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.tune_rounded,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const Spacer(flex: 2),

                      // Emblem & Title
                      Container(
                        width: 84,
                        height: 84,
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
                        child: const Icon(
                          Icons.diamond_outlined,
                          size: 42,
                          color: AppTheme.gold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'LUMEN GRID',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Зеркала, призмы и свет',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 16,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Кампания: ${store.completedCount} из ${kLevels.length}'
                        '${store.endlessSolvedTotal > 0 ? '  •  Бесконечный: ${store.endlessSolvedTotal}' : ''}',
                        style: const TextStyle(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const Spacer(flex: 3),

                      // Primary CTA — Campaign
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => _openLevel(nextId),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.gold,
                            foregroundColor: AppTheme.bgDeep,
                            padding: const EdgeInsets.symmetric(vertical: 17),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            elevation: 8,
                            shadowColor: AppTheme.goldGlow.withValues(alpha: 0.5),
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
                      const SizedBox(height: 11),

                      // Endless Generator Mode CTA
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openEndless,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppTheme.cyan.withValues(alpha: 0.12),
                            foregroundColor: AppTheme.cyan,
                            side: BorderSide(
                              color: AppTheme.cyan.withValues(alpha: 0.55),
                              width: 1.4,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: const Icon(Icons.all_inclusive_rounded, size: 22),
                          label: const Text(
                            'Бесконечный генератор',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 11),

                      // Secondary buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openChapters,
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    AppTheme.bgCard.withValues(alpha: 0.72),
                                foregroundColor: AppTheme.textPrimary,
                                side: const BorderSide(
                                  color: AppTheme.tileEmptyBorder,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.grid_view_rounded, size: 20),
                              label: const Text(
                                'Главы',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openHowToPlay,
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    AppTheme.bgCard.withValues(alpha: 0.72),
                                foregroundColor: AppTheme.textPrimary,
                                side: const BorderSide(
                                  color: AppTheme.tileEmptyBorder,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(
                                Icons.help_outline_rounded,
                                size: 20,
                              ),
                              label: const Text(
                                'Правила',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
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

class _BadgePill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;

  const _BadgePill({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgCard.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.tileEmptyBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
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
