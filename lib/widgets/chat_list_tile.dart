import 'package:first_app/models/chat_model.dart';
import 'package:first_app/theme/theme.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ChatListTile extends StatelessWidget {
  final ChatRoom chatRoom;
  final VoidCallback onTap;

  const ChatListTile({super.key, required this.chatRoom, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (chatRoom.isGroup) {
      return _buildGroupChatTile(context);
    } else {
      return _buildIndividualChatTile(context);
    }
  }

  Widget _buildGroupChatTile(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          onTap: onTap,
          leading: _buildGroupAvatar(),
          title: Text(
            chatRoom.groupName ?? 'Group Chat',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${chatRoom.participants.length} members • ${chatRoom.lastMessage}',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _buildTrailingSection(context),
        ),
      ),
    );
  }

  Widget _buildIndividualChatTile(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final otherUserId = chatRoom.participants.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );

    if (otherUserId.isEmpty) {
      // This handles the case where user is chatting with themselves
      return _buildSelfChatTile(context);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(otherUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingTile(context);
        }

        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final displayName = userData?['displayName'] ?? 'Unknown User';
        final photoURL = userData?['photoURL'];
        final isOnline = userData?['isOnline'] ?? false;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: Card(
            elevation: 2,
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              onTap: onTap,
              leading: _buildUserAvatar(photoURL, displayName, isOnline, false),
              title: Text(
                displayName,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                chatRoom.lastMessage,
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.7),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: _buildTrailingSection(context),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelfChatTile(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          onTap: onTap,
          leading: _buildUserAvatar(
            currentUser?.photoURL,
            currentUser?.displayName ?? 'Me',
            true, // Always online for self-chat
            true, // isSelfChat
          ),
          title: Text(
            'My Notes',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            chatRoom.lastMessage,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: _buildTrailingSection(context),
        ),
      ),
    );
  }

  Widget _buildLoadingTile(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.grey,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text('Loading...'),
          subtitle: Text('...'),
        ),
      ),
    );
  }

  Widget _buildUserAvatar(
    String? photoURL,
    String displayName,
    bool isOnline,
    bool isSelfChat,
  ) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: isSelfChat
              ? AppTheme.accentBlue.withOpacity(0.1)
              : AppTheme.midnightBlue.withOpacity(0.1),
          backgroundImage: photoURL != null
              ? CachedNetworkImageProvider(photoURL)
              : null,
          child: photoURL == null
              ? Icon(
                  isSelfChat ? Icons.note : Icons.person,
                  color: isSelfChat
                      ? AppTheme.accentBlue
                      : AppTheme.midnightBlue,
                )
              : null,
        ),
        if (isOnline && !isSelfChat)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGroupAvatar() {
    return CircleAvatar(
      radius: 24,
      backgroundColor: AppTheme.midnightBlue.withOpacity(0.1),
      child: Icon(Icons.group, color: AppTheme.midnightBlue, size: 28),
    );
  }

  Widget _buildTrailingSection(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _formatTime(chatRoom.lastMessageTime),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            fontSize: 12,
          ),
        ),
        if (chatRoom.unreadCount > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.accentBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              chatRoom.unreadCount.toString(),
              style: const TextStyle(
                color: Colors.black,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final messageDay = DateTime(time.year, time.month, time.day);

    if (messageDay == today) {
      return DateFormat('HH:mm').format(time);
    } else if (messageDay == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM dd').format(time);
    }
  }
}
