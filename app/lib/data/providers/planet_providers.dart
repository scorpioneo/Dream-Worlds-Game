import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/map_spot.dart';
import '../models/planet.dart';
import '../models/planet_news.dart';
import '../models/profile.dart';
import '../repositories/map_repository.dart';
import '../repositories/mock_map_repository.dart';
import '../repositories/mock_planet_membership_repository.dart';
import '../repositories/mock_news_repository.dart';
import '../repositories/mock_planet_repository.dart';
import '../repositories/news_repository.dart';
import '../repositories/planet_membership_repository.dart';
import '../repositories/planet_repository.dart';
import '../repositories/supabase_planet_membership_repository.dart';
import 'auth_providers.dart';
import 'app_providers.dart';

/// Репозиторий планет-сообществ.
final Provider<PlanetRepository> planetRepositoryProvider =
    Provider<PlanetRepository>((Ref ref) => const MockPlanetRepository());

/// Репозиторий отметок на карте планет.
final Provider<MapRepository> mapRepositoryProvider = Provider<MapRepository>(
  (Ref ref) => const MockMapRepository(),
);

final Provider<PlanetMembershipRepository> planetMembershipRepositoryProvider =
    Provider<PlanetMembershipRepository>((Ref ref) {
      ref.watch(authControllerProvider);
      try {
        final client = ref.watch(supabaseClientProvider);
        if (client.auth.currentUser != null) {
          return SupabasePlanetMembershipRepository(client);
        }
      } on AssertionError {
        return MockPlanetMembershipRepository();
      }
      return MockPlanetMembershipRepository();
    });

/// Репозиторий новостной ленты планет.
final Provider<NewsRepository> newsRepositoryProvider =
    Provider<NewsRepository>((Ref ref) => const MockNewsRepository());

/// Каталог планет.
final Provider<List<Planet>> planetsProvider = Provider<List<Planet>>(
  (Ref ref) => ref.watch(planetRepositoryProvider).getPlanets(),
);

/// Избранные планеты на главной (до 7).
///
/// Сначала планеты, подходящие по интересам профиля (если они есть), затем
/// список дополняется остальными планетами каталога — чтобы на главной
/// всегда было до 7 орбит.
final Provider<List<Planet>> featuredPlanetsProvider = Provider<List<Planet>>((
  Ref ref,
) {
  const int featuredCount = 7;
  final List<Planet> all = ref.watch(planetsProvider);
  final List<String> interests =
      ref.watch(currentProfileProvider).valueOrNull?.interestNames ??
      const <String>[];

  final List<Planet> matched = interests.isEmpty
      ? <Planet>[]
      : all
            .where((Planet planet) => planet.keywords.any(interests.contains))
            .toList(growable: false);

  final List<Planet> result = <Planet>[...matched];
  for (final Planet planet in all) {
    if (result.length >= featuredCount) break;
    if (!result.any((Planet p) => p.id == planet.id)) {
      result.add(planet);
    }
  }
  return result.take(featuredCount).toList(growable: false);
});

/// Планеты «других интересов» — всё, что не попало в избранные (до 4).
final Provider<List<Planet>> otherPlanetsProvider = Provider<List<Planet>>((
  Ref ref,
) {
  final List<Planet> all = ref.watch(planetsProvider);
  final Set<String> featured = ref
      .watch(featuredPlanetsProvider)
      .map((Planet planet) => planet.id)
      .toSet();
  return all
      .where((Planet planet) => !featured.contains(planet.id))
      .toList(growable: false);
});

/// Планета по идентификатору.
final ProviderFamily<Planet?, String> planetByIdProvider =
    Provider.family<Planet?, String>(
      (Ref ref, String id) => ref.watch(planetRepositoryProvider).byId(id),
    );

final StreamProviderFamily<List<Profile>, String> planetMembersProvider =
    StreamProvider.family<List<Profile>, String>(
      (Ref ref, String id) =>
          ref.watch(planetMembershipRepositoryProvider).watchMembers(id),
    );

final StreamProviderFamily<bool, String> planetMembershipStatusProvider =
    StreamProvider.family<bool, String>((Ref ref, String id) {
      final String userId = ref.watch(currentUserIdProvider);
      return ref
          .watch(planetMembershipRepositoryProvider)
          .watchMembership(id, userId);
    });

final StreamProvider<Map<String, int>> planetMemberCountsProvider =
    StreamProvider<Map<String, int>>((Ref ref) {
      final List<String> ids = ref
          .watch(planetsProvider)
          .map((Planet planet) => planet.id)
          .toList(growable: false);
      return ref.watch(planetMembershipRepositoryProvider).watchCounts(ids);
    });

/// Отметки на карте планеты.
final StateNotifierProviderFamily<MapSpotsNotifier, List<MapSpot>, String>
planetMapSpotsProvider =
    StateNotifierProvider.family<MapSpotsNotifier, List<MapSpot>, String>((
      Ref ref,
      String id,
    ) {
      final Planet? planet = ref.watch(planetByIdProvider(id));
      if (planet == null) return MapSpotsNotifier(const <MapSpot>[]);
      return MapSpotsNotifier(
        ref.watch(mapRepositoryProvider).spotsFor(planet),
      );
    });

class MapSpotsNotifier extends StateNotifier<List<MapSpot>> {
  MapSpotsNotifier(super.initialSpots);

  void add(MapSpot spot) => state = <MapSpot>[spot, ...state];

  void addComment(String spotId, MapComment comment) {
    state = state
        .map((MapSpot spot) {
          if (spot.id != spotId) return spot;
          return MapSpot(
            id: spot.id,
            title: spot.title,
            description: spot.description,
            authorName: spot.authorName,
            emoji: spot.emoji,
            tags: spot.tags,
            likes: spot.likes,
            x: spot.x,
            y: spot.y,
            latitude: spot.latitude,
            longitude: spot.longitude,
            color: spot.color,
            comments: <MapComment>[...spot.comments, comment],
          );
        })
        .toList(growable: false);
  }
}

/// Лента новостей планеты с обновлением раз в час.
///
/// Первый выпуск отдаётся сразу, затем лента пересобирается каждый час.
final StreamProviderFamily<List<PlanetNewsItem>, String> planetNewsProvider =
    StreamProvider.family<List<PlanetNewsItem>, String>((Ref ref, String id) {
      final Planet? planet = ref.watch(planetByIdProvider(id));
      if (planet == null) {
        return Stream<List<PlanetNewsItem>>.value(const <PlanetNewsItem>[]);
      }

      final NewsRepository repository = ref.watch(newsRepositoryProvider);
      return _hourlyNews(repository, planet);
    });

/// Бесконечный поток новостей: сразу первая порция, далее раз в час.
///
/// Поток отменяет таймер при закрытии подписки (например, при уходе с
/// экрана), поэтому не оставляет «висящих» таймеров.
Stream<List<PlanetNewsItem>> _hourlyNews(
  NewsRepository repository,
  Planet planet,
) {
  StreamController<List<PlanetNewsItem>>? controller;
  Timer? timer;

  void emit() =>
      controller?.add(repository.newsFor(planet, now: DateTime.now()));

  controller = StreamController<List<PlanetNewsItem>>(
    onListen: () {
      emit();
      timer = Timer.periodic(const Duration(hours: 1), (_) => emit());
    },
    onCancel: () {
      timer?.cancel();
      timer = null;
    },
  );

  return controller.stream;
}
