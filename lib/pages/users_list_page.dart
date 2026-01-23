import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import '../services/stream_service.dart';
import 'channel_page.dart';

class UsersListPage extends StatefulWidget {
  const UsersListPage({super.key});

  @override
  State<UsersListPage> createState() => _UsersListPageState();
}

class _UsersListPageState extends State<UsersListPage> {
  final _streamService = StreamService();
  List<User>? _users;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final currentUserId = _streamService.client.state.currentUser?.id;

      if (currentUserId == null) {
        throw Exception('Not connected to Stream Chat');
      }

      print('Loading users for current user: $currentUserId');
      final users = await _streamService.fetchUsers(currentUserId);
      print('Loaded ${users.length} users');

      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading users: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startChat(User user) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final currentUserId = _streamService.client.state.currentUser?.id;

      if (currentUserId == null) {
        throw Exception('Not connected to Stream Chat');
      }

      print('Starting chat with user: ${user.id}');

      final channel = await _streamService.createOrGetChannel(
        otherUserId: user.id,
        currentUserId: currentUserId,
      );

      print('Channel created successfully');

      if (!mounted) return;

      // Remove loading dialog
      Navigator.of(context).pop();

      // Navigate to chat
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => StreamChannel(
            channel: channel,
            child: const ChannelPage(),
          ),
        ),
      );
    } catch (e) {
      print('Error starting chat: $e');

      if (!mounted) return;

      // Remove loading dialog
      Navigator.of(context).pop();

      // Show error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting chat: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select User'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _errorMessage = null;
              });
              _loadUsers();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Error loading users',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _loadUsers();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : _users == null || _users!.isEmpty
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('No other users yet'),
          ],
        ),
      )
          : ListView.builder(
        itemCount: _users!.length,
        itemBuilder: (context, index) {
          final user = _users![index];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor,
              child: Text(
                (user.name ?? user.id).substring(0, 1).toUpperCase(),
                style: const TextStyle(color: Colors.white),
              ),
            ),
            title: Text(user.name ?? user.id),
            subtitle: Text(user.extraData['email'] as String? ?? ''),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _startChat(user),
          );
        },
      ),
    );
  }
}