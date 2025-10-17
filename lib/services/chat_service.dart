import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:first_app/models/chat_model.dart';
import 'package:first_app/models/user_model.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();

  String get currentUserId => _auth.currentUser!.uid;

  // Typing indicators management
  final Map<String, Timer> _typingTimers = {};

  // Get stream of chat rooms for current user
  Stream<List<ChatRoom>> getChatRooms() {
    return _firestore
        .collection('chatRooms')
        .where('participants', arrayContains: currentUserId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return ChatRoom.fromFirestore(doc.data(), doc.id);
          }).toList();
        });
  }

  // Get stream of messages for a specific chat room
  Stream<List<Message>> getMessages(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Message.fromFirestore(doc.data(), doc.id);
          }).toList();
        });
  }

  // Send a message with proper security rule compliance
  Future<void> sendMessage({
    required String chatRoomId,
    required String text,
    required MessageType type,
    String? fileUrl,
    String? fileName,
  }) async {
    try {
      // Validate that user is in the chat room before sending
      final chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (!chatRoomDoc.exists) {
        throw Exception('Chat room does not exist');
      }

      final chatRoomData = chatRoomDoc.data() as Map<String, dynamic>;
      final participants = List<String>.from(
        chatRoomData['participants'] ?? [],
      );

      if (!participants.contains(currentUserId)) {
        throw Exception('You are not a participant in this chat room');
      }

      // Create message data with all required fields
      final messageData = {
        'chatRoomId': chatRoomId,
        'senderId': currentUserId,
        'text': text,
        'timestamp': Timestamp.now(),
        'type': type.index,
        'isRead': false,
        if (fileUrl != null) 'fileUrl': fileUrl,
        if (fileName != null) 'fileName': fileName,
      };

      // Add message to subcollection
      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .add(messageData);

      // Update chat room with last message info
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'lastMessage': type == MessageType.text
            ? text
            : _getMessagePreview(type, fileName),
        'lastMessageTime': Timestamp.now(),
        'lastMessageSender': currentUserId,
        'lastMessageType': type.index,
      });
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  // Upload file to storage with proper error handling
  Future<String> uploadFile(
    File file,
    String chatRoomId,
    String fileType,
  ) async {
    try {
      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final Reference storageRef = _storage.ref().child(
        'chat_files/$chatRoomId/$fileName',
      );

      final UploadTask uploadTask = storageRef.putFile(file);
      final TaskSnapshot snapshot = await uploadTask;

      if (snapshot.state == TaskState.success) {
        final String downloadUrl = await snapshot.ref.getDownloadURL();
        return downloadUrl;
      } else {
        throw Exception('File upload failed: ${snapshot.state}');
      }
    } catch (e) {
      throw Exception('File upload failed: $e');
    }
  }

  // Send image message
  Future<void> sendImageMessage(String chatRoomId) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
      );

      if (image != null) {
        final File imageFile = File(image.path);
        final String downloadUrl = await uploadFile(
          imageFile,
          chatRoomId,
          'image',
        );

        await sendMessage(
          chatRoomId: chatRoomId,
          text: 'Image',
          type: MessageType.image,
          fileUrl: downloadUrl,
          fileName: image.name,
        );
      }
    } catch (e) {
      throw Exception('Failed to send image: $e');
    }
  }

  // Send file message
  Future<void> sendFileMessage(String chatRoomId) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final File file = File(result.files.single.path!);
        final String downloadUrl = await uploadFile(file, chatRoomId, 'file');

        await sendMessage(
          chatRoomId: chatRoomId,
          text: result.files.single.name,
          type: MessageType.file,
          fileUrl: downloadUrl,
          fileName: result.files.single.name,
        );
      }
    } catch (e) {
      throw Exception('Failed to send file: $e');
    }
  }

  // Send audio message
  Future<void> sendAudioMessage(String chatRoomId) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final File audioFile = File(result.files.single.path!);
        final String downloadUrl = await uploadFile(
          audioFile,
          chatRoomId,
          'audio',
        );

        await sendMessage(
          chatRoomId: chatRoomId,
          text: 'Audio message',
          type: MessageType.audio,
          fileUrl: downloadUrl,
          fileName: result.files.single.name,
        );
      }
    } catch (e) {
      throw Exception('Failed to send audio: $e');
    }
  }

  // Typing indicators
  Future<void> setUserTyping(String chatRoomId, bool isTyping) async {
    await _firestore.collection('chatRooms').doc(chatRoomId).update({
      'typingUsers.$currentUserId': isTyping ? Timestamp.now() : null,
    });

    // Auto-clear typing status after 3 seconds
    if (isTyping) {
      _typingTimers[chatRoomId]?.cancel();
      _typingTimers[chatRoomId] = Timer(const Duration(seconds: 3), () {
        setUserTyping(chatRoomId, false);
      });
    }
  }

  // Stream for typing indicators
  Stream<Map<String, dynamic>> getTypingUsers(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .snapshots()
        .map((snapshot) => snapshot.data()?['typingUsers'] ?? {});
  }

  // Message management
  Future<void> deleteMessage(String chatRoomId, String messageId) async {
    try {
      final messageDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Message not found');
      }

      final messageData = messageDoc.data() as Map<String, dynamic>;
      final senderId = messageData['senderId'] as String;

      // Allow deletion only if user is the sender
      if (senderId != currentUserId) {
        throw Exception('You can only delete your own messages');
      }

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({
            'isDeleted': true,
            'deletedAt': Timestamp.now(),
            'text': 'This message was deleted',
            'fileUrl': null,
            'fileName': null,
          });
    } catch (e) {
      throw Exception('Failed to delete message: $e');
    }
  }

  Future<void> editMessage(
    String chatRoomId,
    String messageId,
    String newText,
  ) async {
    try {
      final messageDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .get();

      if (!messageDoc.exists) {
        throw Exception('Message not found');
      }

      final messageData = messageDoc.data() as Map<String, dynamic>;
      final senderId = messageData['senderId'] as String;

      if (senderId != currentUserId) {
        throw Exception('You can only edit your own messages');
      }

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .doc(messageId)
          .update({
            'text': newText,
            'isEdited': true,
            'editedAt': Timestamp.now(),
          });
    } catch (e) {
      throw Exception('Failed to edit message: $e');
    }
  }

  // Group management
  Future<void> updateGroupInfo(
    String chatRoomId, {
    String? groupName,
    String? groupImage,
    List<String>? participants,
  }) async {
    try {
      final updateData = <String, dynamic>{};

      if (groupName != null) updateData['groupName'] = groupName;
      if (groupImage != null) updateData['groupImage'] = groupImage;
      if (participants != null) updateData['participants'] = participants;

      updateData['updatedAt'] = Timestamp.now();

      await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .update(updateData);
    } catch (e) {
      throw Exception('Failed to update group info: $e');
    }
  }

  Future<void> removeGroupMember(String chatRoomId, String userId) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'participants': FieldValue.arrayRemove([userId]),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to remove group member: $e');
    }
  }

  Future<void> leaveGroup(String chatRoomId) async {
    try {
      await _firestore.collection('chatRooms').doc(chatRoomId).update({
        'participants': FieldValue.arrayRemove([currentUserId]),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to leave group: $e');
    }
  }

  // Create or get existing chat room between users with proper validation
  Future<String> createChatRoom(
    List<String> participants, {
    String? groupName,
    bool isGroup = false,
  }) async {
    try {
      // Ensure current user is included in participants
      if (!participants.contains(currentUserId)) {
        participants.add(currentUserId);
      }

      // Validate participants array
      if (participants.isEmpty) {
        throw Exception('Participants list cannot be empty');
      }

      String roomId;

      if (isGroup) {
        if (groupName == null || groupName.trim().isEmpty) {
          throw Exception('Group name is required for group chats');
        }

        roomId = 'group_${DateTime.now().millisecondsSinceEpoch}';

        final newRoomData = {
          'id': roomId,
          'participants': participants,
          'lastMessage': 'Group created',
          'lastMessageTime': Timestamp.now(),
          'lastMessageSender': currentUserId,
          'lastMessageType': MessageType.text.index,
          'unreadCount': 0,
          'createdAt': Timestamp.now(),
          'isGroup': true,
          'groupName': groupName,
          'groupAdmin': currentUserId,
          'groupMembers': participants,
          'typingUsers': {},
        };

        await _firestore.collection('chatRooms').doc(roomId).set(newRoomData);

        // Create workspace for group
        await _createWorkspace(roomId, groupName);
      } else {
        participants.sort();
        roomId = participants.join('_');

        final roomDoc = await _firestore
            .collection('chatRooms')
            .doc(roomId)
            .get();

        if (!roomDoc.exists) {
          final newRoomData = {
            'id': roomId,
            'participants': participants,
            'lastMessage': 'Chat started',
            'lastMessageTime': Timestamp.now(),
            'lastMessageSender': currentUserId,
            'lastMessageType': MessageType.text.index,
            'unreadCount': 0,
            'createdAt': Timestamp.now(),
            'isGroup': false,
            'typingUsers': {},
          };

          await _firestore.collection('chatRooms').doc(roomId).set(newRoomData);
        }
      }

      return roomId;
    } catch (e) {
      throw Exception('Failed to create chat room: $e');
    }
  }

  // Create workspace for group with proper error handling
  Future<void> _createWorkspace(String chatRoomId, String workspaceName) async {
    try {
      await _firestore.collection('workspaces').doc(chatRoomId).set({
        'id': chatRoomId,
        'name': workspaceName,
        'createdBy': currentUserId,
        'createdAt': Timestamp.now(),
        'sections': {
          'documents': [],
          'videos': [],
          'resources': [],
          'notes': [],
        },
        'members': FieldValue.arrayUnion([currentUserId]),
      });
    } catch (e) {
      print('Workspace creation failed: $e');
    }
  }

  // Mark messages as read with batch operation
  Future<void> markMessagesAsRead(String chatRoomId) async {
    try {
      final messagesSnapshot = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .collection('messages')
          .where('senderId', isNotEqualTo: currentUserId)
          .where('isRead', isEqualTo: false)
          .get();

      if (messagesSnapshot.docs.isNotEmpty) {
        final batch = _firestore.batch();
        for (final doc in messagesSnapshot.docs) {
          batch.update(doc.reference, {'isRead': true});
        }
        await batch.commit();
      }
    } catch (e) {
      throw Exception('Failed to mark messages as read: $e');
    }
  }

  // Search users by email or display name with error handling
  Stream<List<UserModel>> searchUsers(String query) {
    if (query.isEmpty) {
      return Stream.value([]);
    }

    try {
      return _firestore
          .collection('users')
          .where('email', isGreaterThanOrEqualTo: query)
          .where('email', isLessThan: '${query}z')
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) {
              return UserModel.fromFirestore(doc.data(), doc.id);
            }).toList();
          });
    } catch (e) {
      return Stream.value([]);
    }
  }

  // Update user online status with timestamp
  Future<void> updateUserStatus(bool isOnline) async {
    try {
      final updateData = {'isOnline': isOnline, 'lastSeen': Timestamp.now()};

      await _firestore
          .collection('users')
          .doc(currentUserId)
          .update(updateData);
    } catch (e) {
      print('Failed to update user status: $e');
    }
  }

  // Add resource to workspace with validation
  Future<void> addWorkspaceResource(
    String workspaceId,
    String section,
    String resourceName,
    String resourceUrl,
    String resourceType,
  ) async {
    try {
      final validSections = ['documents', 'videos', 'resources', 'notes'];
      if (!validSections.contains(section)) {
        throw Exception('Invalid section: $section');
      }

      final resourceData = {
        'name': resourceName,
        'url': resourceUrl,
        'type': resourceType,
        'uploadedBy': currentUserId,
        'uploadedAt': Timestamp.now(),
      };

      await _firestore.collection('workspaces').doc(workspaceId).update({
        'sections.$section': FieldValue.arrayUnion([resourceData]),
      });
    } catch (e) {
      throw Exception('Failed to add workspace resource: $e');
    }
  }

  // Get workspace data with error handling
  Stream<DocumentSnapshot> getWorkspace(String workspaceId) {
    return _firestore
        .collection('workspaces')
        .doc(workspaceId)
        .snapshots()
        .handleError((error) {
          print('Error fetching workspace: $error');
        });
  }

  // Check if user can access chat room (for security validation)
  Future<bool> canAccessChatRoom(String chatRoomId) async {
    try {
      final chatRoomDoc = await _firestore
          .collection('chatRooms')
          .doc(chatRoomId)
          .get();

      if (!chatRoomDoc.exists) {
        return false;
      }

      final chatRoomData = chatRoomDoc.data() as Map<String, dynamic>;
      final participants = List<String>.from(
        chatRoomData['participants'] ?? [],
      );

      return participants.contains(currentUserId);
    } catch (e) {
      return false;
    }
  }

  // Get unread message count for a chat room
  Stream<int> getUnreadCount(String chatRoomId) {
    return _firestore
        .collection('chatRooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('senderId', isNotEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  String _getMessagePreview(MessageType type, String? fileName) {
    switch (type) {
      case MessageType.image:
        return '📷 Image';
      case MessageType.video:
        return '🎥 Video';
      case MessageType.file:
        return '📄 ${fileName ?? 'File'}';
      case MessageType.audio:
        return '🎵 Audio';
      default:
        return 'Message';
    }
  }

  // Cleanup timers
  void dispose() {
    for (final timer in _typingTimers.values) {
      timer.cancel();
    }
    _typingTimers.clear();
  }
}
