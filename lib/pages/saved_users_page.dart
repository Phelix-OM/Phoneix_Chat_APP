import 'package:first_app/auth.dart';
import 'package:first_app/models/user_model.dart';
import 'package:first_app/services/chat_service.dart';
import 'package:first_app/theme/theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:first_app/pages/chat_page.dart';

class SavedUsersPage extends StatefulWidget {
  const SavedUsersPage({super.key});

  @override
  State<SavedUsersPage> createState() => _SavedUsersPageState();
}

class _SavedUsersPageState extends State<SavedUsersPage> {
  final Auth _auth = Auth();
  final ChatService _chatService = ChatService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Saved Users'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
      ),
      body: StreamBuilder<List<String>>(
        stream: _auth.getSavedUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return _buildErrorState();
          }

          final savedUserIds = snapshot.data!;

          if (savedUserIds.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: savedUserIds.length,
            itemBuilder: (context, index) {
              return _buildSavedUserTile(savedUserIds[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildSavedUserTile(String userId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        if (userData == null) return const SizedBox();

        final displayName = userData['displayName'] ?? 'Unknown User';
        final email = userData['email'] ?? '';
        final photoURL = userData['photoURL'];
        final isOnline = userData['isOnline'] ?? false;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: Card(
            elevation: 2,
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              onTap: () => _startChat(userId),
              leading: _buildUserAvatar(photoURL, displayName, isOnline),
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
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    color: isOnline ? Colors.green : Colors.grey,
                    size: 12,
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chat_bubble_outline, color: AppTheme.midnightBlue),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUserAvatar(String? photoURL, String displayName, bool isOnline) {
    return Stack(
      children: [
        CircleAvatar(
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
        ),
        if (isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _startChat(String otherUserId) async {
    try {
      final chatRoomId = await _chatService.createChatRoom([otherUserId]);

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                ChatPage(chatRoomId: chatRoomId, otherUserId: otherUserId),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to start chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.midnightBlue),
          const SizedBox(height: 16),
          Text(
            'Loading saved users...',
            style: TextStyle(color: AppTheme.lightBackground),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          Text(
            'Failed to load saved users',
            style: TextStyle(color: AppTheme.darkBlue, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_border,
            color: AppTheme.midnightBlue.withOpacity(0.5),
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            'No saved users',
            style: TextStyle(
              color: AppTheme.midnightBlue,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Save users to quickly start conversations',
            style: TextStyle(color: AppTheme.lightBackground),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
