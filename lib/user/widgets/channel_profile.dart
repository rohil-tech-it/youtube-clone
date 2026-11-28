import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Channel name / photo maathina ellaa idathulayum update pannum.
class ChannelProfile {
  static Future<String> _uploadPhoto(Uint8List bytes) async {
    final res = await Dio().post(
      'https://api.cloudinary.com/v1_1/ba87etlk/image/upload',
      data: FormData.fromMap({
        'upload_preset': 'minitube_upload',
        'file': MultipartFile.fromBytes(bytes, filename: 'avatar.jpg'),
      }),
    );
    // Square-a, face center-la crop pannum
    return (res.data['secure_url'] as String)
        .replaceFirst('/upload/', '/upload/c_fill,g_face,w_256,h_256/');
  }

  static Future<void> update({required String name, Uint8List? photo}) async {
    final user = FirebaseAuth.instance.currentUser!;
    final db = FirebaseFirestore.instance;
    final url = photo == null ? null : await _uploadPhoto(photo);

    await db.collection('users').doc(user.uid).set({
      'name': name,
      if (url != null) 'avatar': url,
      'channel': {'name': name},
    }, SetOptions(merge: true));

    await user.updateDisplayName(name);
    if (url != null) await user.updatePhotoURL(url);
    await user.reload();

    // Pazhaya videos-layum pudhu name / photo
    final mine = await db
        .collection('videos')
        .where('channelId', isEqualTo: user.uid)
        .limit(450)
        .get();
    if (mine.docs.isEmpty) return;
    final batch = db.batch();
    for (final d in mine.docs) {
      batch.update(d.reference, {
        'channelName': name,
        if (url != null) 'channelAvatar': url,
      });
    }
    await batch.commit();
  }
}