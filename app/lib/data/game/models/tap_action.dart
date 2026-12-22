enum TapActionType { dismantle, clean, help }

class TapAction {
  const TapAction({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.energyCost,
    required this.xpReward,
    required this.nutsReward,
    this.dropChance = 0,
  });

  final String id;
  final TapActionType type;
  final String title;
  final String description;
  final int energyCost;
  final int xpReward;
  final int nutsReward;
  final double dropChance;
}
