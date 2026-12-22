import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_storage.dart';
import 'models/planet_progress.dart';
import 'models/player_progress.dart';

class LocalGameStorage implements GameStorage {
  LocalGameStorage({Future<SharedPreferences>? preferences})
      : _preferences = preferences ?? SharedPreferences.getInstance();

  final Future<SharedPreferences> _preferences;

  static const String _playerKey = 'game_player_progress_v1';
  static const String _planetPrefix = 'game_planet_progress_v1_';

  @override
  Future<PlayerProgress> loadPlayerProgress({DateTime? nowUtc}) async {
    final SharedPreferences prefs = await _preferences;
    final DateTime now = (nowUtc ?? DateTime.now()).toUtc();
    final String? raw = prefs.getString(_playerKey);
    if (raw == null || raw.isEmpty) {
      final PlayerProgress initial = PlayerProgress.initial(now);
      await savePlayerProgress(initial);
      return initial;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        final PlayerProgress initial = PlayerProgress.initial(now);
        await savePlayerProgress(initial);
        return initial;
      }
      final PlayerProgress progress = PlayerProgress.fromJson(decoded, nowUtc: now);
      await savePlayerProgress(progress);
      return progress;
    } catch (_) {
      final PlayerProgress initial = PlayerProgress.initial(now);
      await savePlayerProgress(initial);
      return initial;
    }
  }

  @override
  Future<void> savePlayerProgress(PlayerProgress progress) async {
    final SharedPreferences prefs = await _preferences;
    await prefs.setString(_playerKey, jsonEncode(progress.toJson()));
  }

  @override
  Future<PlanetProgress> loadPlanetProgress(String planetId, {DateTime? nowUtc}) async {
    final SharedPreferences prefs = await _preferences;
    final DateTime now = (nowUtc ?? DateTime.now()).toUtc();
    final String key = '$_planetPrefix$planetId';
    final String? raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      final PlanetProgress initial = PlanetProgress.initial(planetId, now);
      await savePlanetProgress(initial);
      return initial;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        final PlanetProgress initial = PlanetProgress.initial(planetId, now);
        await savePlanetProgress(initial);
        return initial;
      }
      final PlanetProgress progress = PlanetProgress.fromJson(decoded, nowUtc: now).normalizeForNow(now);
      await savePlanetProgress(progress);
      return progress;
    } catch (_) {
      final PlanetProgress initial = PlanetProgress.initial(planetId, now);
      await savePlanetProgress(initial);
      return initial;
    }
  }

  @override
  Future<void> savePlanetProgress(PlanetProgress progress) async {
    final SharedPreferences prefs = await _preferences;
    await prefs.setString('$_planetPrefix${progress.planetId}', jsonEncode(progress.toJson()));
  }
}
