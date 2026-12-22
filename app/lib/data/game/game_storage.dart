import 'models/planet_progress.dart';
import 'models/player_progress.dart';

abstract class GameStorage {
  Future<PlayerProgress> loadPlayerProgress({DateTime? nowUtc});
  Future<void> savePlayerProgress(PlayerProgress progress);

  Future<PlanetProgress> loadPlanetProgress(String planetId, {DateTime? nowUtc});
  Future<void> savePlanetProgress(PlanetProgress progress);
}
