class GameAchievement {
  const GameAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final bool unlocked;

  GameAchievement copyWith({bool? unlocked}) {
    return GameAchievement(
      id: id,
      title: title,
      description: description,
      unlocked: unlocked ?? this.unlocked,
    );
  }
}

class GameAchievementEvaluator {
  const GameAchievementEvaluator._();

  static List<GameAchievement> evaluate({
    required int totalDismantles,
    required int totalCleanCycles,
    required int helpedCount,
    required int collectionCount,
  }) {
    return <GameAchievement>[
      GameAchievement(
        id: 'first_dismantle',
        title: 'Первая деталь',
        description: 'Разобрать первую деталь в гараже.',
        unlocked: totalDismantles >= 1,
      ),
      GameAchievement(
        id: 'clean_master',
        title: 'Чистый гараж',
        description: 'Завершить уборку зоны.',
        unlocked: totalCleanCycles >= 1,
      ),
      GameAchievement(
        id: 'helper',
        title: 'Механик-помощник',
        description: 'Помочь участнику в гараже.',
        unlocked: helpedCount >= 1,
      ),
      GameAchievement(
        id: 'collector',
        title: 'Коллекционер',
        description: 'Собрать 3 разных предмета.',
        unlocked: collectionCount >= 3,
      ),
    ];
  }
}
