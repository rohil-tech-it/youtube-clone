import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide user settings, saved on the device with shared_preferences.
///
/// Read them from anywhere, for example in the video player:
///   if (SettingsService.instance.autoplay) { ... }
class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const qualityOptions = ['Auto', '1080p', '720p', '480p', '360p'];

  static const _kAutoplay = 'settings_autoplay';
  static const _kDataSaver = 'settings_data_saver';
  static const _kQuality = 'settings_quality';
  static const _kPush = 'settings_push';
  static const _kComments = 'settings_comment_alerts';
  static const _kSubs = 'settings_subscription_alerts';

  bool _loaded = false;

  bool autoplay = true;
  bool dataSaver = false;
  String quality = 'Auto';
  bool pushNotifications = true;
  bool commentAlerts = true;
  bool subscriptionAlerts = true;

  /// Safe to call many times; it only reads from disk once.
  Future<void> load() async {
    if (_loaded) return;
    try {
      final p = await SharedPreferences.getInstance();
      autoplay = p.getBool(_kAutoplay) ?? true;
      dataSaver = p.getBool(_kDataSaver) ?? false;
      quality = p.getString(_kQuality) ?? 'Auto';
      pushNotifications = p.getBool(_kPush) ?? true;
      commentAlerts = p.getBool(_kComments) ?? true;
      subscriptionAlerts = p.getBool(_kSubs) ?? true;
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save(String key, Object value) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (value is bool) {
        await p.setBool(key, value);
      } else if (value is String) {
        await p.setString(key, value);
      }
    } catch (_) {}
  }

  void setAutoplay(bool v) {
    autoplay = v;
    notifyListeners();
    _save(_kAutoplay, v);
  }

  void setDataSaver(bool v) {
    dataSaver = v;
    notifyListeners();
    _save(_kDataSaver, v);
  }

  void setQuality(String v) {
    quality = v;
    notifyListeners();
    _save(_kQuality, v);
  }

  void setPush(bool v) {
    pushNotifications = v;
    notifyListeners();
    _save(_kPush, v);
  }

  void setCommentAlerts(bool v) {
    commentAlerts = v;
    notifyListeners();
    _save(_kComments, v);
  }

  void setSubscriptionAlerts(bool v) {
    subscriptionAlerts = v;
    notifyListeners();
    _save(_kSubs, v);
  }
}
