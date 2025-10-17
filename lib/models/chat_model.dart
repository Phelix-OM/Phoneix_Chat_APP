import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, image, video, file, audio }

class Message {
  final String id;
  final String chatRoomId;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final MessageType type;
  final bool isRead;
  final String? fileUrl;
  final String? fileName;
  final String? thumbnailUrl;
  final bool isDeleted;
  final DateTime? deletedAt;
  final bool isEdited;
  final DateTime? editedAt;

  Message({
    required this.id,
    required this.chatRoomId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.type,
    this.isRead = false,
    this.fileUrl,
    this.fileName,
    this.thumbnailUrl,
    this.isDeleted = false,
    this.deletedAt,
    this.isEdited = false,
    this.editedAt,
  });

  factory Message.fromFirestore(Map<String, dynamic> data, String id) {
    return Message(
      id: id,
      chatRoomId: data['chatRoomId'] ?? '',
      senderId: data['senderId'] ?? '',
      text: data['text'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      type: MessageType.values[data['type'] ?? 0],
      isRead: data['isRead'] ?? false,
      fileUrl: data['fileUrl'],
      fileName: data['fileName'],
      thumbnailUrl: data['thumbnailUrl'],
      isDeleted: data['isDeleted'] ?? false,
      deletedAt: data['deletedAt'] != null
          ? (data['deletedAt'] as Timestamp).toDate()
          : null,
      isEdited: data['isEdited'] ?? false,
      editedAt: data['editedAt'] != null
          ? (data['editedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'chatRoomId': chatRoomId,
      'senderId': senderId,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
      'type': type.index,
      'isRead': isRead,
      'fileUrl': fileUrl,
      'fileName': fileName,
      'thumbnailUrl': thumbnailUrl,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'isEdited': isEdited,
      'editedAt': editedAt != null ? Timestamp.fromDate(editedAt!) : null,
    };
  }
}

class ChatRoom {
  final String id;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String lastMessageSender;
  final int unreadCount;
  final DateTime createdAt;
  final bool isGroup;
  final String? groupName;
  final String? groupAdmin;
  final List<String>? groupMembers;
  final String? groupImage;
  final DateTime? updatedAt;
  final Map<String, dynamic>? typingUsers;

  ChatRoom({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageSender,
    required this.unreadCount,
    required this.createdAt,
    this.isGroup = false,
    this.groupName,
    this.groupAdmin,
    this.groupMembers,
    this.groupImage,
    this.updatedAt,
    this.typingUsers,
  });

  factory ChatRoom.fromFirestore(Map<String, dynamic> data, String id) {
    return ChatRoom(
      id: id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime:
          (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessageSender: data['lastMessageSender'] ?? '',
      unreadCount: data['unreadCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isGroup: data['isGroup'] ?? false,
      groupName: data['groupName'],
      groupAdmin: data['groupAdmin'],
      groupMembers: data['groupMembers'] != null
          ? List<String>.from(data['groupMembers'])
          : null,
      groupImage: data['groupImage'],
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      typingUsers: data['typingUsers'] != null
          ? Map<String, dynamic>.from(data['typingUsers'])
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'lastMessageSender': lastMessageSender,
      'unreadCount': unreadCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'isGroup': isGroup,
      'groupName': groupName,
      'groupAdmin': groupAdmin,
      'groupMembers': groupMembers,
      'groupImage': groupImage,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'typingUsers': typingUsers,
    };
  }
}

class Workspace {
  final String id;
  final String name;
  final String createdBy;
  final DateTime createdAt;
  final Map<String, dynamic> sections;
  final List<String> members;
  final DateTime? updatedAt;

  Workspace({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdAt,
    required this.sections,
    required this.members,
    this.updatedAt,
  });

  factory Workspace.fromFirestore(Map<String, dynamic> data, String id) {
    return Workspace(
      id: id,
      name: data['name'] ?? '',
      createdBy: data['createdBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      sections: Map<String, dynamic>.from(data['sections'] ?? {}),
      members: List<String>.from(data['members'] ?? []),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'name': name,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'sections': sections,
      'members': members,
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
