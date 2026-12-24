import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class HowToPlaySheet extends StatelessWidget {
  const HowToPlaySheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: AppTheme.tileEmptyBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
                'Правила и оптика',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Кристаллы-мишени на поле — это цель каждого уровня. Направьте лазерный луч на все кристаллы одновременно, чтобы победить.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 18),
              _LegendItem(
                icon: Icons.diamond_rounded,
                color: AppTheme.emerald,
                title: 'Кристаллы-мишени (Главная цель)',
                desc:
                    'Зажгите все кристаллы на поле лучом нужного цвета. Луч проходит сквозь кристаллы насквозь.',
              ),
              _LegendItem(
                icon: Icons.rotate_right_rounded,
                color: AppTheme.gold,
                title: 'Поворотная деталь (золотая рамка)',
                desc: 'Нажмите, чтобы повернуть зеркало или призму на 90°.',
              ),
              _LegendItem(
                icon: Icons.open_with_rounded,
                color: AppTheme.cyan,
                title: 'Подвижная деталь (голубая рамка)',
                desc:
                    'Перетаскивайте пальцем на любую свободную клетку. Нажатие вращает зеркало.',
              ),
              _LegendItem(
                icon: Icons.call_split_rounded,
                color: AppTheme.cyan,
                title: 'Полупрозрачная призма',
                desc:
                    'Расщепляет луч на два: один проходит прямо, второй отражается под 90°.',
              ),
              const _LegendItem(
                icon: Icons.blur_circular_rounded,
                color: Color(0xFFA970FF),
                title: 'Парные порталы',
                desc:
                    'Телепортируют луч в парный портал того же цвета, сохраняя направление.',
              ),
              _LegendItem(
                icon: Icons.filter_tilt_shift_rounded,
                color: AppTheme.magenta,
                title: 'Цветовые фильтры',
                desc:
                    'Перекрашивают проходящий луч. Цветные кристаллы требуют луч своего цвета.',
              ),
              _LegendItem(
                icon: Icons.lightbulb_rounded,
                color: AppTheme.gold,
                title: 'Умная подсказка и заряды',
                desc:
                    'Первое нажатие тратит 1 заряд и подсвечивает ход стрелкой. Кнопка «Применить» выполняет его. Заряды даются за 3★, серии, День и достижения.',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.bgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Понятно',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String desc;

  const _LegendItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
