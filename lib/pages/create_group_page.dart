import 'package:flutter/material.dart';
import 'package:stream_chat_flutter/stream_chat_flutter.dart';
import '../services/stream_service.dart';
import 'channel_page.dart';

class CreateGroupPage extends StatefulWidget {
  final List<User> selectedUsers;

  const CreateGroupPage({
    super.key,
    required this.selectedUsers,
  });

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _groupNameController = TextEditingController();
  final _streamService = StreamService();
  bool _isCreating = false;

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    if (_groupNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a group name'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      final currentUserId = _streamService.client.state.currentUser?.id;

      if (currentUserId == null) {
        throw Exception('Not connected to Stream Chat');
      }

      print('Creating group chat with ${widget.selectedUsers.length} members');

      // Create list of all member IDs (including current user)
      final memberIds = [
        currentUserId,
        ...widget.selectedUsers.map((u) => u.id),
      ];

      // Create the group channel
      final channel = await _streamService.createGroupChannel(
        groupName: _groupNameController.text.trim(),
        memberIds: memberIds,
      );

      print('Group channel created: ${channel.id}');

      if (!mounted) return;

      // Navigate to the new group chat, removing all previous routes
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => StreamChannel(
            channel: channel,
            child: const ChannelPage(),
          ),
        ),
            (route) => route.isFirst, // Keep only the first route (home)
      );
    } catch (e) {
      print('Error creating group: $e');

      if (!mounted) return;

      setState(() {
        _isCreating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error creating group: $e'),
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
        title: const Text('New Group'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.group,
                        size: 32,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextField(
                        controller: _groupNameController,
                        decoration: const InputDecoration(
                          hintText: 'Group name',
                          border: OutlineInputBorder(),
                        ),
                        autofocus: true,
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Participants: ${widget.selectedUsers.length + 1}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: widget.selectedUsers.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  // Current user
                  final currentUser = _streamService.client.state.currentUser;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).primaryColor,
                      child: Text(
                        (currentUser?.name ?? currentUser?.id ?? 'You')
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(currentUser?.name ?? currentUser?.id ?? 'You'),
                    subtitle: const Text('You'),
                    trailing: const Text(
                      'Admin',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                final user = widget.selectedUsers[index - 1];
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
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _isCreating
          ? const FloatingActionButton(
        onPressed: null,
        child: CircularProgressIndicator(color: Colors.white),
      )
          : FloatingActionButton.extended(
        onPressed: _createGroup,
        icon: const Icon(Icons.check),
        label: const Text('Create Group'),
      ),
    );
  }
}