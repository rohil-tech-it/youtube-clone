import 'package:cloud_firestore/cloud_firestore.dart';

class AdminComment {
  final String id, videoId, uid, name, avatar, text;
  final DateTime at;
  final DocumentReference<Map<String, dynamic>> ref;

  const AdminComment({
    required this.id,
    required this.videoId,
    required this.uid,
    required this.name,
    required this.avatar,
    required this.text,
    required this.at,
    required this.ref,
  });

  factory AdminComment.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return AdminComment(
      id: d.id,
      videoId: d.reference.parent.parent?.id ?? '',
      uid: m['uid'] ?? '',
      name: m['name'] ?? 'User',
      avatar: m['avatar'] ?? '',
      text: m['text'] ?? '',
      at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ref: d.reference,
    );
  }
}
