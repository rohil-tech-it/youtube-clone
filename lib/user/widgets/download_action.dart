import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/video_model.dart';
import '../services/download_service.dart';

/// One place to start a download from anywhere (Home menu, Shorts, details).
/// Mobile: saves the video inside the app (see Downloads page).
/// Web: opens the video file in the browser so it can be saved.
Future<void> downloadVideo(BuildContext context, Video v) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String m) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(m), behavior: SnackBarBehavior.floating),
    );

  if (kIsWeb) {
    try {
      await launchUrl(Uri.parse(v.videoUrl), mode: LaunchMode.externalApplication);
    } catch (_) {
      say('Could not start download');
    }
    return;
  }

  final d = DownloadService.instance;
  await d.load();
  if (d.isDownloaded(v.id)) {
    say('Already downloaded. Find it in Downloads');
    return;
  }
  if (d.progress.containsKey(v.id)) {
    say('Download already in progress');
    return;
  }
  say('Download started');
  try {
    await d.start(v);
    say('Downloaded. Find it in Profile > Downloads');
  } catch (_) {
    say('Download failed. Please try again');
  }
}