import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game_balance.dart';
import 'game_storage.dart';
import 'local_game_storage.dart';
import 'models/achievement.dart';
import 'models/collection_item.dart';
import 'models/planet_progress.dart';
import 'models/player_progress.dart';

final Provider<DateTime Function()> gameClockProvider = Provider<DateTime Function()>((Ref ref) {
  return () => DateTime.now().toUtc();
});

final Provider<GameStorage> gameStorageProvider = Provider<GameStorage>((Ref ref) {
  return LocalGameStorage();
});

class GameState {
  const GameState({
    required this.player,
    required this.planet,
  });

  final PlayerProgress player;
  final PlanetProgress planet;

  GameState copyWith({PlayerProgress? player, PlanetProgress? planet}) {
    return GameState(
      player: player ?? this.player,
      planet: planet ?? this.planet,
    );
  }
}

class GameController extends StateNotifier<AsyncValue<GameState>> {
  GameController({
    required this.storage,
    required this.clock,
    required this.planetId,
  }) : super(const AsyncValue<GameState>.loading()) {
    _load();
  }

  final GameStorage storage;
  final DateTime Function() clock;
  final String planetId;
  final math.Random _random = math.Random();

  Future<void> _load() async {
    state = const AsyncValue<GameState>.loading();
    state = await AsyncValue.guard(() async {
      final DateTime now = clock();
      final PlayerProgress player = await storage.loadPlayerProgress(nowUtc: now);
      final PlanetProgress planet = await storage.loadPlanetProgress(planetId, nowUtc: now);
      return GameState(player: player.normalizeForNow(now), planet: planet.normalizeForNow(now));
    });
  }

  Future<void> refresh() async {
    final GameState? current = state.valueOrNull;
    if (current == null) {
      await _load();
      return;
    }
    final DateTime now = clock();
    final GameState next = GameState(
      player: current.player.normalizeForNow(now),
      planet: current.planet.normalizeForNow(now),
    );
    state = AsyncValue<GameState>.data(next);
    await _save(next);
  }

  Future<String?> dismantlePart() async {
    final GameState? current = state.valueOrNull;
    if (current == null) return null;
    final DateTime now = clock();
    final PlayerProgress normalizedPlayer = current.player.normalizeForNow(now);
    final PlanetProgress normalizedPlanet = current.planet.normalizeForNow(now);
    if (normalizedPlayer.energy < GameBalance.dismantleEnergyCost) {
      state = AsyncValue<GameState>.data(GameState(player: normalizedPlayer, planet: normalizedPlanet));
      await _save(state.requireValue);
      return 'Недостаточно энергии. Она восстановится через пару минут.';
    }

    String? droppedId;
    int partsGain = 0;
    if (_random.nextDouble() <= GameBalance.dismantleDropChance) {
      final List<CollectionItem> pool = GarageCollectionCatalog.items
          .where((CollectionItem item) => item.source == 'Разбор детали')
          .toList();
      final CollectionItem drop = pool[_random.nextInt(pool.length)];
      droppedId = drop.id;
      partsGain = 1;
    }

    final PlayerProgress updatedPlayer = normalizedPlayer
        .spendEnergy(GameBalance.dismantleEnergyCost, now)
        .addRewards(
          xp: GameBalance.dismantleXp,
          nuts: GameBalance.dismantleNutsReward,
          parts: partsGain,
          collectionItemId: droppedId,
          nowUtc: now,
        );
    final PlanetProgress updatedPlanet = normalizedPlanet.copyWith(
      totalDismantles: normalizedPlanet.totalDismantles + 1,
    );

    final GameState next = GameState(player: updatedPlayer, planet: updatedPlanet);
    state = AsyncValue<GameState>.data(next);
    await _save(next);

    if (droppedId != null) {
      final CollectionItem? item = GarageCollectionCatalog.byId(droppedId);
      return 'Деталь разобрана: +${GameBalance.dismantleXp} XP, +${GameBalance.dismantleNutsReward} гаек, найдено: ${item?.name ?? 'деталь'}.';
    }
    return 'Деталь разобрана: +${GameBalance.dismantleXp} XP, +${GameBalance.dismantleNutsReward} гаек.';
  }

  Future<String?> cleanTap() async {
    final GameState? current = state.valueOrNull;
    if (current == null) return null;
    final DateTime now = clock();
    final PlayerProgress normalizedPlayer = current.player.normalizeForNow(now);
    final PlanetProgress normalizedPlanet = current.planet.normalizeForNow(now);

    if (!normalizedPlanet.canCleanNow(now)) {
      state = AsyncValue<GameState>.data(GameState(player: normalizedPlayer, planet: normalizedPlanet));
      await _save(state.requireValue);
      if (normalizedPlanet.cleanCyclesCompletedToday >= GameBalance.cleanZoneDailyCycleLimit) {
        return 'Лимит уборки на сегодня достигнут. Возвращайтесь завтра.';
      }
      final Duration remaining = normalizedPlanet.cleanCooldownRemaining(now);
      final int minutes = remaining.inMinutes;
      final int seconds = remaining.inSeconds % 60;
      return 'Зона отдыхает. Следующая уборка через $minutesм ${seconds.toString().padLeft(2, '0')}с.';
    }

    final int nextProgress = (normalizedPlanet.cleanProgress + 1).clamp(0, GameBalance.cleanZoneTargetTaps);
    final bool completed = nextProgress >= GameBalance.cleanZoneTargetTaps;

    if (!completed) {
      final PlanetProgress updatedPlanet = normalizedPlanet.copyWith(cleanProgress: nextProgress);
      final PlayerProgress updatedPlayer = normalizedPlayer.addRewards(
        xp: GameBalance.cleanTapXp,
        nuts: GameBalance.cleanTapNutsReward,
        nowUtc: now,
      );
      final GameState next = GameState(player: updatedPlayer, planet: updatedPlanet);
      state = AsyncValue<GameState>.data(next);
      await _save(next);
      return null;
    }

    final bool drop = _random.nextDouble() < 0.25;
    final String? dropId = drop ? 'headlight' : null;
    final PlayerProgress updatedPlayer = normalizedPlayer.addRewards(
      xp: GameBalance.cleanTapXp + GameBalance.cleanZoneCompletionXp,
      nuts: GameBalance.cleanTapNutsReward + GameBalance.cleanZoneCompletionNutsReward,
      parts: drop ? 1 : 0,
      collectionItemId: dropId,
      nowUtc: now,
    );
    final PlanetProgress updatedPlanet = normalizedPlanet.copyWith(
      cleanProgress: 0,
      cleanCyclesCompletedToday: normalizedPlanet.cleanCyclesCompletedToday + 1,
      cleanDayKey: PlanetProgress.dayKeyFor(now),
      lastCleanCompletedAtUtc: now,
      totalCleanCycles: normalizedPlanet.totalCleanCycles + 1,
    );
    final GameState next = GameState(player: updatedPlayer, planet: updatedPlanet);
    state = AsyncValue<GameState>.data(next);
    await _save(next);
    final String suffix = drop ? ' Найдена деталь: Фара.' : '';
    return 'Зона убрана! +${GameBalance.cleanTapXp + GameBalance.cleanZoneCompletionXp} XP, +${GameBalance.cleanTapNutsReward + GameBalance.cleanZoneCompletionNutsReward} гаек.$suffix';
  }

  Future<String?> helpMember(String postId) async {
    final GameState? current = state.valueOrNull;
    if (current == null) return null;
    final DateTime now = clock();
    final PlayerProgress normalizedPlayer = current.player.normalizeForNow(now);
    final PlanetProgress normalizedPlanet = current.planet.normalizeForNow(now);
    if (normalizedPlanet.isHelped(postId)) {
      state = AsyncValue<GameState>.data(GameState(player: normalizedPlayer, planet: normalizedPlanet));
      return 'Вы уже помогли по этой записи.';
    }
    final List<String> helped = List<String>.from(normalizedPlanet.helpedPostIds)..add(postId);
    final PlayerProgress updatedPlayer = normalizedPlayer.addRewards(
      xp: GameBalance.helpXpReward,
      nuts: GameBalance.helpNutsReward,
      nowUtc: now,
    );
    final PlanetProgress updatedPlanet = normalizedPlanet.copyWith(helpedPostIds: helped);
    final GameState next = GameState(player: updatedPlayer, planet: updatedPlanet);
    state = AsyncValue<GameState>.data(next);
    await _save(next);
    return 'Спасибо за помощь! +${GameBalance.helpXpReward} XP, +${GameBalance.helpNutsReward} гаек.';
  }

  Future<void> _save(GameState state) async {
    await storage.savePlayerProgress(state.player);
    await storage.savePlanetProgress(state.planet);
  }
}

final StateNotifierProviderFamily<GameController, AsyncValue<GameState>, String> gameControllerProvider =
    StateNotifierProviderFamily<GameController, AsyncValue<GameState>, String>((Ref ref, String planetId) {
  return GameController(
    storage: ref.watch(gameStorageProvider),
    clock: ref.watch(gameClockProvider),
    planetId: planetId,
  );
});

final Provider<AsyncValue<PlayerProgress>> playerProgressProvider = Provider<AsyncValue<PlayerProgress>>((Ref ref) {
  return ref.watch(gameControllerProvider(GameBalance.carsPlanetId)).whenData((GameState state) => state.player);
});

final Provider<List<GameAchievement>> garageAchievementsProvider = Provider<List<GameAchievement>>((Ref ref) {
  final GameState? state = ref.watch(gameControllerProvider(GameBalance.carsPlanetId)).valueOrNull;
  if (state == null) {
    return GameAchievementEvaluator.evaluate(
      totalDismantles: 0,
      totalCleanCycles: 0,
      helpedCount: 0,
      collectionCount: 0,
    );
  }
  return GameAchievementEvaluator.evaluate(
    totalDismantles: state.planet.totalDismantles,
    totalCleanCycles: state.planet.totalCleanCycles,
    helpedCount: state.planet.helpedPostIds.length,
    collectionCount: state.player.collectionItemIds.length,
  );
});
