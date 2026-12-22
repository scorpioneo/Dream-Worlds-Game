import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dreem_world/data/game/game_balance.dart';
import 'package:dreem_world/data/game/local_game_storage.dart';
import 'package:dreem_world/data/game/models/planet_progress.dart';
import 'package:dreem_world/data/game/models/player_progress.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalGameStorage', () {
    test('сохраняет и загружает прогресс игрока в новом экземпляре', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalGameStorage storage = LocalGameStorage();

      final DateTime now = DateTime.utc(2026, 12, 22, 12, 0);
      final PlayerProgress progress = PlayerProgress.initial(now).copyWith(
        xp: 45,
        level: 1,
        nuts: 120,
        parts: 3,
        energy: 10,
        collectionItemIds: const <String>['bolt', 'wrench'],
        lastEnergyUpdateAtUtc: now,
      );

      await storage.savePlayerProgress(progress);

      final LocalGameStorage anotherStorage = LocalGameStorage();
      final PlayerProgress loaded = await anotherStorage.loadPlayerProgress(nowUtc: now);

      expect(loaded.xp, 45);
      expect(loaded.nuts, 120);
      expect(loaded.parts, 3);
      expect(loaded.energy, 10);
      expect(loaded.collectionItemIds, <String>['bolt', 'wrench']);
      expect(loaded.level, 1);
    });

    test('восстанавливает энергию по elapsed time с фиксированным временем', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalGameStorage storage = LocalGameStorage();

      final DateTime last = DateTime.utc(2026, 12, 22, 12, 0);
      final PlayerProgress progress = PlayerProgress.initial(last).copyWith(
        energy: 5,
        lastEnergyUpdateAtUtc: last,
      );
      await storage.savePlayerProgress(progress);

      final DateTime now = last.add(const Duration(minutes: 21));
      final PlayerProgress loaded = await storage.loadPlayerProgress(nowUtc: now);

      expect(loaded.energy, 9);
      expect(loaded.lastEnergyUpdateAtUtc, DateTime.utc(2026, 12, 22, 12, 20));
    });

    test('ограничивает восстановление энергии максимумом', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalGameStorage storage = LocalGameStorage();

      final DateTime last = DateTime.utc(2026, 12, 22, 12, 0);
      final PlayerProgress progress = PlayerProgress.initial(last).copyWith(
        energy: 24,
        lastEnergyUpdateAtUtc: last,
      );
      await storage.savePlayerProgress(progress);

      final DateTime now = last.add(const Duration(hours: 5));
      final PlayerProgress loaded = await storage.loadPlayerProgress(nowUtc: now);

      expect(loaded.energy, GameBalance.maxEnergy);
      expect(loaded.lastEnergyUpdateAtUtc, now);
    });

    test('сохраняет прогресс планеты и отметку помощи в новом экземпляре', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final LocalGameStorage storage = LocalGameStorage();
      final DateTime now = DateTime.utc(2026, 12, 22, 12, 0);

      final PlanetProgress progress = PlanetProgress.initial(GameBalance.carsPlanetId, now).copyWith(
        cleanProgress: 4,
        cleanCyclesCompletedToday: 1,
        totalDismantles: 2,
        helpedPostIds: const <String>['garage_post_1'],
      );
      await storage.savePlanetProgress(progress);

      final LocalGameStorage anotherStorage = LocalGameStorage();
      final PlanetProgress loaded = await anotherStorage.loadPlanetProgress(
        GameBalance.carsPlanetId,
        nowUtc: now,
      );

      expect(loaded.cleanProgress, 4);
      expect(loaded.cleanCyclesCompletedToday, 1);
      expect(loaded.totalDismantles, 2);
      expect(loaded.helpedPostIds, <String>['garage_post_1']);
      expect(loaded.isHelped('garage_post_1'), isTrue);
    });
  });
}
