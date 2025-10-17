import 'package:first_app/models/chat_model.dart';
import 'package:first_app/services/chat_service.dart';
import 'package:first_app/theme/theme.dart';
import 'package:first_app/widgets/chat_list_tile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:first_app/pages/chat_page.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final ChatService _chatService = ChatService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Chats'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'create_self_chat') {
                _createSelfChat();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'create_self_chat',
                child: Text('Create Notes Chat'),
              ),
            ],
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: StreamBuilder<List<ChatRoom>>(
        stream: _chatService.getChatRooms(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState(context);
          }

          if (snapshot.hasError) {
            return _buildErrorState(context, snapshot.error.toString());
          }

          final chatRooms = snapshot.data ?? [];

          if (chatRooms.isEmpty) {
            return _buildEmptyState(context);
          }

          return _buildChatList(chatRooms);
        },
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Theme.of(context).primaryColor),
          const SizedBox(height: 16),
          Text(
            'Loading chats...',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 64),
          const SizedBox(height: 16),
          Text(
            'Error loading chats',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            color: Theme.of(context).primaryColor,
            size: 80,
          ),
          const SizedBox(height: 16),
          Text(
            'No chats yet',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start a conversation by searching for users\nor create a notes chat with yourself',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _createSelfChat,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.midnightBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Notes Chat'),
          ),
        ],
      ),
    );
  }

  Widget _buildChatList(List<ChatRoom> chatRooms) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: chatRooms.length,
      itemBuilder: (context, index) {
        final chatRoom = chatRooms[index];
        return ChatListTile(
          chatRoom: chatRoom,
          onTap: () => _navigateToChat(chatRoom),
        );
      },
    );
  }

  void _navigateToChat(ChatRoom chatRoom) {
    // Mark messages as read when entering chat
    _chatService.markMessagesAsRead(chatRoom.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatPage(
          chatRoomId: chatRoom.id,
          otherUserId: _getOtherUserId(chatRoom),
          isGroup: chatRoom.isGroup,
          groupName: chatRoom.groupName,
        ),
      ),
    );
  }

  String _getOtherUserId(ChatRoom chatRoom) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    if (chatRoom.isGroup) {
      return ''; // Not needed for groups
    }

    // For self-chat, return empty string
    if (chatRoom.participants.length == 1 &&
        chatRoom.participants.contains(currentUserId)) {
      return '';
    }

    return chatRoom.participants.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
  }

  Future<void> _createSelfChat() async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser!.uid;
      final chatRoomId = await _chatService.createChatRoom([currentUserId]);

      // Navigate to the self-chat
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatPage(
              chatRoomId: chatRoomId,
              otherUserId: '',
              isGroup: false,
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create notes chat: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
