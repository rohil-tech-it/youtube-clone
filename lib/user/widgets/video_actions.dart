import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/app_theme.dart';
import '../../data/video_model.dart';
import '../services/video_service.dart';
import '../services/queue_service.dart'; 
class VideoActions {
  // ---------------- SHARE MENU ----------------
  static void showShareMenu(BuildContext context, Video video) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Share',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.link_rounded),
                  ),
                  title: const Text(
                    'Copy link',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: video.videoUrl),
                    );
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Link copied'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                const SizedBox(height: 12),
                // 🔥 REAL LOGOS (Image.asset use panni)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _shareAppIcon('assets/icons/whatsapp.png', 'WhatsApp'),
                    _shareAppIcon('assets/icons/facebook.png', 'Facebook'),
                    _shareAppIcon('assets/icons/twitter.png', 'X'),
                    _shareAppIcon('assets/icons/email.png', 'Email'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- SAVE TO PLAYLIST MENU ----------------
  static void showSaveToPlaylist(BuildContext context, Video video) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Save to playlist',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded),
                  title: const Text('Create new playlist'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    // Unga create playlist logic inga varum
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Create playlist feature coming soon'),
                      ),
                    );
                  },
                ),
                const Divider(),
                // Neenga already iruka playlists-a inga kaatunga
                // (Ippo simple-a oru dummy list kudukiren)
                ListTile(
                  leading: const Icon(Icons.playlist_play_rounded),
                  title: const Text('Watch Later'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    // Code to add to Watch Later
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------- REPORT DIALOG ----------------
  static void showReportDialog(BuildContext context, Video video) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Report video'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Sexual content'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _submitReport(context, video.id, 'Sexual content');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Violent or repulsive content'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _submitReport(
                    context,
                    video.id,
                    'Violent or repulsive content',
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hateful or abusive content'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _submitReport(
                    context,
                    video.id,
                    'Hateful or abusive content',
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Harmful or dangerous acts'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _submitReport(context, video.id, 'Harmful or dangerous acts');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Spam or misleading'),
                onTap: () {
                  Navigator.pop(dialogContext);
                  _submitReport(context, video.id, 'Spam or misleading');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  // Helper function to handle report submission
  static Future<void> _submitReport(
    BuildContext context,
    String videoId,
    String reason,
  ) async {
    try {
      // Inga unga backend/Firestore ku report-a anuppa logic varum.
      // Ippo simple-a oru snackbar kaatuvom.

      // Example:
      // await FirebaseFirestore.instance.collection('reports').add({
      //   'videoId': videoId,
      //   'reason': reason,
      //   'reportedBy': FirebaseAuth.instance.currentUser?.uid,
      //   'reportedAt': FieldValue.serverTimestamp(),
      // });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted. Thank you.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not submit report: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ---------------- QUEUE MENU ----------------
  static void showQueueMenu(BuildContext context, Video video) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.playlist_play_rounded),
              title: const Text('Play next in queue'),
              onTap: () {
                // 🔥 CORRECT FUNCTION: playNext()
                QueueService.instance.playNext(video);
                Navigator.pop(sheetContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Added to play next'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded),
              title: const Text('Play last in queue'),
              onTap: () {
                // 🔥 CORRECT FUNCTION: add()
                QueueService.instance.add(video);
                Navigator.pop(sheetContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Added to queue'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- HELPER: Image Icon ----------------
  static Widget _shareAppIcon(String imagePath, String label) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: ClipOval(
            child: Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                // Image illa na default icon kaatum (error avoid panna)
                return const Icon(Icons.share, color: Colors.grey);
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
