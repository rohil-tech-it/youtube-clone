import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';
import '../../core/widgets/avatar_ring.dart';
import 'channel_profile.dart';

class ChannelInfo {
  final String name, handle;
  final String? photo; // base64
  const ChannelInfo({required this.name, required this.handle, this.photo});

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Channel illa na null varum.
  static Future<ChannelInfo?> load(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    final m = snap.data()?['channel'] as Map<String, dynamic>?;
    if (m == null) return null;
    return ChannelInfo(
      name: m['name'] as String,
      handle: m['handle'] as String,
      photo: m['photo'] as String?,
    );
  }

  /// Handle vera user eduthirundha HandleTaken throw aagum.
  Future<void> save(String uid) async {
    final handleRef = _db.collection('handles').doc(handle.toLowerCase());
    final userRef = _db.collection('users').doc(uid);

    await _db.runTransaction((tx) async {
      final taken = await tx.get(handleRef);
      if (taken.exists && taken.data()?['uid'] != uid) {
        throw HandleTaken();
      }
      tx.set(handleRef, {'uid': uid});
      tx.set(
        userRef,
        {
          'channel': {'name': name, 'handle': handle, 'photo': photo},
        },
        SetOptions(merge: true),
      );
    });
  }
}

class HandleTaken implements Exception {}

Future<ChannelInfo?> showCreateChannelDialog(BuildContext context, String uid) {
  return showDialog<ChannelInfo>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _CreateChannelDialog(uid: uid),
  );
}

class _CreateChannelDialog extends StatefulWidget {
  final String uid;
  const _CreateChannelDialog({required this.uid});

  @override
  State<_CreateChannelDialog> createState() => _CreateChannelDialogState();
}

class _CreateChannelDialogState extends State<_CreateChannelDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _handle;
  Uint8List? _photo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Login panna user details auto-va fill aagum
    final email = AuthService.user?.email ?? '';
    _name = TextEditingController(text: AuthService.name);
    _handle = TextEditingController(
      text: email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), ''),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 80,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) _message('Could not open the picture');
    }
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final info = ChannelInfo(
      name: _name.text.trim(),
      handle: _handle.text.trim(),
    );
    try {
      await info.save(widget.uid);
      // Name, photo-va ellaa idathulayum kaatta
      try {
        await ChannelProfile.update(name: info.name, photo: _photo);
      } catch (e) {
        debugPrint('Profile update error: $e');
      }
      if (mounted) Navigator.pop(context, info);
    } catch (e) {
      debugPrint('Create channel error: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      _message(e is HandleTaken
          ? 'That handle is already taken'
          : 'Could not create the channel. Try again.');
    }
  }

  InputDecoration _decoration(String label, {String? prefix}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("How you'll appear"),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                if (_photo != null)
                  CircleAvatar(radius: 56, backgroundImage: MemoryImage(_photo!))
                else
                  AvatarRing(url: AuthService.avatar, size: 112),
                TextButton(
                  onPressed: _pickPhoto,
                  child: const Text('Select picture',
                      style: TextStyle(color: AppColors.accent)),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: _decoration('Name'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter a name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _handle,
                  decoration: _decoration('Handle', prefix: '@'),
                  validator: (v) => RegExp(r'^[a-zA-Z0-9._-]{3,30}$')
                          .hasMatch((v ?? '').trim())
                      ? null
                      : 'Use 3-30 letters, numbers, . _ or -',
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _create,
          child: Text(_saving ? 'Creating...' : 'Create channel',
              style: const TextStyle(color: AppColors.accent)),
        ),
      ],
    );
  }
}