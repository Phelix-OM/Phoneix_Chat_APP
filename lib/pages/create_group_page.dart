import 'package:first_app/auth.dart';
import 'package:first_app/services/chat_service.dart';
import 'package:first_app/theme/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:first_app/pages/chat_page.dart';

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final Auth _auth = Auth();
  final ChatService _chatService = ChatService();
  final TextEditingController _groupNameController = TextEditingController();
  final List<String> _selectedUsers = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Create Group'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        actions: [
          if (_selectedUsers.isNotEmpty)
            IconButton(icon: const Icon(Icons.check), onPressed: _createGroup),
        ],
      ),
      body: Column(
        children: [
          // Group name input
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _groupNameController,
              decoration: InputDecoration(
                labelText: 'Group Name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.group),
              ),
            ),
          ),

          // Selected users
          if (_selectedUsers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Selected Users (${_selectedUsers.length})',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(16),
                itemCount: _selectedUsers.length,
                itemBuilder: (context, index) {
                  return _buildSelectedUserChip(_selectedUsers[index]);
                },
              ),
            ),
          ],

          // User list
          Expanded(child: _buildUserList()),
        ],
      ),
    );
  }

  Widget _buildUserList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where(
            'email',
            isNotEqualTo: FirebaseAuth.instance.currentUser!.email,
          )
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data?.docs ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userDoc = users[index];
            final userData = userDoc.data() as Map<String, dynamic>;
            final userId = userDoc.id;

            return _buildUserTile(userData, userId);
          },
        );
      },
    );
  }

  Widget _buildUserTile(Map<String, dynamic> userData, String userId) {
    final displayName = userData['displayName'] ?? 'Unknown User';
    final email = userData['email'] ?? '';
    final photoURL = userData['photoURL'];
    final isSelected = _selectedUsers.contains(userId);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          onTap: () => _toggleUserSelection(userId),
          leading: _buildUserAvatar(photoURL, displayName),
          title: Text(
            displayName,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            email,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          trailing: Checkbox(
            value: isSelected,
            onChanged: (_) => _toggleUserSelection(userId),
            fillColor: WidgetStateProperty.all(AppTheme.midnightBlue),
          ),
        ),
      ),
    );
  }

  Widget _buildUserAvatar(String? photoURL, String displayName) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppTheme.midnightBlue.withOpacity(0.1),
      backgroundImage: photoURL != null ? NetworkImage(photoURL) : null,
      child: photoURL == null
          ? Text(
              displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
              style: TextStyle(
                color: AppTheme.midnightBlue,
                fontWeight: FontWeight.bold,
              ),
            )
          : null,
    );
  }

  Widget _buildSelectedUserChip(String userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();

        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        final displayName = userData?['displayName'] ?? 'Unknown';

        return Container(
          margin: const EdgeInsets.only(right: 8),
          child: Chip(
            label: Text(displayName),
            onDeleted: () => _removeUserFromSelection(userId),
            backgroundColor: AppTheme.midnightBlue.withOpacity(0.1),
          ),
        );
      },
    );
  }

  void _toggleUserSelection(String userId) {
    setState(() {
      if (_selectedUsers.contains(userId)) {
        _selectedUsers.remove(userId);
      } else {
        _selectedUsers.add(userId);
      }
    });
  }

  void _removeUserFromSelection(String userId) {
    setState(() {
      _selectedUsers.remove(userId);
    });
  }

  Future<void> _createGroup() async {
    if (_groupNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a group name')),
      );
      return;
    }

    if (_selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one user')),
      );
      return;
    }

    try {
      final participants = [
        ..._selectedUsers,
        FirebaseAuth.instance.currentUser!.uid,
      ];
      final chatRoomId = await _chatService.createChatRoom(
        participants,
        groupName: _groupNameController.text.trim(),
        isGroup: true,
      );

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              chatRoomId: chatRoomId,
              otherUserId: '', // Not used for groups
              isGroup: true,
              groupName: _groupNameController.text.trim(),
            ),
          ),
          (route) => route.isFirst,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create group: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
