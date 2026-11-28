import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// One channel the current user follows.
class ChannelSub {
  final String id, name, avatar;
  final DateTime at;
  const ChannelSub({required this.id, required this.name, required this.avatar, required this.at});

  factory ChannelSub.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return ChannelSub(
      id: d.id,
      name: m['name'] ?? '',
      avatar: m['avatar'] ?? '',
      // The timestamp is null for a moment right after subscribing (pending server time).
      at: (m['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

/// Subscribe / unsubscribe logic.
///
/// Firestore layout:
///   users/{myUid}/subscriptions/{channelId}   -> { name, avatar, at }   ("who I follow")
///   users/{channelId}.subscribers             -> number                 ("how many follow this channel")
///
/// A channel id is the uid of the user who owns the channel.
class SubscriptionService {
  static final _db = FirebaseFirestore.instance;

  static String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _mySubs(String uid) =>
      _db.collection('users').doc(uid).collection('subscriptions');

  /// True while the current user follows [channelId].
  static Stream<bool> isSubscribed(String channelId) {
    final uid = _uid;
    if (uid == null) return Stream.value(false);
    return _mySubs(uid).doc(channelId).snapshots().map((d) => d.exists);
  }

  /// Live subscriber counter of a channel.
  static Stream<int> subscriberCount(String channelId) => _db
      .collection('users')
      .doc(channelId)
      .snapshots()
      .map((d) => (d.data()?['subscribers'] as num?)?.toInt() ?? 0);

  /// Channels the current user follows, newest first.
  static Stream<List<ChannelSub>> mySubscriptions() {
    final uid = _uid;
    if (uid == null) return Stream.value(const <ChannelSub>[]);
    return _mySubs(uid).snapshots().map((s) {
      final list = s.docs.map(ChannelSub.fromDoc).toList();
      list.sort((a, b) => b.at.compareTo(a.at));
      return list;
    });
  }

  /// Subscribes if the user is not subscribed yet, otherwise unsubscribes.
  /// Returns true when the user is subscribed after the call.
  ///
  /// It runs as a transaction that looks at the real stored state, so a
  /// double tap or a slow network can never make the counter drift.
  static Future<bool> toggle({
    required String channelId,
    required String name,
    required String avatar,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Please sign in first');
    if (uid == channelId) throw StateError('You cannot subscribe to your own channel');

    final subRef = _mySubs(uid).doc(channelId);
    final channelRef = _db.collection('users').doc(channelId);

    return _db.runTransaction<bool>((tx) async {
      final subSnap = await tx.get(subRef);
      final channelSnap = await tx.get(channelRef);
      final count = (channelSnap.data()?['subscribers'] as num?)?.toInt() ?? 0;

      if (subSnap.exists) {
        tx.delete(subRef);
        if (channelSnap.exists) {
          tx.update(channelRef, {'subscribers': count > 0 ? count - 1 : 0});
        }
        return false;
      }

      tx.set(subRef, {'name': name, 'avatar': avatar, 'at': FieldValue.serverTimestamp()});
      if (channelSnap.exists) {
        tx.update(channelRef, {'subscribers': count + 1});
      }
      return true;
    });
  }
}
