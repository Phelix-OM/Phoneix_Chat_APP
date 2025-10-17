import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoURL;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime createdAt;
  final List<String> contacts;
  final List<String> savedUsers;
  final String themePreference;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoURL,
    this.isOnline = false,
    this.lastSeen,
    required this.createdAt,
    this.contacts = const [],
    this.savedUsers = const [],
    this.themePreference = 'system',
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      photoURL: data['photoURL'],
      isOnline: data['isOnline'] ?? false,
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      contacts: List<String>.from(data['contacts'] ?? []),
      savedUsers: List<String>.from(data['savedUsers'] ?? []),
      themePreference: data['themePreference'] ?? 'system',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoURL': photoURL,
      'isOnline': isOnline,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'contacts': contacts,
      'savedUsers': savedUsers,
      'themePreference': themePreference,
    };
  }
}
