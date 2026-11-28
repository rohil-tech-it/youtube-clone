import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../core/app_theme.dart';

/// Mic button. Pesinadhu text-a [onResult]-ku anuppum.
/// done == true -> pesi mudinjuduchu (appo search run pannalam).
class VoiceSearchButton extends StatefulWidget {
  final void Function(String text, bool done) onResult;
  const VoiceSearchButton({super.key, required this.onResult});

  @override
  State<VoiceSearchButton> createState() => _VoiceSearchButtonState();
}

class _VoiceSearchButtonState extends State<VoiceSearchButton> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _listening = false;

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  void _snack(String m) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(content: Text(m), behavior: SnackBarBehavior.floating),
  );

  Future<void> _toggle() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }

    final ok = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
      onError: (e) {
        if (mounted) setState(() => _listening = false);
        _snack('Microphone error: ${e.errorMsg}');
      },
    );

    if (!ok) {
      _snack('Microphone not available or permission denied.');
      return;
    }

    setState(() => _listening = true);
    _speech.listen(
      onResult: (r) => widget.onResult(r.recognizedWords, r.finalResult),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Material(
      color: _listening
          ? Colors.red.withValues(alpha: .12)
          : (dark
                ? Colors.white.withValues(alpha: .07)
                : Colors.grey.shade100),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _toggle,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
            size: 22,
            color: _listening
                ? Colors.red
                : (dark ? Colors.white : Colors.black87),
          ),
        ),
      ),
    );
  }
}