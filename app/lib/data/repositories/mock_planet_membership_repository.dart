import '../models/profile.dart';
import 'planet_membership_repository.dart';

class MockPlanetMembershipRepository implements PlanetMembershipRepository {
  final Map<String, Set<String>> _members = <String, Set<String>>{};

  @override
  Future<bool> isMember(String planetId, String userId) async =>
      _members[planetId]?.contains(userId) ?? false;

  @override
  Future<void> join(String planetId, String userId) async {
    _members.putIfAbsent(planetId, () => <String>{}).add(userId);
  }

  @override
  Stream<bool> watchMembership(String planetId, String userId) async* {
    yield await isMember(planetId, userId);
  }

  @override
  Stream<List<Profile>> watchMembers(String planetId) =>
      Stream<List<Profile>>.value(const <Profile>[]);

  @override
  Stream<Map<String, int>> watchCounts(List<String> planetIds) =>
      Stream<Map<String, int>>.value(<String, int>{
        for (final String id in planetIds) id: _members[id]?.length ?? 0,
      });
}
