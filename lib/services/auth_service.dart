import 'package:stream_chat_flutter/stream_chat_flutter.dart' as stream_chat_flutter;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'stream_service.dart';

class AuthService {
  final _supabase = Supabase.instance.client;
  final _streamService = StreamService();

  /// Complete authentication flow: Supabase + Stream Chat
  Future<void> signInAndConnectStream({
    required String email,
    required String password,
  }) async {
    try {
      // 1. Sign in with Supabase
      final authResponse = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (authResponse.user == null || authResponse.session == null) {
        throw Exception('Authentication failed');
      }

      // 2. Fetch Stream token from backend
      final streamToken = await _streamService.fetchStreamToken();

      // 3. Connect to Stream Chat with full user data
      await _streamService.connectUser(
        userId: authResponse.user!.id,
        token: streamToken,
        name: authResponse.user!.email?.split('@').first,
        imageUrl: authResponse.user!.userMetadata?['avatar_url'],
        extraData: {
          'email': authResponse.user!.email,
        },
      );
    } catch (e) {
      print('Sign in error: $e');
      rethrow;
    }
  }

  /// Complete registration flow: Supabase + Stream Chat
  Future<void> signUpAndConnectStream({
    required String email,
    required String password,
  }) async {
    try {
      // 1. Sign up with Supabase
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        throw Exception('Registration failed - no user returned');
      }

      // Check if email confirmation is required
      if (authResponse.session == null) {
        throw Exception('Please check your email to confirm your account before logging in');
      }

      // 2. Wait a bit for session to stabilize
      await Future.delayed(const Duration(milliseconds: 1000));

      // 3. Fetch Stream token from backend
      final streamToken = await _streamService.fetchStreamToken();

      // 4. Connect to Stream Chat with full user data
      await _streamService.connectUser(
        userId: authResponse.user!.id,
        token: streamToken,
        name: authResponse.user!.email?.split('@').first,
        extraData: {
          'email': authResponse.user!.email,
        },
      );
    } catch (e) {
      print('Sign up error: $e');
      rethrow;
    }
  }

  /// Sign out from both Supabase and Stream
  Future<void> signOut() async {
    await _streamService.disconnect();
    await _supabase.auth.signOut();
  }

  /// Check if user is authenticated
  bool get isAuthenticated => _supabase.auth.currentUser != null;

  /// Get current user ID
  String? get currentUserId => _supabase.auth.currentUser?.id;
}