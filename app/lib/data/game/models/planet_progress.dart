import '../game_balance.dart';

class PlanetProgress {
  const PlanetProgress({
    required this.planetId,
    required this.cleanProgress,
    required this.cleanCyclesCompletedToday,
    required this.cleanDayKey,
    required this.lastCleanCompletedAtUtc,
    required this.helpedPostIds,
    required this.totalDismantles,
    required this.totalCleanCycles,
  });

  final String planetId;
  final int cleanProgress;
  final int cleanCyclesCompletedToday;
  final String cleanDayKey;
  final DateTime? lastCleanCompletedAtUtc;
  final List<String> helpedPostIds;
  final int totalDismantles;
  final int totalCleanCycles;

  factory PlanetProgress.initial(String planetId, DateTime nowUtc) {
    return PlanetProgress(
      planetId: planetId,
      cleanProgress: 0,
      cleanCyclesCompletedToday: 0,
      cleanDayKey: dayKeyFor(nowUtc),
      lastCleanCompletedAtUtc: null,
      helpedPostIds: const <String>[],
      totalDismantles: 0,
      totalCleanCycles: 0,
    );
  }

  factory PlanetProgress.fromJson(Map<String, dynamic> json, {required DateTime nowUtc}) {
    final String planetId = (json['planetId'] as String?) ?? GameBalance.carsPlanetId;
    final DateTime now = nowUtc.toUtc();
    final String currentDayKey = dayKeyFor(now);
    final String storedDayKey = (json['cleanDayKey'] as String?) ?? currentDayKey;
    final int storedCycles = _readInt(json['cleanCyclesCompletedToday'], 0);
    final int cycles = storedDayKey == currentDayKey ? (storedCycles < 0 ? 0 : storedCycles) : 0;
    final List<String> helped = (json['helpedPostIds'] as List<dynamic>? ?? <dynamic>[])
        .whereType<String>()
        .toSet()
        .toList();
    final DateTime? lastClean = _tryParseUtc(json['lastCleanCompletedAtUtc']);
    return PlanetProgress(
      planetId: planetId,
      cleanProgress: _readInt(json['cleanProgress'], 0).clamp(0, GameBalance.cleanZoneTargetTaps),
      cleanCyclesCompletedToday: cycles,
      cleanDayKey: currentDayKey,
      lastCleanCompletedAtUtc: lastClean,
      helpedPostIds: helped,
      totalDismantles: _readInt(json['totalDismantles'], 0).clamp(0, 1 << 30),
      totalCleanCycles: _readInt(json['totalCleanCycles'], 0).clamp(0, 1 << 30),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'planetId': planetId,
      'cleanProgress': cleanProgress,
      'cleanCyclesCompletedToday': cleanCyclesCompletedToday,
      'cleanDayKey': cleanDayKey,
      'lastCleanCompletedAtUtc': lastCleanCompletedAtUtc?.toUtc().toIso8601String(),
      'helpedPostIds': helpedPostIds,
      'totalDismantles': totalDismantles,
      'totalCleanCycles': totalCleanCycles,
    };
  }

  PlanetProgress copyWith({
    String? planetId,
    int? cleanProgress,
    int? cleanCyclesCompletedToday,
    String? cleanDayKey,
    DateTime? lastCleanCompletedAtUtc,
    bool clearLastCleanCompletedAtUtc = false,
    List<String>? helpedPostIds,
    int? totalDismantles,
    int? totalCleanCycles,
  }) {
    return PlanetProgress(
      planetId: planetId ?? this.planetId,
      cleanProgress: (cleanProgress ?? this.cleanProgress).clamp(0, GameBalance.cleanZoneTargetTaps),
      cleanCyclesCompletedToday: (cleanCyclesCompletedToday ?? this.cleanCyclesCompletedToday).clamp(0, 1 << 30),
      cleanDayKey: cleanDayKey ?? this.cleanDayKey,
      lastCleanCompletedAtUtc: clearLastCleanCompletedAtUtc
          ? null
          : (lastCleanCompletedAtUtc ?? this.lastCleanCompletedAtUtc),
      helpedPostIds: List<String>.unmodifiable(helpedPostIds ?? this.helpedPostIds),
      totalDismantles: (totalDismantles ?? this.totalDismantles).clamp(0, 1 << 30),
      totalCleanCycles: (totalCleanCycles ?? this.totalCleanCycles).clamp(0, 1 << 30),
    );
  }

  PlanetProgress normalizeForNow(DateTime nowUtc) {
    final String currentDayKey = dayKeyFor(nowUtc);
    if (currentDayKey == cleanDayKey) return this;
    return copyWith(
      cleanDayKey: currentDayKey,
      cleanCyclesCompletedToday: 0,
      cleanProgress: 0,
    );
  }

  bool get isCleanCycleComplete => cleanProgress >= GameBalance.cleanZoneTargetTaps;

  bool canCleanNow(DateTime nowUtc) {
    final PlanetProgress normalized = normalizeForNow(nowUtc);
    if (normalized.cleanCyclesCompletedToday >= GameBalance.cleanZoneDailyCycleLimit) {
      return false;
    }
    final DateTime? last = normalized.lastCleanCompletedAtUtc;
    if (last == null) return true;
    final DateTime now = nowUtc.toUtc();
    if (last.isAfter(now)) return true;
    return now.difference(last) >= const Duration(minutes: GameBalance.cleanZoneCooldownMinutes);
  }

  Duration cleanCooldownRemaining(DateTime nowUtc) {
    final PlanetProgress normalized = normalizeForNow(nowUtc);
    if (normalized.cleanCyclesCompletedToday >= GameBalance.cleanZoneDailyCycleLimit) {
      return Duration.zero;
    }
    final DateTime? last = normalized.lastCleanCompletedAtUtc;
    if (last == null) return Duration.zero;
    final DateTime now = nowUtc.toUtc();
    if (last.isAfter(now)) return Duration.zero;
    final Duration elapsed = now.difference(last);
    const Duration cooldown = Duration(minutes: GameBalance.cleanZoneCooldownMinutes);
    if (elapsed >= cooldown) return Duration.zero;
    return cooldown - elapsed;
  }

  bool isHelped(String postId) => helpedPostIds.contains(postId);

  static String dayKeyFor(DateTime nowUtc) {
    final DateTime utc = nowUtc.toUtc();
    final String month = utc.month.toString().padLeft(2, '0');
    final String day = utc.day.toString().padLeft(2, '0');
    return '${utc.year}-$month-$day';
  }

  static DateTime? _tryParseUtc(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }

  static int _readInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }
}
