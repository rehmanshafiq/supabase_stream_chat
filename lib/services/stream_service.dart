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
  // Future<String> fetchStreamToken() async {
  //   final supabase = Supabase.instance.client;
  //   final session = supabase.auth.currentSession;
  //
  //   if (session == null) {
  //     throw Exception('No active Supabase session');
  //   }
  //
  //   try {
  //     print('=== Fetching Stream Token ===');
  //     print('User ID: ${session.user.id}');
  //     print('User Email: ${session.user.email}');
  //     print('Session exists: true');
  //     print('Access token exists: ${session.accessToken.isNotEmpty}');
  //     print('Access token length: ${session.accessToken.length}');
  //
  //     // Add a small delay to ensure session is stable
  //     await Future.delayed(const Duration(milliseconds: 500));
  //
  //     print('Calling Edge Function...');
  //
  //     // Use Supabase Functions.invoke with proper method
  //     final response = await supabase.functions.invoke(
  //       'generate-stream-token',
  //       method: HttpMethod.post,
  //     );
  //
  //     print('Response received');
  //     print('Status: ${response.status}');
  //     print('Data: ${response.data}');
  //
  //     if (response.status != 200) {
  //       throw Exception(
  //           'Failed to fetch Stream token. Status: ${response.status}, '
  //               'Data: ${response.data}'
  //       );
  //     }
  //
  //     if (response.data == null) {
  //       throw Exception('No data in response');
  //     }
  //
  //     final data = response.data as Map<String, dynamic>;
  //
  //     if (data['token'] == null) {
  //       throw Exception('No token in response data: $data');
  //     }
  //
  //     print('Token received successfully!');
  //     return data['token'] as String;
  //
  //   } catch (e, stackTrace) {
  //     print('=== ERROR in fetchStreamToken ===');
  //     print('Error: $e');
  //     print('StackTrace: $stackTrace');
  //     rethrow;
  //   }
  // }

  Future<String> fetchStreamToken() async {
    final supabase = Supabase.instance.client;
    final session = supabase.auth.currentSession;

    if (session == null) {
      throw Exception('No active Supabase session');
    }

    final response = await supabase.functions.invoke(
      'generate-stream-token',
      method: HttpMethod.post,
      headers: {
        'Authorization': 'Bearer ${session.accessToken}',
      },
    );

    if (response.status != 200) {
      throw Exception(
        'Failed to fetch Stream token. '
            'Status: ${response.status}, Data: ${response.data}',
      );
    }

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw Exception('Unexpected response format: $data');
    }

    final token = data['token'];
    if (token is! String || token.isEmpty) {
      throw Exception('Invalid Stream token received');
    }

    return token;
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

    // Create deterministic channel ID (sorted user IDs)
    final members = [currentUserId, otherUserId]..sort();
    final channelId = members.join('-');

    final channel = _client!.channel(
      'messaging',
      id: channelId,
      extraData: {
        'members': members,
      },
    );

    // Watch will create the channel if it doesn't exist
    await channel.watch();

    return channel;
  }

  /// Get all users except current user
  Future<List<User>> fetchUsers(String currentUserId) async {
    if (_client == null) {
      throw Exception('StreamChatClient not initialized');
    }

    try {
      final response = await _client!.queryUsers(
        filter: Filter.notEqual('id', currentUserId),
        sort: [SortOption('name')],
      );

      return response.users;
    } catch (e) {
      throw Exception('Error fetching users: $e');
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