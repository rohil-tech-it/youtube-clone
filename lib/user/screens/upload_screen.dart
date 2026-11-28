// ignore_for_file: unnecessary_import

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../data/constants.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/states.dart';
import '../services/video_service.dart';

class UploadScreen extends StatefulWidget {
  final bool isShort;

  const UploadScreen({super.key, this.isShort = false});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  static const _maxMb = 100; // Cloudinary free plan limit

  final _title = TextEditingController();
  final _desc = TextEditingController();

  PlatformFile? _video;
  PlatformFile? _thumb;
  String _category = 'Coding';
  String _visibility = 'Public';
  bool _isShort = false;
  bool _uploading = false;
  double _progress = 0;

  // ✅ NEW: required by VideoService.upload()
  bool _rightsConfirmed = false;
  bool _ageRestricted = false;

  @override
  void initState() {
    super.initState();
    _isShort = widget.isShort;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    if (_uploading) return;
    debugPrint("🎥 Video picker triggered");

    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: true, // Required for web to read file bytes
      );

      if (r == null) {
        debugPrint("🎥 User cancelled the picker");
        return;
      }

      final f = r.files.single;
      if (f.bytes == null) {
        if (mounted)
          snack(context, 'Failed to read the video. Please try again.');
        return;
      }
      if (f.size > _maxMb * 1024 * 1024) {
        if (mounted) snack(context, 'Video must be smaller than $_maxMb MB');
        return;
      }
      setState(() => _video = f);
    } catch (e) {
      debugPrint("🎥 File picker error: $e");
      if (mounted) snack(context, 'File picker error: $e');
    }
  }

  Future<void> _pickThumb() async {
    if (_uploading) return;
    debugPrint("🖼️ Thumbnail picker triggered");

    try {
      final r = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (r == null) return;
      setState(() => _thumb = r.files.single);
    } catch (e) {
      debugPrint("🖼️ Thumbnail picker error: $e");
      if (mounted) snack(context, 'Thumbnail picker error: $e');
    }
  }

  Future<void> _upload() async {
    if (_uploading) return;

    if (_video?.bytes == null) {
      snack(context, 'Please select a video first');
      return;
    }
    if (_title.text.trim().isEmpty) {
      snack(context, 'Please enter a title');
      return;
    }

    // ✅ NEW check
    if (!_rightsConfirmed) {
      snack(context, 'Please confirm that you own the rights to this video');
      return;
    }

    setState(() {
      _uploading = true;
      _progress = 0;
    });

    try {
      await VideoService.upload(
        video: _video!.bytes!,
        videoName: _video!.name,
        thumb: _thumb?.bytes,
        thumbName: _thumb?.name,
        title: _title.text.trim(),
        description: _desc.text.trim(),
        category: _category,
        visibility: _visibility,
        isShort: _isShort,
        rightsConfirmed: _rightsConfirmed, // ✅ NEW
        ageRestricted: _ageRestricted, // ✅ NEW
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) {
        snack(
          context,
          'Uploaded 🎉 Checking your video. It will go live in a few minutes.',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _uploading = false);
        snack(
          context,
          e.toString().replaceFirst('Exception: ', 'Upload failed: '),
        );
      }
    }
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 18),
    child: Text(
      t,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
    ),
  );

  Widget _chip(String t, bool on, VoidCallback f) => InkWell(
    onTap: _uploading ? null : f,
    borderRadius: BorderRadius.circular(30),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        gradient: on ? AppColors.gradient : null,
        color: on ? null : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        t,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: on ? Colors.white : null,
        ),
      ),
    ),
  );

  Widget _picker({
    required IconData icon,
    required String title,
    required String sub,
    required double h,
    required VoidCallback onTap,
    Widget? preview,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: _uploading ? null : onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: h,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppColors.accent.withValues(alpha: .35),
            width: 1.5,
          ),
        ),
        child:
            preview ??
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: AppColors.gradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _uploading ? null : () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Web Limit
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
            children: [
              _picker(
                icon: Icons.video_library_rounded,
                title: 'Select video',
                sub: 'MP4, MOV, WEBM (max $_maxMb MB)',
                h: 170,
                onTap: _pickVideo,
                preview: _video == null
                    ? null
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green,
                              size: 46,
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Text(
                                _video!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${(_video!.size / (1024 * 1024)).toStringAsFixed(1)} MB  •  Tap to change',
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              _picker(
                icon: Icons.image_rounded,
                title: 'Add thumbnail',
                sub: 'JPG or PNG, 16:9',
                h: 120,
                onTap: _pickThumb,
                preview: _thumb?.bytes == null
                    ? null
                    : Image.memory(
                        _thumb!.bytes!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
              ),
              _label('Title'),
              TextField(
                controller: _title,
                enabled: !_uploading,
                decoration: const InputDecoration(
                  hintText: 'Give your video a catchy title',
                ),
              ),
              _label('Description'),
              TextField(
                controller: _desc,
                enabled: !_uploading,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tell viewers about your video',
                ),
              ),
              _label('Category'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories.skip(1))
                    _chip(
                      c,
                      _category == c,
                      () => setState(() => _category = c),
                    ),
                ],
              ),
              _label('Visibility'),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in const ['Public', 'Unlisted', 'Private'])
                    _chip(
                      e,
                      _visibility == e,
                      () => setState(() => _visibility = e),
                    ),
                ],
              ),
              const SizedBox(height: 18),

              // Upload as Short
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt_rounded, color: AppColors.accent),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Upload as Short',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Switch(
                      value: _isShort,
                      activeTrackColor: AppColors.accent,
                      onChanged: _uploading
                          ? null
                          : (v) => setState(() => _isShort = v),
                    ),
                  ],
                ),
              ),

              // ✅ NEW: Rights confirmation
              CheckboxListTile(
                value: _rightsConfirmed,
                onChanged: _uploading
                    ? null
                    : (v) => setState(() => _rightsConfirmed = v ?? false),
                title: const Text(
                  'I confirm that I own the rights to this video',
                  style: TextStyle(fontSize: 13),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),

              // ✅ NEW: Age restricted
              CheckboxListTile(
                value: _ageRestricted,
                onChanged: _uploading
                    ? null
                    : (v) => setState(() => _ageRestricted = v ?? false),
                title: const Text(
                  'Age restricted content (18+)',
                  style: TextStyle(fontSize: 13),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),

              const SizedBox(height: 18),
              if (_uploading) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 10,
                    color: AppColors.accent,
                    backgroundColor: Theme.of(context).cardColor,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    '${(_progress * 100).toStringAsFixed(0)}%  uploading...',
                    style: TextStyle(color: Theme.of(context).hintColor),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              GradientButton(
                label: 'Upload video',
                icon: Icons.cloud_upload_rounded,
                loading: _uploading,
                onTap: _upload,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
