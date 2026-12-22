import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import 'chat_repository.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client, {required this.userId});

  final SupabaseClient _client;
  final String userId;
  static const Duration _refreshInterval = Duration(seconds: 3);

  Message _messageFromRow(Map<String, dynamic> row) => Message(
    id: row['id'] as String,
    conversationId: row['conversation_id'] as String,
    senderId: row['sender_id'] as String,
    text: row['text'] as String,
    createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
  );

  Conversation _conversationFromRow(Map<String, dynamic> row) => Conversation(
    id: row['id'] as String,
    participantIds: <String>[
      row['user_one'] as String,
      row['user_two'] as String,
    ],
    updatedAt: DateTime.tryParse(
      row['updated_at'] as String? ?? row['created_at'] as String? ?? '',
    ),
  );

  Future<List<dynamic>> _conversationRows() => _client
      .from('conversations')
      .select('id, user_one, user_two, created_at, updated_at')
      .or('user_one.eq.$userId,user_two.eq.$userId')
      .order('updated_at', ascending: false);

  @override
  Future<List<Conversation>> getConversations() async {
    final List<dynamic> rows = await _conversationRows();
    final List<Conversation> conversations = <Conversation>[];
    for (final dynamic value in rows) {
      if (value is! Map<String, dynamic>) continue;
      final Conversation conversation = _conversationFromRow(value);
      final List<Message> messages = await getMessages(
        conversation.id,
        limit: 1,
      );
      conversations.add(
        messages.isEmpty
            ? conversation
            : conversation.copyWith(lastMessage: messages.last),
      );
    }
    return conversations;
  }

  @override
  Stream<List<Conversation>> watchConversations() async* {
    while (true) {
      yield await getConversations();
      await Future<void>.delayed(_refreshInterval);
    }
  }

  @override
  Future<Conversation?> getConversationById(String id) async {
    final Map<String, dynamic>? row = await _client
        .from('conversations')
        .select('id, user_one, user_two, created_at, updated_at')
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _conversationFromRow(row);
  }

  @override
  Future<Conversation> getOrCreateConversation(String otherUserId) async {
    if (otherUserId == userId) {
      throw const FormatException('Нельзя начать чат с самим собой.');
    }
    final bool currentFirst = userId.compareTo(otherUserId) < 0;
    final String first = currentFirst ? userId : otherUserId;
    final String second = currentFirst ? otherUserId : userId;
    await _client
        .from('conversations')
        .upsert(
          <String, dynamic>{'user_one': first, 'user_two': second},
          onConflict: 'user_one,user_two',
          ignoreDuplicates: true,
        );
    final Map<String, dynamic>? row = await _client
        .from('conversations')
        .select('id, user_one, user_two, created_at, updated_at')
        .eq('user_one', first)
        .eq('user_two', second)
        .maybeSingle();
    if (row == null) throw StateError('Не удалось открыть диалог.');
    return _conversationFromRow(row);
  }

  @override
  Future<List<Message>> getMessages(
    String conversationId, {
    int limit = 50,
  }) async {
    final List<dynamic> rows = await _client
        .from('messages')
        .select('id, conversation_id, sender_id, text, created_at')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows
        .whereType<Map<String, dynamic>>()
        .map(_messageFromRow)
        .toList(growable: false)
        .reversed
        .toList(growable: false);
  }

  @override
  Stream<List<Message>> watchMessages(String conversationId) async* {
    while (true) {
      yield await getMessages(conversationId);
      await Future<void>.delayed(_refreshInterval);
    }
  }

  @override
  Future<Message> sendMessage(String conversationId, String text) async {
    final Map<String, dynamic> row = await _client
        .from('messages')
        .insert(<String, dynamic>{
          'conversation_id': conversationId,
          'sender_id': userId,
          'text': text.trim(),
        })
        .select('id, conversation_id, sender_id, text, created_at')
        .single();
    return _messageFromRow(row);
  }

  @override
  Future<void> markAsRead(String conversationId) async {}

  @override
  void dispose() {}
}
