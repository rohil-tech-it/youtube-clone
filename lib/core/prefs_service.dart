import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PrefsService extends ChangeNotifier {
  PrefsService._();
  static final PrefsService instance = PrefsService._();

  static const Map<String, dynamic> _defaults = {
    'downloadQuality': 'Standard (480p)',
    'breakReminder': false,
    'breakEvery': 30,
    'bedtimeReminder': false,
    'bedtime': '22:00',
    'emailNotifications': true,
    'restrictedMode': false,
    'pauseWatchHistory': false,
    'pauseSearchHistory': false,
    'privateSubs': false,
    'privateLikes': false,
    'captions': false,
    'playbackSpeed': '1x',
    'loopVideos': false,
  };

  final Map<String, dynamic> _v = {};

  DocumentReference<Map<String, dynamic>>? get _ref {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid);
  }

  Future<void> load() async {
    _v.clear();
    final ref = _ref;
    if (ref != null) {
      try {
        final s = await ref.get();
        final m = s.data()?['prefs'];
        if (m is Map) _v.addAll(Map<String, dynamic>.from(m));
      } catch (_) {}
    }
    notifyListeners();
  }

  T get<T>(String key) => (_v[key] ?? _defaults[key]) as T;

  Future<void> set(String key, dynamic value) async {
    _v[key] = value;
    notifyListeners();
    try {
      await _ref?.set({
        'prefs': {key: value},
      }, SetOptions(merge: true));
    } catch (_) {}
  }
}