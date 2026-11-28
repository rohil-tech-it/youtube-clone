import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/format.dart';
import '../../data/video_model.dart';

/// Moderation states stored in `visibility` while a video is not live yet.
const String kVisibilityChecking = 'Checking';
const String kVisibilityReview = 'Review';
const String kVisibilityRejected = 'Rejected';

class VideoService {
  static final _db = FirebaseFirestore.instance;
  static CollectionReference<Map<String, dynamic>> get _videos =>
      _db.collection('videos');
  static String get uid => FirebaseAuth.instance.currentUser!.uid;
  static DocumentReference<Map<String, dynamic>> get _me =>
      _db.collection('users').doc(uid);

  /// Same as _me, but null when nobody is signed in (no crash).
  static DocumentReference<Map<String, dynamic>>? get _meOrNull {
    final u = FirebaseAuth.instance.currentUser;
    return u == null ? null : _db.collection('users').doc(u.uid);
  }

  static const _allowedExt = ['mp4', 'mov', 'webm', 'mkv', 'm4v'];
  static const _maxVideoBytes = 100 * 1024 * 1024; // Cloudinary Free plan limit

  static List<Video> _sorted(QuerySnapshot<Map<String, dynamic>> s) {
    final l = s.docs.map(Video.fromDoc).toList();
    l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return l;
  }

  // ---------- "Not interested" / blocked channels (cached per signed-in user) ----------
  static String? _prefsUid;
  static Set<String> _hidden = {};
  static Set<String> _blocked = {};

  static Future<void> _ensurePrefs() async {
    final u = FirebaseAuth.instance.currentUser?.uid;
    if (u == null || _prefsUid == u) return;
    try {
      final me = _db.collection('users').doc(u);
      final h = await me.collection('hidden_videos').get();
      final b = await me.collection('blocked_channels').get();
      _hidden = h.docs.map((d) => d.id).toSet();
      _blocked = b.docs.map((d) => d.id).toSet();
      _prefsUid = u;
    } catch (_) {
      // The feed must keep working even if these lists cannot be read
    }
  }

  static List<Video> _withoutHidden(List<Video> l) => l
      .where((v) => !_hidden.contains(v.id) && !_blocked.contains(v.channelId))
      .toList();

  // ---------- Streams ----------
  /// Newest 200 PUBLIC videos. Private and unlisted videos are not downloaded.
  /// Needs a composite index: visibility (asc) + createdAt (desc).
  static Stream<List<Video>> all() => _videos
      .where('visibility', isEqualTo: 'Public')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(Video.fromDoc).toList());

  static Stream<List<Video>> feed() => all().asyncMap((l) async {
        await _ensurePrefs();
        return _withoutHidden(l.where((v) => !v.isShort).toList());
      });

  static Stream<List<Video>> shorts() => all().asyncMap((l) async {
        await _ensurePrefs();
        return _withoutHidden(l.where((v) => v.isShort).toList());
      });

  static Stream<List<Video>> channel(String id, {bool includePrivate = false}) {
    Query<Map<String, dynamic>> q = _videos.where('channelId', isEqualTo: id);
    if (!includePrivate) q = q.where('visibility', isEqualTo: 'Public');
    return q.snapshots().map(_sorted);
  }

  static Stream<Video?> videoStream(String id) => _videos
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Video.fromDoc(d) : null);

  // ================== HISTORY ==================
  static Future<DocumentSnapshot<Map<String, dynamic>>?> _safeGet(
      String id) async {
    try {
      return await _videos.doc(id).get();
    } catch (_) {
      return null; // deleted, or a private video of someone else
    }
  }

  /// Private videos and videos that are not approved yet are only visible
  /// to their owner.
  static bool _canSee(Video v) =>
      const ['Public', 'Unlisted'].contains(v.visibility) ||
      v.channelId == FirebaseAuth.instance.currentUser?.uid;

  /// Videos in the order they were watched (newest first).
  static Stream<List<Video>> history() => _me
          .collection('history')
          .orderBy('at', descending: true)
          .limit(100)
          .snapshots()
          .asyncMap((snapshot) async {
        final ids = snapshot.docs.map((d) => d.id).toList();
        if (ids.isEmpty) return <Video>[];
        final docs = await Future.wait(ids.map(_safeGet));
        return [
          for (final d in docs)
            if (d != null && d.exists && _canSee(Video.fromDoc(d)))
              Video.fromDoc(d),
        ];
      });

  static Future<void> removeFromHistory(String videoId) async {
    await _me.collection('history').doc(videoId).delete();
  }

  static Future<void> clearHistory() async {
    final col = _me.collection('history');
    while (true) {
      final snap = await col.limit(450).get(); // a batch holds at most 500 writes
      if (snap.docs.isEmpty) break;
      final b = _db.batch();
      for (final d in snap.docs) {
        b.delete(d.reference);
      }
      await b.commit();
    }
  }

  // ---------- Views / history ----------
  /// History is updated on every open. The view counter goes up at most once
  /// per user per 30 minutes, and never for the channel owner.
  static Future<void> registerView(String id, {String? channelId}) async {
    final hist = _me.collection('history').doc(id);
    final prev = await hist.get();
    final countedAt = (prev.data()?['countedAt'] as Timestamp?)?.toDate();
    final recentlyCounted = countedAt != null &&
        DateTime.now().difference(countedAt) < const Duration(minutes: 30);
    final isOwner = channelId != null && channelId == uid;
    final count = !recentlyCounted && !isOwner;

    final b = _db.batch();
    b.set(
      hist,
      {
        'at': FieldValue.serverTimestamp(),
        if (count) 'countedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    if (count) b.update(_videos.doc(id), {'views': FieldValue.increment(1)});
    await b.commit();
  }

  // ---------- Marks: liked / saved / history ----------
  static Stream<List<String>> markedIds(String col) =>
      _me.collection(col).snapshots().map((s) {
        int t(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            (d.data()['at'] as Timestamp?)?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch;
        final d = s.docs.toList()..sort((a, b) => t(b).compareTo(t(a)));
        return d.map((e) => e.id).toList();
      });

  static Stream<bool> marked(String col, String vid) =>
      _me.collection(col).doc(vid).snapshots().map((d) => d.exists);

  static Future<void> toggleMark(String col, String vid, bool on) {
    final ref = _me.collection(col).doc(vid);
    return on ? ref.set({'at': FieldValue.serverTimestamp()}) : ref.delete();
  }

  // ---------- Likes ----------
  static Stream<bool> isLiked(String vid) => marked('liked', vid);

  /// The real state is read inside the transaction, so a double tap can never count twice.
  static Future<void> toggleLike(String vid, bool currentlyLiked) {
    final vref = _videos.doc(vid);
    final lref = vref.collection('likes').doc(uid);
    final uref = _me.collection('liked').doc(vid);

    return _db.runTransaction((tx) async {
      final liked = (await tx.get(lref)).exists;
      if (liked) {
        tx.delete(lref);
        tx.delete(uref);
        tx.update(vref, {'likes': FieldValue.increment(-1)});
      } else {
        tx.set(lref, {'at': FieldValue.serverTimestamp()});
        tx.set(uref, {'at': FieldValue.serverTimestamp()});
        tx.update(vref, {'likes': FieldValue.increment(1)});
      }
    });
  }

  // ---------- Subscriptions ----------
  static Stream<bool> isSubscribed(String channelId) => _me
      .collection('subscriptions')
      .doc(channelId)
      .snapshots()
      .map((d) => d.exists);

  static Stream<int> subscribers(String channelId) => _db
      .collection('users')
      .doc(channelId)
      .snapshots()
      .map((d) => (d.data()?['subscribers'] as num?)?.toInt() ?? 0);

  static Stream<List<Map<String, dynamic>>> subscriptions() => _me
      .collection('subscriptions')
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  static Future<void> toggleSubscribe({
    required String channelId,
    required String name,
    required String avatar,
    required bool on,
  }) async {
    if (channelId == uid) return; // you cannot subscribe to your own channel

    final sref = _me.collection('subscriptions').doc(channelId);
    final cref = _db.collection('users').doc(channelId);

    await _db.runTransaction((tx) async {
      final exists = (await tx.get(sref)).exists;
      if (on && !exists) {
        tx.set(sref, {
          'name': name,
          'avatar': avatar,
          'at': FieldValue.serverTimestamp(),
        });
        tx.set(cref, {'subscribers': FieldValue.increment(1)},
            SetOptions(merge: true));
      } else if (!on && exists) {
        tx.delete(sref);
        tx.set(cref, {'subscribers': FieldValue.increment(-1)},
            SetOptions(merge: true));
      }
    });
  }

  // ---------- Comments ----------
  static Stream<List<Map<String, dynamic>>> comments(String vid) =>
      _videos.doc(vid).collection('comments').snapshots().map((s) {
        int t(Map<String, dynamic> m) =>
            (m['at'] as Timestamp?)?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch;
        final l = s.docs.map((d) => {'id': d.id, ...d.data()}).toList();
        l.sort((a, b) => t(b).compareTo(t(a)));
        return l;
      });

  static Future<void> addComment(String vid, String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    if (t.length > 500) {
      throw Exception('Comments are limited to 500 characters.');
    }
    final u = FirebaseAuth.instance.currentUser!;
    final profile = (await _me.get()).data() ?? <String, dynamic>{};
    final name = (profile['name'] as String?) ??
        u.displayName ??
        u.email?.split('@').first ??
        'User';
    // Uploaded profile photo if there is one, otherwise the letter avatar
    final avatar = profile['customAvatar'] == true
        ? (profile['avatar'] as String? ?? avatarFor(name))
        : avatarFor(name);

    final b = _db.batch();
    b.set(_videos.doc(vid).collection('comments').doc(), {
      'uid': u.uid,
      'name': name,
      'avatar': avatar,
      'text': t,
      'at': FieldValue.serverTimestamp(),
    });
    b.update(_videos.doc(vid), {'commentsCount': FieldValue.increment(1)});
    await b.commit();
  }

  static Future<void> deleteComment(String vid, String cid) {
    final b = _db.batch();
    b.delete(_videos.doc(vid).collection('comments').doc(cid));
    b.update(_videos.doc(vid), {'commentsCount': FieldValue.increment(-1)});
    return b.commit();
  }

  // ---------- Upload (Cloudinary) ----------
  static const _cloudName = 'ba87etlk';
  static const _uploadPreset = 'minitube_upload'; // unsigned preset

  /// Set to true if some videos show a black screen in the browser
  /// (usually phone videos recorded as HEVC / H.265). Cloudinary then always
  /// delivers an H.264 MP4. Each such video uses a few transformation credits once.
  static const _forceH264 = false;

  static final Dio _dio = Dio(
    BaseOptions(connectTimeout: const Duration(seconds: 30)),
  );

  static Future<Map<String, dynamic>> _toCloudinary(
    String type, // 'video' or 'image'
    Uint8List bytes,
    String fileName, {
    void Function(int, int)? onSendProgress,
  }) async {
    try {
      final res = await _dio.post(
        'https://api.cloudinary.com/v1_1/$_cloudName/$type/upload',
        data: FormData.fromMap({
          'upload_preset': _uploadPreset,
          'file': MultipartFile.fromBytes(bytes, filename: _clean(fileName)),
        }),
        onSendProgress: onSendProgress,
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on DioException catch (e) {
      final d = e.response?.data;
      if (e.response == null) {
        throw Exception('Unable to upload. Check your internet connection.');
      }
      final msg = d is Map && d['error'] is Map ? d['error']['message'] : null;
      throw Exception(msg ?? 'Upload failed. Please try again.');
    }
  }

  static String _clean(String n) =>
      n.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  /// Builds a Cloudinary delivery URL with an optional transformation and extension.
  static String _deliver(String url, {String? transformation, required String ext}) {
    final dot = url.lastIndexOf('.');
    final base = dot > url.lastIndexOf('/') ? url.substring(0, dot) : url;
    final withTransform = transformation == null
        ? base
        : base.replaceFirst('/upload/', '/upload/$transformation/');
    return '$withTransform.$ext';
  }

  static Future<void> upload({
    required Uint8List video,
    required String videoName,
    Uint8List? thumb,
    String? thumbName,
    required String title,
    required String description,
    required String category,
    required String visibility,
    required bool isShort,
    required bool rightsConfirmed,
    bool ageRestricted = false, // uploader marked the video 18+
    required void Function(double) onProgress,
  }) async {
    if (!rightsConfirmed) {
      throw Exception(
        'Please confirm that you own this video or have permission to upload it.',
      );
    }
    final ext = videoName.contains('.')
        ? videoName.split('.').last.toLowerCase()
        : '';
    if (!_allowedExt.contains(ext)) {
      throw Exception(
        'Unsupported format. Please upload an MP4, MOV, WEBM or MKV file.',
      );
    }
    if (video.length > _maxVideoBytes) {
      throw Exception('This video is too large. The maximum size is 100 MB.');
    }

    final u = FirebaseAuth.instance.currentUser;
    if (u == null) {
      throw Exception('Your session has expired. Please sign in again.');
    }

    final profile = (await _me.get()).data() ?? <String, dynamic>{};
    if (profile['blocked'] == true || profile['banned'] == true) {
      throw Exception('Your account is blocked.');
    }

    // 1. Video file
    final res = await _toCloudinary(
      'video',
      video,
      videoName,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress(sent / total * .95);
      },
    );
    final url = res['secure_url'] as String;
    final publicId = res['public_id'] as String?;
    final format = ((res['format'] as String?) ?? ext).toLowerCase();

    // MOV / MKV do not play in browsers, so those are always delivered as MP4.
    final videoUrl = (!_forceH264 && (format == 'mp4' || format == 'webm'))
        ? url
        : _deliver(url,
            transformation: _forceH264 ? 'f_mp4,vc_h264,q_auto' : null,
            ext: 'mp4');

    // 2. Thumbnail: automatic first frame, replaced by the custom one if it uploads fine
    var thumbUrl = _deliver(url,
        transformation: 'so_0,w_640,c_limit,q_auto', ext: 'jpg');
    String? thumbPublicId;
    if (thumb != null) {
      try {
        final t = await _toCloudinary('image', thumb, thumbName ?? 'thumb.jpg');
        thumbUrl = t['secure_url'] as String;
        thumbPublicId = t['public_id'] as String?;
      } catch (_) {
        // keep the automatic thumbnail, the video itself is already uploaded
      }
    }

    final seconds = (res['duration'] as num?)?.round() ?? 0;
    final name = (profile['name'] as String?) ??
        u.email?.split('@').first ??
        'User';

    // 3. Firestore document + channel counter in one batch
    final ref = _videos.doc();
    final b = _db.batch();
    b.set(ref, {
      'title': title.trim(),
      'description': description.trim(),
      'videoUrl': videoUrl,
      'thumbUrl': thumbUrl,
      'publicId': publicId, // needed later to delete the file from Cloudinary
      if (thumbPublicId != null) 'thumbPublicId': thumbPublicId,
      'channelId': u.uid,
      'channelName': name,
      'channelAvatar': (profile['avatar'] as String?) ?? '',
      'category': category,
      // Hidden until the backend check passes. The backend then sets
      // visibility = requestedVisibility (approved), "Review" or "Rejected".
      'visibility': kVisibilityChecking,
      'requestedVisibility': visibility,
      'rightsConfirmed': true,
      'ageRestricted': ageRestricted,
      'isShort': isShort,
      'duration': seconds > 0 ? fmtDuration(Duration(seconds: seconds)) : '',
      'views': 0,
      'likes': 0,
      'dislikes': 0,
      'commentsCount': 0,
      'status': 'checking', // backend moderation worker picks this up
      'flagged': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    b.set(_me, {'videosCount': FieldValue.increment(1)}, SetOptions(merge: true));
    await b.commit();
    onProgress(1);
  }

  // ---------- Manage ----------
  /// Removes the video document with its likes and comments.
  /// The file stays in Cloudinary: deleting it needs a signed call from the backend
  /// (use the stored `publicId`).
  static Future<void> deleteVideo(Video v) async {
    if (v.channelId != uid) {
      throw Exception('Only the channel owner can delete this video.');
    }
    final ref = _videos.doc(v.id);

    for (final sub in ['likes', 'comments']) {
      final snap = await ref.collection(sub).limit(450).get();
      if (snap.docs.isEmpty) continue;
      final b = _db.batch();
      for (final d in snap.docs) {
        b.delete(d.reference);
      }
      await b.commit();
    }

    await ref.delete();
    await _me.set(
      {'videosCount': FieldValue.increment(-1)},
      SetOptions(merge: true),
    );
  }

  // 🚫 Not Interested (hide video)
  static Future<void> hideVideo(String videoId) async {
    final me = _meOrNull;
    if (me == null) return;
    await _ensurePrefs();
    await me
        .collection('hidden_videos')
        .doc(videoId)
        .set({'hiddenAt': FieldValue.serverTimestamp()});
    _hidden = {..._hidden, videoId};
  }

  static Future<void> unhideVideo(String videoId) async {
    final me = _meOrNull;
    if (me == null) return;
    await me.collection('hidden_videos').doc(videoId).delete();
    _hidden = _hidden.where((e) => e != videoId).toSet();
  }

  // 🚫 Don't recommend channel (block)
  static Future<void> blockChannel(String channelId) async {
    final me = _meOrNull;
    if (me == null) return;
    await _ensurePrefs();
    await me
        .collection('blocked_channels')
        .doc(channelId)
        .set({'blockedAt': FieldValue.serverTimestamp()});
    _blocked = {..._blocked, channelId};
  }

  static Future<void> unblockChannel(String channelId) async {
    final me = _meOrNull;
    if (me == null) return;
    await me.collection('blocked_channels').doc(channelId).delete();
    _blocked = _blocked.where((e) => e != channelId).toSet();
  }

  static Future<void> updateName(String name) async {
    final u = FirebaseAuth.instance.currentUser!;
    await u.updateDisplayName(name);
    await u.reload();

    // Keep the uploaded profile photo; only letter avatars follow the new name
    final profile = (await _me.get()).data() ?? <String, dynamic>{};
    final hasPhoto = profile['customAvatar'] == true;
    final avatar = hasPhoto ? (profile['avatar'] as String? ?? '') : avatarFor(name);

    await _me.set({
      'name': name,
      'avatar': avatar,
    }, SetOptions(merge: true));
    await _copyChannelInfo(u.uid, {'channelName': name, 'channelAvatar': avatar});
  }

  /// Channel name / avatar are copied onto every video, so refresh them (best effort)
  static Future<void> _copyChannelInfo(String uid, Map<String, dynamic> data) async {
    try {
      final mine =
          await _videos.where('channelId', isEqualTo: uid).limit(450).get();
      if (mine.docs.isEmpty) return;
      final b = _db.batch();
      for (final d in mine.docs) {
        b.update(d.reference, data);
      }
      await b.commit();
    } catch (_) {}
  }

  // ================== PROFILE PHOTO ==================
  static const _maxAvatarBytes = 5 * 1024 * 1024;

  /// Uploads a new profile photo and shows it everywhere (top bar, channel, videos).
  static Future<String> updateAvatar(
    Uint8List bytes,
    String fileName, {
    void Function(double)? onProgress,
  }) async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) throw Exception('Your session has expired. Please sign in again.');
    if (bytes.length > _maxAvatarBytes) {
      throw Exception('Photo must be smaller than 5 MB.');
    }

    final res = await _toCloudinary(
      'image',
      bytes,
      fileName,
      onSendProgress: (sent, total) {
        if (total > 0) onProgress?.call(sent / total * .9);
      },
    );
    final raw = res['secure_url'] as String;
    // Square 300x300, centred on the face, small file
    final url = raw.replaceFirst(
      '/upload/',
      '/upload/c_fill,g_face,w_300,h_300,q_auto,f_auto/',
    );

    await u.updatePhotoURL(url);
    await _me.set({
      'avatar': url,
      'customAvatar': true,
      'avatarPublicId': res['public_id'],
      'avatarUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _copyChannelInfo(u.uid, {'channelAvatar': url});
    onProgress?.call(1);
    return url;
  }

  /// Back to the letter avatar.
  static Future<void> removeAvatar() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    final profile = (await _me.get()).data() ?? <String, dynamic>{};
    final name = (profile['name'] as String?) ??
        u.displayName ??
        u.email?.split('@').first ??
        'User';
    final avatar = avatarFor(name);
    await u.updatePhotoURL(null);
    await _me.set({'avatar': avatar, 'customAvatar': false}, SetOptions(merge: true));
    await _copyChannelInfo(u.uid, {'channelAvatar': avatar});
  }

  // ================== PLAYLISTS ==================
  static CollectionReference<Map<String, dynamic>> get _playlists =>
      _me.collection('playlists');

  static Stream<List<Map<String, dynamic>>> playlists() => _playlists
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  static Stream<Map<String, dynamic>?> playlist(String id) => _playlists
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? {'id': d.id, ...d.data()!} : null);

  static String _playlistName(String name) {
    final n = name.trim();
    if (n.isEmpty) throw Exception('Please enter a playlist name.');
    if (n.length > 80) {
      throw Exception('Playlist names are limited to 80 characters.');
    }
    return n;
  }

  static Future<void> createPlaylist(String name) async {
    await _playlists.add({
      'name': _playlistName(name),
      'videoIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> renamePlaylist(String id, String name) async {
    await _playlists.doc(id).update({'name': _playlistName(name)});
  }

  static Future<void> deletePlaylist(String id) async {
    await _playlists.doc(id).delete();
  }

  static Future<void> addToPlaylist(String playlistId, String videoId) async {
    await _playlists.doc(playlistId).update({
      'videoIds': FieldValue.arrayUnion([videoId]),
    });
  }

  static Future<void> removeFromPlaylist(
      String playlistId, String videoId) async {
    await _playlists.doc(playlistId).update({
      'videoIds': FieldValue.arrayRemove([videoId]),
    });
  }
}