import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../auth/services/auth_service.dart';
import '../../core/app_theme.dart';

class _Article {
  final String topic, question, answer;
  const _Article(this.topic, this.question, this.answer);
}

const _topics = <String, IconData>{
  'Watch videos': Icons.play_circle_outline_rounded,
  'Upload & channel': Icons.cloud_upload_outlined,
  'Account': Icons.manage_accounts_outlined,
  'Settings': Icons.tune_rounded,
  'Fix a problem': Icons.build_outlined,
};

// Pudhu help article venumna inga oru line serunga
const _articles = <_Article>[
  _Article('Watch videos', 'How do I search for a video?',
      'Type in the search box and press Enter. On the web you can also use the mic button for voice search.'),
  _Article('Watch videos', 'Where is my watch history?',
      'Open History from the left menu on the web, or from the You tab on mobile.'),
  _Article('Watch videos', 'Where are my liked and saved videos?',
      'Open Liked videos or Watch later from the left menu on the web, or from the You tab on mobile.'),
  _Article('Watch videos', 'How do I move between Shorts?',
      'Swipe up or down. With a keyboard, use the Up and Down arrow keys.'),
  _Article('Upload & channel', 'How do I create a channel?',
      'Open the account menu and choose Create a channel. Enter a name and handle, then confirm.'),
  _Article('Upload & channel', 'How do I upload a video?',
      'Click Create on the web, or tap the add button on mobile.'),
  _Article('Upload & channel', 'Why is my handle not accepted?',
      'A handle needs 3 to 30 letters, numbers, dots, underscores or hyphens, and must not be taken by another user.'),
  _Article('Account', 'How do I sign out?',
      'Open the account menu and choose Sign out.'),
  _Article('Account', 'How do I use another account?',
      'Choose Switch account in the account menu, then sign in with the other account.'),
  _Article('Account', 'I forgot my password',
      'Use the password reset option on the sign-in screen and check your email.'),
  _Article('Settings', 'How do I turn on dark theme?',
      'Open the account menu, choose Appearance, then Dark theme.'),
  _Article('Fix a problem', 'A video is not playing',
      'Check your internet connection, reload the page or restart the app, then try again.'),
  _Article('Fix a problem', 'I cannot sign in with Google',
      'Allow pop-ups for this site in your browser, then try again.'),
  _Article('Fix a problem', 'Voice search is not working',
      'Allow microphone access for this site or app, then try again.'),
];

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _topic;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_Article> get _results {
    final q = _query.trim().toLowerCase();
    return _articles.where((a) {
      if (_topic != null && a.topic != _topic) return false;
      return q.isEmpty || '${a.question} ${a.answer}'.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final searching = _query.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Help')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _hero(),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!searching) ...[
                      _heading('Browse help topics'),
                      _topicGrid(),
                    ],
                    _heading(searching
                        ? 'Search results (${results.length})'
                        : _topic ?? 'Popular articles'),
                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No articles found. Try other words.',
                            textAlign: TextAlign.center),
                      )
                    else
                      for (final a in results) _articleTile(a),
                    _heading('Still need help?'),
                    _feedbackCard(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      decoration: BoxDecoration(gradient: AppColors.gradient),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 36),
      child: Column(
        children: [
          const Text('How can we help you?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Material(
              color: context.card,
              elevation: 3,
              borderRadius: BorderRadius.circular(40),
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() {
                  _query = v;
                  _topic = null;
                }),
                decoration: InputDecoration(
                  hintText: 'Describe your issue',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            _search.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 28, 4, 12),
        child: Text(text,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      );

  Widget _topicGrid() {
    return LayoutBuilder(
      builder: (_, box) {
        // Mobile-la 2 column, web-la 3 column
        final columns = box.maxWidth >= 600 ? 3 : 2;
        final width = (box.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final t in _topics.entries)
              SizedBox(width: width, child: _topicCard(t.key, t.value)),
          ],
        );
      },
    );
  }

  Widget _topicCard(String title, IconData icon) {
    final selected = _topic == title;
    return Material(
      color: context.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: selected ? AppColors.accent : Theme.of(context).dividerColor,
            width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _topic = selected ? null : title),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
          child: Column(children: [
            Icon(icon, size: 30, color: AppColors.accent),
            const SizedBox(height: 10),
            Text(title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Widget _articleTile(_Article a) {
    return Padding(
      key: ValueKey(a.question),
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: context.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Theme.of(context).dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const Icon(Icons.article_outlined),
          title: Text(a.question, style: const TextStyle(fontSize: 14.5)),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(a.answer,
                style: TextStyle(color: context.muted, height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _feedbackCard() {
    return Material(
      color: context.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.feedback_outlined, color: AppColors.accent),
        title: const Text('Send feedback'),
        subtitle: const Text('Tell us about a problem or an idea'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          final sent = await showDialog<bool>(
            context: context,
            builder: (_) => const FeedbackDialog(),
          );
          if (sent == true && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Thanks for your feedback')),
            );
          }
        },
      ),
    );
  }
}

class FeedbackDialog extends StatefulWidget {
  const FeedbackDialog({super.key});

  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog> {
  final _text = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _text.text.trim();
    if (message.isEmpty) {
      setState(() => _error = 'Write something first');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await FirebaseFirestore.instance.collection('feedback').add({
        'uid': AuthService.user?.uid,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Feedback error: $e');
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'Could not send. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Send feedback'),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: _text,
          maxLines: 5,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Describe your feedback',
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Sending...' : 'Send'),
        ),
      ],
    );
  }
}