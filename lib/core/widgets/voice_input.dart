import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../errors/app_failure.dart';
import '../services/speech_input.dart';
import '../theme/app_colors.dart';

/// Mic button that listens, writes down what was said and hands it over.
class VoiceInputButton extends StatelessWidget {
  const VoiceInputButton({
    super.key,
    required this.onText,
    this.dictation = false,
    this.tooltip = 'বলে খুঁজুন',
  });

  final ValueChanged<String> onText;

  /// Long text: lets the speaker continue and check before using it.
  /// Otherwise the result is used as soon as they stop talking.
  final bool dictation;
  final String tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        icon: const Icon(Icons.mic_rounded, color: AppColors.primary),
        onPressed: () async {
          final text = await showVoiceInput(context, dictation: dictation);
          if (text != null && text.isNotEmpty && context.mounted) onText(text);
        },
      );
}

/// [hint] shows an example and allows a slightly longer pause mid-sentence.
Future<String?> showVoiceInput(BuildContext context,
    {bool dictation = false, String? hint}) {
  FocusScope.of(context).unfocus();
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => _VoiceSheet(dictation: dictation, hint: hint),
  );
}

/// Adds dictated [text] to the end of what is already typed.
void appendSpoken(TextEditingController controller, String text) {
  final old = controller.text.trimRight();
  final joined = old.isEmpty ? text : '$old $text';
  controller.value = TextEditingValue(
      text: joined, selection: TextSelection.collapsed(offset: joined.length));
}

class _VoiceSheet extends ConsumerStatefulWidget {
  const _VoiceSheet({required this.dictation, this.hint});
  final bool dictation;
  final String? hint;

  @override
  ConsumerState<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends ConsumerState<_VoiceSheet> {
  late final SpeechInput _speech = ref.read(speechInputProvider);

  String _done = ''; // from earlier turns
  String _live = ''; // from this turn
  String? _error;
  bool _listening = false;
  bool _closed = false;

  String get _text =>
      [_done, _live].where((s) => s.trim().isNotEmpty).join(' ').trim();

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _closed = true;
    _speech.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    _done = _text;
    _live = '';
    _error = null;
    _listening = true;
    try {
      await _speech.start(
        pause: Duration(seconds: widget.dictation
                ? 5
                : widget.hint != null
                    ? 3
                    : 2),
        onText: (t) => _update(() => _live = t),
        onEnd: _ended,
        onError: (m) {
          if (_text.isNotEmpty) return _ended();
          _update(() {
            _listening = false;
            _error = m;
          });
        },
      );
      // Closed while the permission question was open.
      if (_closed) await _speech.cancel();
    } catch (e) {
      _update(() {
        _listening = false;
        _error = e is AppFailure ? e.message : 'কথা শোনা শুরু করা যায়নি।';
      });
    }
  }

  void _update(VoidCallback change) {
    if (!_closed && mounted) setState(change);
  }

  void _ended() {
    if (_closed || !_listening) return;
    _update(() => _listening = false);
    if (_text.isEmpty) {
      _update(() => _error ??= 'কথা শোনা যায়নি। আবার বলুন।');
    } else if (!widget.dictation) {
      _use();
    }
  }

  void _use() {
    if (_closed) return;
    _closed = true;
    Navigator.pop(context, _text);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final text = _text;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          children: [
            Text(_listening ? 'শুনছি, বাংলায় বলুন' : 'মাইকে চাপ দিয়ে বলুন',
                style: t.titleLarge),
            const SizedBox(height: 14),
            Text(
              _error ??
                  (text.isEmpty
                      ? widget.hint ??
                          (widget.dictation
                              ? 'যা লিখতে চান বলুন, লেখা হয়ে আসবে'
                              : 'যেমন: "টমেটো", "এসি মেরামত"')
                      : text),
              textAlign: TextAlign.center,
              style: t.bodyLarge?.copyWith(
                  fontSize: text.isEmpty ? 16 : 20,
                  color: _error != null
                      ? AppColors.error
                      : text.isEmpty
                          ? AppColors.textMuted
                          : AppColors.text),
            ),
            const SizedBox(height: 20),
            IconButton.filled(
              tooltip: _listening ? 'থামান' : 'আবার বলুন',
              iconSize: 38,
              style: IconButton.styleFrom(
                fixedSize: const Size(84, 84),
                backgroundColor:
                    _listening ? AppColors.error : AppColors.primary,
              ),
              onPressed:
                  _listening ? _speech.stop : () => setState(() { _start(); }),
              icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
            ),
            if (_listening)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: SizedBox(width: 120, child: LinearProgressIndicator()),
              ),
            if (widget.dictation && text.isNotEmpty) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _use, child: const Text('লেখাটি বসান')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
