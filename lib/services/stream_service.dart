import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class StreamService {
  static final StreamService _instance = StreamService._internal();
  factory StreamService() => _instance;
  StreamService._internal();

  StreamChatClient? _client;

  StreamChatClient get client {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }
    return _client!;
  }

  bool get isInitialized => _client != null;

  /// Initialize Stream client (call once at app startup)
  void initialize(String apiKey) {
    if (_client != null) return;

    _client = StreamChatClient(
      apiKey,
      logLevel: Level.INFO,
    );
  }

  /// Fetch Stream token from Supabase Edge Function
  Future<String> fetchStreamToken() async {
    final supabase = Supabase.instance.client;
    final session = supabase.auth.currentSession;

    if (session == null) {
      throw Exception('No active Supabase session');
    }

    final response = await supabase.functions.invoke(
      'generate-stream-token',
      method: HttpMethod.post,
    );

    if (response.status != 200 || response.data == null) {
      throw Exception('Failed to fetch Stream token');
    }

    return (response.data as Map<String, dynamic>)['token'] as String;
  }

  /// Connect authenticated user to Stream
  Future<void> connectUser({
    required String userId,
    required String token,
    String? name,
    String? imageUrl,
    Map<String, Object?>? extraData,
  }) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    if (_client!.state.currentUser != null) {
      await _client!.disconnectUser();
    }

    await _client!.connectUser(
      User(
        id: userId,
        name: name,
        image: imageUrl,
        extraData: extraData ?? {},
      ),
      token,
    );
  }

  // ---------------------------------------------------------------------------
  // ✅ FIXED: TRUE 1-TO-1 CHANNEL (NO GROUP COLLISION)
  // ---------------------------------------------------------------------------
  Future<Channel> createOrGetOneToOneChannel({
    required String currentUserId,
    required String otherUserId,
  }) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    final channelId = _oneToOneChannelId(currentUserId, otherUserId);

    final channel = _client!.channel(
      'messaging',
      id: channelId,
      extraData: {
        'members': [currentUserId, otherUserId],
        'distinct': true,
      },
    );

    await channel.watch();
    return channel;
  }

  // ---------------------------------------------------------------------------
  // GROUP CHAT (UNCHANGED – ALREADY CORRECT)
  // ---------------------------------------------------------------------------
  Future<Channel> createGroupChannel({
    required String groupName,
    required List<String> memberIds,
  }) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    final channel = _client!.channel(
      'messaging',
      extraData: {
        'name': groupName,
        'members': memberIds,
      },
    );

    await channel.watch();
    return channel;
  }

  /// Fetch all users except current
  Future<List<User>> fetchUsers(String currentUserId) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    final response = await _client!.queryUsers(
      filter: Filter.notEqual('id', currentUserId),
      sort: [const SortOption('name')],
    );

    return response.users;
  }

  /// Disconnect user
  Future<void> disconnect() async {
    if (_client != null && _client!.state.currentUser != null) {
      await _client!.disconnectUser();
    }
  }

  /// Dispose client
  void dispose() {
    _client?.dispose();
    _client = null;
  }

  String _oneToOneChannelId(String userA, String userB) {
    final sorted = [userA, userB]..sort();
    final raw = '${sorted[0]}_${sorted[1]}';

    // SHA-1 → 40 chars (well under 64)
    return sha1.convert(utf8.encode(raw)).toString();
  }

}
