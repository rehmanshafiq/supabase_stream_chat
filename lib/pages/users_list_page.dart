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
      final currentUserId = _streamService.client.state.currentUser!.id;
      final users = await _streamService.fetchUsers(currentUserId);

      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startChat(User user) async {
    try {
      final currentUserId = _streamService.client.state.currentUser!.id;
      final channel = await _streamService.createOrGetChannel(
        otherUserId: user.id,
        currentUserId: currentUserId,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => StreamChannel(
            channel: channel,
            child: const ChannelPage(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting chat: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select User'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text('Error: $_errorMessage'))
          : _users == null || _users!.isEmpty
          ? const Center(child: Text('No users found'))
          : ListView.builder(
        itemCount: _users!.length,
        itemBuilder: (context, index) {
          final user = _users![index];
          return ListTile(
            leading: StreamUserAvatar(user: user),
            title: Text(user.name ?? user.id),
            subtitle: Text(user.extraData['email'] as String? ?? ''),
            onTap: () => _startChat(user),
          );
        },
      ),
    );
  }
}