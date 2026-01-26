import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import '../services/stream_service.dart';
import 'channel_page.dart';
import 'create_group_page.dart';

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

  // Selection state
  bool _isSelectionMode = false;
  final Set<String> _selectedUserIds = {};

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

  void _toggleSelection(String userId) {
    setState(() {
      if (_selectedUserIds.contains(userId)) {
        _selectedUserIds.remove(userId);
        if (_selectedUserIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedUserIds.add(userId);
      }
    });
  }

  void _enterSelectionMode(String userId) {
    setState(() {
      _isSelectionMode = true;
      _selectedUserIds.add(userId);
    });
  }

  void _cancelSelection() {
    setState(() {
      _isSelectionMode = false;
      _selectedUserIds.clear();
    });
  }

  void _createGroupChat() {
    if (_selectedUserIds.isEmpty) return;

    final selectedUsers = _users!
        .where((user) => _selectedUserIds.contains(user.id))
        .toList();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateGroupPage(selectedUsers: selectedUsers),
      ),
    ).then((_) {
      // Reset selection after returning
      _cancelSelection();
    });
  }

  Future<void> _startChat(User user) async {
    if (_isSelectionMode) {
      _toggleSelection(user.id);
      return;
    }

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

      final channel = await _streamService.createOrGetOneToOneChannel(
        currentUserId: currentUserId,
        otherUserId: user.id,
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
        leading: _isSelectionMode
            ? IconButton(
          icon: const Icon(Icons.close),
          onPressed: _cancelSelection,
        )
            : null,
        title: Text(_isSelectionMode
            ? '${_selectedUserIds.length} selected'
            : 'Select User'),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _selectedUserIds.length >= 2
                  ? _createGroupChat
                  : null,
              tooltip: 'Create Group',
            )
          else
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
          final isSelected = _selectedUserIds.contains(user.id);

          return ListTile(
            selected: isSelected,
            selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.1),
            leading: Stack(
              children: [
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    (user.name ?? user.id).substring(0, 1).toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                if (_isSelectionMode)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.green
                            : Colors.grey[300],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                        Icons.check,
                        size: 12,
                        color: Colors.white,
                      )
                          : null,
                    ),
                  ),
              ],
            ),
            title: Text(user.name ?? user.id),
            subtitle: Text(user.extraData['email'] as String? ?? ''),
            trailing: _isSelectionMode
                ? null
                : const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => _startChat(user),
            onLongPress: () {
              if (!_isSelectionMode) {
                _enterSelectionMode(user.id);
              }
            },
          );
        },
      ),
      floatingActionButton: _isSelectionMode && _selectedUserIds.length >= 2
          ? FloatingActionButton.extended(
        onPressed: _createGroupChat,
        icon: const Icon(Icons.group_add),
        label: Text('Create Group (${_selectedUserIds.length})'),
      )
          : null,
    );
  }
}