import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class StreamService {
  static final StreamService _instance = StreamService._internal();
  factory StreamService() => _instance;
  StreamService._internal();

  StreamChatClient? _client;

  StreamChatClient get client {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized. Call initialize() first.');
    }
    return _client!;
  }

  bool get isInitialized => _client != null;

  /// Initialize Stream Chat client (call once at app startup)
  void initialize(String apiKey) {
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

    try {
      print('=== Fetching Stream Token ===');
      print('User ID: ${session.user.id}');

      await Future.delayed(const Duration(milliseconds: 500));

      final response = await supabase.functions.invoke(
        'generate-stream-token',
        method: HttpMethod.post,
      );

      print('Response status: ${response.status}');

      if (response.status != 200) {
        throw Exception('Failed to fetch Stream token. Status: ${response.status}');
      }

      if (response.data == null) {
        throw Exception('No data in response');
      }

      final data = response.data as Map<String, dynamic>;

      if (data['token'] == null) {
        throw Exception('No token in response data');
      }

      print('Token received successfully!');
      return data['token'] as String;

    } catch (e) {
      print('Error in fetchStreamToken: $e');
      rethrow;
    }
  }

  /// Connect user to Stream Chat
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

    // Disconnect existing user if any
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

  /// Create or get existing 1-to-1 channel
  Future<Channel> createOrGetChannel({
    required String otherUserId,
    required String currentUserId,
  }) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    try {
      print('Looking for existing channel between $currentUserId and $otherUserId');

      // First, try to find an existing channel between these two users
      final filter = Filter.and([
        Filter.equal('type', 'messaging'),
        Filter.in_('members', [currentUserId, otherUserId]),
      ]);

      // Query channels and await the first result from the stream
      final channelsStream = _client!.queryChannels(
        filter: filter,
        // sortOptions: [const SortOption('last_message_at')],
        paginationParams: const PaginationParams(limit: 1),
      );

      // Get the first list emitted from the stream
      final channelsList = await channelsStream.first;

      if (channelsList.isNotEmpty) {
        print('Found existing channel: ${channelsList.first.id}');
        return channelsList.first;
      }

      print('No existing channel found, creating new one');

      // Create new channel without specifying ID (Stream will auto-generate)
      final channel = _client!.channel(
        'messaging',
        extraData: {
          'members': [currentUserId, otherUserId],
        },
      );

      // Watch will create the channel with the specified members
      await channel.watch();

      print('New channel created: ${channel.id}');

      return channel;
    } catch (e) {
      print('Error in createOrGetChannel: $e');
      rethrow;
    }
  }

  /// Get all users except current user
  Future<List<User>> fetchUsers(String currentUserId) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    try {
      final response = await _client!.queryUsers(
        filter: Filter.notEqual('id', currentUserId),
        sort: [const SortOption('name')],
      );

      return response.users;
    } catch (e) {
      print('Error fetching users: $e');
      rethrow;
    }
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
}