import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client, {required this.userId});

  final SupabaseClient _client;
  final String userId;

  static const Duration _refreshInterval = Duration(seconds: 5);

  Profile _fromRow(Map<String, dynamic> row) => Profile(
    id: row['id'] as String,
    name: (row['display_name'] as String? ?? '').trim().isEmpty
        ? 'Пользователь'
        : (row['display_name'] as String).trim(),
    age: row['age'] as int?,
    bio: row['bio'] as String?,
    isOnline: false,
    createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
  );

  @override
  Future<Profile?> getCurrentProfile() => getProfileById(userId);

  @override
  Stream<Profile?> watchCurrentProfile() async* {
    while (true) {
      yield await getCurrentProfile();
      await Future<void>.delayed(_refreshInterval);
    }
  }

  @override
  Future<Profile?> getProfileById(String id) async {
    final Map<String, dynamic>? row = await _client
        .from('profiles')
        .select('id, display_name, age, bio, created_at')
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<Profile>> getDiscoveryProfiles({
    int limit = 20,
    String? excludeUserId,
  }) async {
    final String excludedId = excludeUserId ?? userId;
    final List<dynamic> rows = await _client
        .from('profiles')
        .select('id, display_name, age, bio, created_at')
        .neq('id', excludedId)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows
        .whereType<Map<String, dynamic>>()
        .map(_fromRow)
        .toList(growable: false);
  }

  @override
  Stream<List<Profile>> watchDiscoveryProfiles({int limit = 20}) async* {
    while (true) {
      yield await getDiscoveryProfiles(limit: limit);
      await Future<void>.delayed(_refreshInterval);
    }
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    await _client.from('profiles').upsert(<String, dynamic>{
      'id': profile.id,
      'display_name': profile.name.trim(),
      'age': profile.age,
      'bio': profile.bio,
    });
  }

  @override
  void dispose() {}
}
