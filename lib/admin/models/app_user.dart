// app_user.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid, name, email, avatar, role;
  final bool blocked;
  final int subscribers;
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.avatar,
    required this.role,
    required this.blocked,
    required this.subscribers,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';
  String get initials => name.trim().isEmpty ? 'U' : name.trim().substring(0, 1).toUpperCase();

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return AppUser(
      uid: d.id,
      name: m['name'] ?? 'User',
      email: m['email'] ?? '',
      avatar: m['avatar'] ?? '',
      role: m['role'] ?? 'user',
      blocked: (m['blocked'] ?? m['banned'] ?? false) == true,
      subscribers: (m['subscribers'] as num?)?.toInt() ?? 0,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}