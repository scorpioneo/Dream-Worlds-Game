import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'planet_membership_repository.dart';

class SupabasePlanetMembershipRepository implements PlanetMembershipRepository {
  SupabasePlanetMembershipRepository(this._client);

  final SupabaseClient _client;
  static const Duration _refreshInterval = Duration(seconds: 5);

  @override
  Future<bool> isMember(String planetId, String userId) async {
    final Map<String, dynamic>? row = await _client
        .from('planet_memberships')
        .select('user_id')
        .eq('planet_id', planetId)
        .eq('user_id', userId)
        .maybeSingle();
    return row != null;
  }

  @override
  Future<void> join(String planetId, String userId) async {
    await _client
        .from('planet_memberships')
        .upsert(
          <String, dynamic>{'planet_id': planetId, 'user_id': userId},
          onConflict: 'planet_id,user_id',
          ignoreDuplicates: true,
        );
  }

  @override
  Stream<bool> watchMembership(String planetId, String userId) async* {
    while (true) {
      yield await isMember(planetId, userId);
      await Future<void>.delayed(_refreshInterval);
    }
  }

  Future<List<Profile>> _fetchMembers(String planetId) async {
    final List<dynamic> memberships = await _client
        .from('planet_memberships')
        .select('user_id')
        .eq('planet_id', planetId);
    final List<String> ids = memberships
        .whereType<Map<String, dynamic>>()
        .map((Map<String, dynamic> row) => row['user_id'] as String)
        .toList(growable: false);
    if (ids.isEmpty) return const <Profile>[];

    final List<dynamic> rows = await _client
        .from('profiles')
        .select('id, display_name, age, bio, created_at')
        .inFilter('id', ids);
    return rows
        .whereType<Map<String, dynamic>>()
        .map((row) {
          final String name = (row['display_name'] as String? ?? '').trim();
          return Profile(
            id: row['id'] as String,
            name: name.isEmpty ? 'Пользователь' : name,
            age: row['age'] as int?,
            bio: row['bio'] as String?,
            isOnline: false,
            createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
          );
        })
        .toList(growable: false);
  }

  @override
  Stream<List<Profile>> watchMembers(String planetId) async* {
    while (true) {
      yield await _fetchMembers(planetId);
      await Future<void>.delayed(_refreshInterval);
    }
  }

  Future<Map<String, int>> _fetchCounts(List<String> planetIds) async {
    final Map<String, int> counts = <String, int>{
      for (final String id in planetIds) id: 0,
    };
    final List<dynamic> rows = await _client.rpc('get_planet_member_counts');
    for (final dynamic value in rows) {
      if (value is Map<String, dynamic>) {
        final String? planetId = value['planet_id'] as String?;
        final int? count = (value['member_count'] as num?)?.toInt();
        if (planetId != null && counts.containsKey(planetId)) {
          counts[planetId] = count ?? 0;
        }
      }
    }
    return counts;
  }

  @override
  Stream<Map<String, int>> watchCounts(List<String> planetIds) async* {
    while (true) {
      yield await _fetchCounts(planetIds);
      await Future<void>.delayed(_refreshInterval);
    }
  }
}
