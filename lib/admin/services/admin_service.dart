import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/video_model.dart';
import '../../user/services/video_service.dart';
import '../models/admin_comment.dart';
import '../models/app_user.dart';

class AdminService {
  static final _db = FirebaseFirestore.instance;

  static String? get myUid => FirebaseAuth.instance.currentUser?.uid;

  /// users/{uid}.role == 'admin'
  static Stream<bool> isAdmin() {
    final uid = myUid;
    if (uid == null) return Stream.value(false);
    return _db.collection('users').doc(uid).snapshots().map((d) => d.data()?['role'] == 'admin');
  }

  /// users/{uid}.blocked == true
  static Stream<bool> isBlocked() {
    final uid = myUid;
    if (uid == null) return Stream.value(false);
    return _db.collection('users').doc(uid).snapshots().map((d) => d.data()?['blocked'] == true);
  }

  // ---------- Users ----------
  static Stream<List<AppUser>> users() => _db.collection('users').limit(500).snapshots().map((s) {
        final l = s.docs.map(AppUser.fromDoc).toList();
        l.sort((a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0));
        return l;
      });

  static Future<void> setBlocked(String uid, bool blocked) =>
      _db.collection('users').doc(uid).update({'blocked': blocked});

  static Future<void> setRole(String uid, String role) =>
      _db.collection('users').doc(uid).update({'role': role});

  /// Firestore profile + avatha user upload panna ella videos um delete.
  /// (Firebase Auth account client la delete panna mudiyaathu - Cloud Function venum)
  static Future<void> deleteUserData(String uid) async {
    final vids = await _db.collection('videos').where('channelId', isEqualTo: uid).get();
    for (final d in vids.docs) {
      await VideoService.deleteVideo(Video.fromDoc(d));
    }
    await _db.collection('users').doc(uid).delete();
  }

  // ---------- Videos ----------
  static Stream<List<Video>> videos() => VideoService.all();

  static Future<void> updateVideo(String id, Map<String, dynamic> data) =>
      _db.collection('videos').doc(id).update(data);

  static Future<void> deleteVideo(Video v) => VideoService.deleteVideo(v);

  // ---------- Comments ----------
  static Stream<List<AdminComment>> comments() => _db.collectionGroup('comments').limit(200).snapshots().map((s) {
        final l = s.docs.map(AdminComment.fromDoc).toList();
        l.sort((a, b) => b.at.compareTo(a.at));
        return l;
      });

  static Future<void> deleteComment(AdminComment c) => c.ref.delete();

  static Future<int> commentCount() async {
    final snap = await _db.collectionGroup('comments').count().get();
    return snap.count ?? 0;
  }
}
