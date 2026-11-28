import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/widgets/states.dart';
import '../services/video_service.dart';

/// Signed-in user's profile document (live).
Stream<Map<String, dynamic>> _myProfile() {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return Stream.value(const {});
  return FirebaseFirestore.instance
      .collection('users')
      .doc(u.uid)
      .snapshots()
      .map((d) => d.data() ?? const {});
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'U';
  if (parts.length == 1) {
    return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// Photo if the user uploaded one, otherwise initials on the navy -> purple gradient
/// (no more pink letter avatar).
class AvatarCircle extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double size;
  const AvatarCircle({super.key, this.photoUrl, required this.name, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final letters = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: AppColors.gradient,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(name),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * .38,
        ),
      ),
    );

    final url = photoUrl ?? '';
    if (url.isEmpty) return letters;

    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => letters,
        loadingBuilder: (_, child, p) => p == null ? child : letters,
      ),
    );
  }
}

/// The signed-in user's avatar. Use it in the top bar instead of the "AB" circle:
///   const MyAvatar(size: 36)
/// It updates by itself as soon as a new photo is uploaded.
class MyAvatar extends StatefulWidget {
  final double size;
  final VoidCallback? onTap;
  const MyAvatar({super.key, this.size = 36, this.onTap});

  @override
  State<MyAvatar> createState() => _MyAvatarState();
}

class _MyAvatarState extends State<MyAvatar> {
  // Created once, so rebuilds do not restart the Firestore listener (no flicker)
  late final Stream<Map<String, dynamic>> _profile = _myProfile();

  @override
  Widget build(BuildContext context) {
    final u = FirebaseAuth.instance.currentUser;
    return StreamBuilder<Map<String, dynamic>>(
      stream: _profile,
      builder: (context, snap) {
        final p = snap.data ?? const {};
        final name = (p['name'] as String?) ??
            u?.displayName ??
            u?.email?.split('@').first ??
            'User';
        final photo = p['customAvatar'] == true ? p['avatar'] as String? : u?.photoURL;
        final circle = AvatarCircle(photoUrl: photo, name: name, size: widget.size);
        if (widget.onTap == null) return circle;
        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(onTap: widget.onTap, child: circle),
        );
      },
    );
  }
}

/// Big avatar with a camera button: upload / change / remove the profile photo.
/// Put it at the top of the Profile ("You") screen:
///   const ProfilePhotoEditor()
class ProfilePhotoEditor extends StatefulWidget {
  final double size;
  const ProfilePhotoEditor({super.key, this.size = 110});

  @override
  State<ProfilePhotoEditor> createState() => _ProfilePhotoEditorState();
}

class _ProfilePhotoEditorState extends State<ProfilePhotoEditor> {
  late final Stream<Map<String, dynamic>> _profile = _myProfile();
  bool _busy = false;
  double _progress = 0;

  Future<void> _pickAndUpload() async {
    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // web needs the bytes
      );
      final f = r?.files.single;
      if (f == null) return;
      if (f.bytes == null) {
        if (mounted) snack(context, 'Could not read the photo. Please try again.');
        return;
      }
      setState(() {
        _busy = true;
        _progress = 0;
      });
      await VideoService.updateAvatar(
        f.bytes!,
        f.name,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) snack(context, 'Profile photo updated');
    } catch (e) {
      if (mounted) snack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await VideoService.removeAvatar();
      if (mounted) snack(context, 'Profile photo removed');
    } catch (e) {
      if (mounted) snack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _menu(bool hasPhoto) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.photo_camera_rounded, color: ctx.brand),
              title: Text(hasPhoto ? 'Change photo' : 'Upload photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUpload();
              },
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text('Remove photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _remove();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = FirebaseAuth.instance.currentUser;
    final size = widget.size;

    return StreamBuilder<Map<String, dynamic>>(
      stream: _profile,
      builder: (context, snap) {
        final p = snap.data ?? const {};
        final hasPhoto = p['customAvatar'] == true;
        final name = (p['name'] as String?) ??
            u?.displayName ??
            u?.email?.split('@').first ??
            'User';

        return MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: _busy ? null : () => _menu(hasPhoto),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                children: [
                  AvatarCircle(
                    photoUrl: hasPhoto ? p['avatar'] as String? : null,
                    name: name,
                    size: size,
                  ),
                  if (_busy)
                    Container(
                      width: size,
                      height: size,
                      decoration: const BoxDecoration(
                        color: Colors.black45,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: CircularProgressIndicator(
                        value: _progress > 0 && _progress < 1 ? _progress : null,
                        color: Colors.white,
                        strokeWidth: 3,
                      ),
                    ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: size * .32,
                      height: size * .32,
                      decoration: BoxDecoration(
                        color: context.brand,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.bg, width: 3),
                      ),
                      child: Icon(
                        Icons.photo_camera_rounded,
                        color: Colors.white,
                        size: size * .16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}