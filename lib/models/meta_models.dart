import 'package:material_ui/material_ui.dart';

class RankInfo {
  final int level;
  final String titleRu;
  final int minXp;
  final IconData icon;

  const RankInfo({
    required this.level,
    required this.titleRu,
    required this.minXp,
    required this.icon,
  });
}

const List<RankInfo> kRanks = [
  RankInfo(
    level: 1,
    titleRu: 'Ученик Света',
    minXp: 0,
    icon: Icons.auto_awesome_outlined,
  ),
  RankInfo(
    level: 2,
    titleRu: 'Оптик',
    minXp: 150,
    icon: Icons.flare_rounded,
  ),
  RankInfo(
    level: 3,
    titleRu: 'Инженер Лучей',
    minXp: 400,
    icon: Icons.hub_rounded,
  ),
  RankInfo(
    level: 4,
    titleRu: 'Хранитель Призмы',
    minXp: 800,
    icon: Icons.diamond_rounded,
  ),
  RankInfo(
    level: 5,
    titleRu: 'Мастер Спектра',
    minXp: 1400,
    icon: Icons.wb_iridescent_rounded,
  ),
  RankInfo(
    level: 6,
    titleRu: 'Архитектор Света',
    minXp: 2300,
    icon: Icons.psychology_rounded,
  ),
  RankInfo(
    level: 7,
    titleRu: 'Гроссмейстер Lumen',
    minXp: 3500,
    icon: Icons.workspace_premium_rounded,
  ),
];

class AchievementDef {
  final String id;
  final String titleRu;
  final String descRu;
  final IconData icon;
  final int rewardXp;
  final int rewardHints;

  const AchievementDef({
    required this.id,
    required this.titleRu,
    required this.descRu,
    required this.icon,
    this.rewardXp = 50,
    this.rewardHints = 1,
  });
}

const List<AchievementDef> kAchievements = [
  AchievementDef(
    id: 'first_light',
    titleRu: 'Первая искра',
    descRu: 'Пройдите любой уровень кампании',
    icon: Icons.bolt_rounded,
    rewardXp: 40,
    rewardHints: 1,
  ),
  AchievementDef(
    id: 'chapter_1',
    titleRu: 'Мастер отражений',
    descRu: 'Пройдите все 10 уровней Главы 1',
    icon: Icons.filter_1_rounded,
    rewardXp: 120,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'chapter_2',
    titleRu: 'Повелитель призм',
    descRu: 'Пройдите все 10 уровней Главы 2',
    icon: Icons.call_split_rounded,
    rewardXp: 150,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'chapter_3',
    titleRu: 'Хроматик',
    descRu: 'Пройдите все 10 уровней Главы 3',
    icon: Icons.palette_rounded,
    rewardXp: 180,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'chapter_4',
    titleRu: 'Легенда 9×9',
    descRu: 'Пройдите все 10 уровней Главы 4 Экстра',
    icon: Icons.grid_4x4_rounded,
    rewardXp: 300,
    rewardHints: 3,
  ),
  AchievementDef(
    id: 'stars_15',
    titleRu: 'Коллекционер звёзд',
    descRu: 'Соберите 15 звёзд в кампании',
    icon: Icons.star_half_rounded,
    rewardXp: 60,
    rewardHints: 1,
  ),
  AchievementDef(
    id: 'stars_45',
    titleRu: 'Звёздный архитектор',
    descRu: 'Соберите 45 звёзд в кампании',
    icon: Icons.star_rounded,
    rewardXp: 140,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'stars_90',
    titleRu: 'Сияние совершенства',
    descRu: 'Соберите 90 звёзд в кампании',
    icon: Icons.auto_awesome_rounded,
    rewardXp: 250,
    rewardHints: 3,
  ),
  AchievementDef(
    id: 'no_hints_5',
    titleRu: 'Своим умом',
    descRu: 'Решите 5 уровней без использования подсказок',
    icon: Icons.lightbulb_circle_rounded,
    rewardXp: 80,
    rewardHints: 1,
  ),
  AchievementDef(
    id: 'endless_5',
    titleRu: 'Бесконечный поток',
    descRu: 'Решите 5 головоломок в Бесконечном режиме',
    icon: Icons.all_inclusive_rounded,
    rewardXp: 80,
    rewardHints: 1,
  ),
  AchievementDef(
    id: 'endless_streak_5',
    titleRu: 'Огненная серия',
    descRu: 'Наберите серию из 5 побед подряд в генераторе',
    icon: Icons.local_fire_department_rounded,
    rewardXp: 130,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'endless_extra_win',
    titleRu: 'Покоритель Экстра',
    descRu: 'Решите головоломку Экстра 9×9 в генераторе',
    icon: Icons.diamond_rounded,
    rewardXp: 150,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'daily_first',
    titleRu: 'Ритуал дня',
    descRu: 'Пройдите своё первое Ежедневное испытание',
    icon: Icons.today_rounded,
    rewardXp: 100,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'daily_streak_3',
    titleRu: 'Привычка гения',
    descRu: 'Пройдите Ежедневное испытание 3 дня подряд',
    icon: Icons.calendar_month_rounded,
    rewardXp: 200,
    rewardHints: 3,
  ),
  AchievementDef(
    id: 'blitz_5',
    titleRu: 'Молниеносный ум',
    descRu: 'Решите 5 головоломок за один забег в Блице',
    icon: Icons.timer_rounded,
    rewardXp: 140,
    rewardHints: 2,
  ),
  AchievementDef(
    id: 'duel_first',
    titleRu: 'Дуэлянт',
    descRu: 'Сыграйте матч в режиме «Дуэль 1 на 1» с другом',
    icon: Icons.groups_rounded,
    rewardXp: 100,
    rewardHints: 2,
  ),
];

AchievementDef? achievementById(String id) {
  for (final a in kAchievements) {
    if (a.id == id) return a;
  }
  return null;
}
