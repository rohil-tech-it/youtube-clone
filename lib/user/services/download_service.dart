import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/video_model.dart';

class DownloadItem {
  final String id, title, videoUrl, path;
  final int bytes;
  final DateTime date;
  DownloadItem({
    required this.id,
    required this.title,
    required this.videoUrl,
    required this.path,
    required this.bytes,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'videoUrl': videoUrl,
    'path': path,
    'bytes': bytes,
    'date': date.millisecondsSinceEpoch,
  };

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    videoUrl: j['videoUrl'] as String? ?? '',
    path: j['path'] as String,
    bytes: (j['bytes'] as num?)?.toInt() ?? 0,
    date: DateTime.fromMillisecondsSinceEpoch((j['date'] as num?)?.toInt() ?? 0),
  );
}

class DownloadService extends ChangeNotifier {
  DownloadService._();
  static final DownloadService instance = DownloadService._();

  final List<DownloadItem> items = [];
  final Map<String, double> progress = {};
  bool _loaded = false;

  int get totalBytes => items.fold(0, (a, d) => a + d.bytes);
  bool isDownloaded(String id) => items.any((d) => d.id == id);

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/downloads');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> _index() async => File('${(await _dir()).path}/index.json');

  Future<void> load() async {
    if (_loaded || kIsWeb) return;
    _loaded = true;
    try {
      final f = await _index();
      if (await f.exists()) {
        final list = jsonDecode(await f.readAsString()) as List;
        items
          ..clear()
          ..addAll(
            list
                .map((e) => DownloadItem.fromJson(Map<String, dynamic>.from(e)))
                .where((d) => File(d.path).existsSync()),
          );
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _save() async {
    final f = await _index();
    await f.writeAsString(jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  Future<void> start(Video v) async {
    if (kIsWeb || isDownloaded(v.id) || progress.containsKey(v.id)) return;
    final safe = v.id.replaceAll(RegExp(r'[^\w-]'), '_');
    final path = '${(await _dir()).path}/$safe.mp4';
    progress[v.id] = 0;
    notifyListeners();
    try {
      await Dio().download(
        v.videoUrl,
        path,
        onReceiveProgress: (r, t) {
          if (t > 0) {
            progress[v.id] = r / t;
            notifyListeners();
          }
        },
      );
      items.insert(
        0,
        DownloadItem(
          id: v.id,
          title: v.title,
          videoUrl: v.videoUrl,
          path: path,
          bytes: await File(path).length(),
          date: DateTime.now(),
        ),
      );
      await _save();
    } catch (e) {
      try {
        await File(path).delete();
      } catch (_) {}
      rethrow;
    } finally {
      progress.remove(v.id);
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    final i = items.indexWhere((d) => d.id == id);
    if (i < 0) return;
    try {
      await File(items[i].path).delete();
    } catch (_) {}
    items.removeAt(i);
    await _save();
    notifyListeners();
  }

  Future<void> deleteAll() async {
    for (final d in List.of(items)) {
      try {
        await File(d.path).delete();
      } catch (_) {}
    }
    items.clear();
    await _save();
    notifyListeners();
  }
}