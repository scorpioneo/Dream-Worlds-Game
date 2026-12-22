import '../game_balance.dart';

class PlayerProgress {
  const PlayerProgress({
    required this.energy,
    required this.xp,
    required this.level,
    required this.nuts,
    required this.parts,
    required this.lastEnergyUpdateAtUtc,
    required this.collectionItemIds,
  });

  final int energy;
  final int xp;
  final int level;
  final int nuts;
  final int parts;
  final DateTime lastEnergyUpdateAtUtc;
  final List<String> collectionItemIds;

  factory PlayerProgress.initial(DateTime nowUtc) {
    final DateTime normalized = _normalizeUtc(nowUtc);
    return PlayerProgress(
      energy: GameBalance.maxEnergy,
      xp: 0,
      level: 1,
      nuts: 0,
      parts: 0,
      lastEnergyUpdateAtUtc: normalized,
      collectionItemIds: const <String>[],
    );
  }

  factory PlayerProgress.fromJson(Map<String, dynamic> json, {DateTime? nowUtc}) {
    final DateTime now = (nowUtc ?? DateTime.now()).toUtc();
    final DateTime parsedLastUpdate =
        _tryParseUtc(json['lastEnergyUpdateAtUtc']) ?? now;
    final int rawEnergy = _readInt(json['energy'], GameBalance.maxEnergy);
    final int rawXp = _readInt(json['xp'], 0);
    final int rawNuts = _readInt(json['nuts'], 0);
    final int rawParts = _readInt(json['parts'], 0);
    final List<String> ids = (json['collectionItemIds'] as List<dynamic>? ?? <dynamic>[])
        .whereType<String>()
        .toSet()
        .toList();
    final PlayerProgress base = PlayerProgress(
      energy: rawEnergy.clamp(0, GameBalance.maxEnergy),
      xp: rawXp < 0 ? 0 : rawXp,
      level: _levelForXp(rawXp < 0 ? 0 : rawXp),
      nuts: rawNuts < 0 ? 0 : rawNuts,
      parts: rawParts < 0 ? 0 : rawParts,
      lastEnergyUpdateAtUtc: _normalizeUtc(parsedLastUpdate),
      collectionItemIds: ids,
    );
    return base.normalizeForNow(now);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'energy': energy,
      'xp': xp,
      'level': level,
      'nuts': nuts,
      'parts': parts,
      'lastEnergyUpdateAtUtc': lastEnergyUpdateAtUtc.toIso8601String(),
      'collectionItemIds': collectionItemIds,
    };
  }

  PlayerProgress copyWith({
    int? energy,
    int? xp,
    int? level,
    int? nuts,
    int? parts,
    DateTime? lastEnergyUpdateAtUtc,
    List<String>? collectionItemIds,
  }) {
    return PlayerProgress(
      energy: (energy ?? this.energy).clamp(0, GameBalance.maxEnergy),
      xp: (xp ?? this.xp) < 0 ? 0 : (xp ?? this.xp),
      level: level ?? this.level,
      nuts: (nuts ?? this.nuts) < 0 ? 0 : (nuts ?? this.nuts),
      parts: (parts ?? this.parts) < 0 ? 0 : (parts ?? this.parts),
      lastEnergyUpdateAtUtc: _normalizeUtc(lastEnergyUpdateAtUtc ?? this.lastEnergyUpdateAtUtc),
      collectionItemIds: List<String>.unmodifiable(collectionItemIds ?? this.collectionItemIds),
    );
  }

  PlayerProgress normalizeForNow(DateTime nowUtc) {
    final DateTime now = _normalizeUtc(nowUtc);
    DateTime last = _normalizeUtc(lastEnergyUpdateAtUtc);
    if (last.isAfter(now)) {
      last = now;
    }
    if (energy >= GameBalance.maxEnergy) {
      return copyWith(energy: GameBalance.maxEnergy, lastEnergyUpdateAtUtc: now);
    }
    final Duration delta = now.difference(last);
    if (delta.isNegative) {
      return copyWith(lastEnergyUpdateAtUtc: now);
    }
    final int minutes = delta.inMinutes;
    final int ticks = minutes ~/ GameBalance.energyRegenIntervalMinutes;
    if (ticks <= 0) {
      return copyWith(lastEnergyUpdateAtUtc: last);
    }
    final int gained = ticks * GameBalance.energyRegenAmount;
    final int newEnergy = (energy + gained).clamp(0, GameBalance.maxEnergy);
    final DateTime newLast = newEnergy >= GameBalance.maxEnergy
        ? now
        : last.add(Duration(minutes: ticks * GameBalance.energyRegenIntervalMinutes));
    return copyWith(energy: newEnergy, lastEnergyUpdateAtUtc: newLast);
  }

  PlayerProgress spendEnergy(int amount, DateTime nowUtc) {
    final PlayerProgress normalized = normalizeForNow(nowUtc);
    final int next = (normalized.energy - amount).clamp(0, GameBalance.maxEnergy);
    return normalized.copyWith(energy: next);
  }

  PlayerProgress addRewards({
    required int xp,
    required int nuts,
    int parts = 0,
    String? collectionItemId,
    required DateTime nowUtc,
  }) {
    final PlayerProgress normalized = normalizeForNow(nowUtc);
    final int nextXp = (normalized.xp + xp).clamp(0, 1 << 30);
    final List<String> ids = List<String>.from(normalized.collectionItemIds);
    if (collectionItemId != null && collectionItemId.isNotEmpty && !ids.contains(collectionItemId)) {
      ids.add(collectionItemId);
    }
    return normalized.copyWith(
      xp: nextXp,
      level: _levelForXp(nextXp),
      nuts: normalized.nuts + nuts,
      parts: normalized.parts + parts,
      collectionItemIds: ids,
    );
  }

  int get xpInCurrentLevel => xp - ((_levelForXp(xp) - 1) * GameBalance.xpPerLevel);
  int get xpToNextLevel => GameBalance.xpPerLevel;

  static int _levelForXp(int xp) {
    final int level = (xp ~/ GameBalance.xpPerLevel) + 1;
    return level.clamp(1, GameBalance.maxLevel);
  }

  static DateTime _normalizeUtc(DateTime value) {
    return value.toUtc();
  }

  static DateTime? _tryParseUtc(Object? value) {
    if (value is! String || value.isEmpty) return null;
    final DateTime? parsed = DateTime.tryParse(value);
    return parsed?.toUtc();
  }

  static int _readInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }
}
