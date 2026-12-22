class GameBalance {
  const GameBalance._();

  static const int maxEnergy = 25;
  static const int energyRegenIntervalMinutes = 5;
  static const int energyRegenAmount = 1;

  static const int dismantleEnergyCost = 1;
  static const int dismantleXp = 8;
  static const int dismantleNutsReward = 3;
  static const double dismantleDropChance = 0.35;

  static const int cleanTapXp = 2;
  static const int cleanTapNutsReward = 1;
  static const int cleanZoneTargetTaps = 12;
  static const int cleanZoneCompletionXp = 20;
  static const int cleanZoneCompletionNutsReward = 15;
  static const int cleanZoneDailyCycleLimit = 3;
  static const int cleanZoneCooldownMinutes = 20;

  static const int helpXpReward = 6;
  static const int helpNutsReward = 2;

  static const int xpPerLevel = 120;
  static const int maxLevel = 99;

  static const int maxTimeJumpToleranceMinutes = 10;

  static const String carsPlanetId = 'p_cars';
}
