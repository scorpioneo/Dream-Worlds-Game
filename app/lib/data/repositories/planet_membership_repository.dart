import '../models/profile.dart';

abstract interface class PlanetMembershipRepository {
  Future<bool> isMember(String planetId, String userId);

  Future<void> join(String planetId, String userId);

  Stream<bool> watchMembership(String planetId, String userId);

  Stream<List<Profile>> watchMembers(String planetId);

  Stream<Map<String, int>> watchCounts(List<String> planetIds);
}
