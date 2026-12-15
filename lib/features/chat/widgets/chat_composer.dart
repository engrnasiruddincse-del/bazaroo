import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/image_picker_service.dart';
import '../../../core/services/voice_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/chat.dart';
import '../chat_controller.dart';

String voiceTime(int seconds) => Bn.digits(
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}');

/// Text box with photo and voice. The mic turns into a send button once
/// something is typed.
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({super.key, required this.conversationId});
  final String conversationId;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {
  final _input = TextEditingController();

  bool _busy = false;
  bool _recording = false;
  final _clock = Stopwatch();
  Timer? _ticker;
  StreamSubscription<int>? _levelSub;
  final List<int> _levels = [];

  ChatController get _chat => ref.read(chatControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    // Leaving mid-recording drops it; the provider releases the microphone.
    _ticker?.cancel();
    _levelSub?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _error(Object e) {
    if (mounted) {
      showAppSnack(context, ErrorMapper.toBangla(e), kind: SnackKind.error);
    }
  }

  void _sendText() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _chat.send(widget.conversationId, text);
    _input.clear();
  }

  Future<void> _photo({required bool camera}) async {
    try {
      final path = await ImagePickerService().pickOne(camera: camera);
      if (path == null || !mounted) return;
      await _chat.send(widget.conversationId, '',
          type: MessageType.image, mediaPath: path);
    } catch (e) {
      _error(e);
    }
  }

  Future<void> _startVoice() async {
    if (_busy) return;
    _busy = true;
    final recorder = ref.read(voiceRecorderProvider);
    try {
      await ref.read(voicePlayerProvider.notifier).pause();
      await recorder.start();
      if (!mounted) return;
      _levels.clear();
      _clock
        ..reset()
        ..start();
      _levelSub = recorder.levels.listen((v) => _levels.add(v));
      _ticker = Timer.periodic(
          const Duration(milliseconds: 200), (_) => setState(() {}));
      setState(() => _recording = true);
    } catch (e) {
      _error(e is AppFailure
          ? e
          : AppFailure('ভয়েস রেকর্ড শুরু করা যায়নি', cause: e));
    } finally {
      _busy = false;
    }
  }

  Future<void> _endVoice({required bool send}) async {
    if (_busy) return;
    _busy = true;
    final recorder = ref.read(voiceRecorderProvider);
    _clock.stop();
    _ticker?.cancel();
    _levelSub?.cancel();
    final elapsed = _clock.elapsed;
    final tooShort = elapsed.inMilliseconds < 800;
    try {
      if (!send || tooShort) {
        await recorder.cancel();
        if (send && mounted) {
          showAppSnack(context, 'ভয়েসটি খুব ছোট, আবার বলুন');
        }
      } else {
        final path = await recorder.stop();
        if (path == null) throw const AppFailure('ভয়েস সংরক্ষণ করা যায়নি');
        if (mounted) {
          await _chat.send(widget.conversationId, '',
              type: MessageType.voice,
              mediaPath: path,
              seconds: (elapsed.inMilliseconds / 1000).round(),
              wave: summariseLevels(_levels));
        }
      }
    } catch (e) {
      _error(e);
    } finally {
      _busy = false;
      if (mounted) setState(() => _recording = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the recorder alive while this chat is open.
    ref.watch(voiceRecorderProvider);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 10, 8),
        child: _recording ? _recordingBar() : _inputBar(),
      ),
    );
  }

  Widget _inputBar() {
    final hasText = _input.text.trim().isNotEmpty;
    OutlineInputBorder border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(26),
        borderSide: BorderSide(color: c));
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        IconButton(
          tooltip: 'গ্যালারি থেকে ছবি',
          onPressed: () => _photo(camera: false),
          icon: const Icon(Icons.add_photo_alternate_outlined,
              color: AppColors.primary),
        ),
        Expanded(
          child: TextField(
            controller: _input,
            minLines: 1,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'মেসেজ লিখুন',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              border: border(AppColors.border),
              enabledBorder: border(AppColors.border),
              focusedBorder: border(AppColors.primary),
              suffixIcon: hasText
                  ? null
                  : IconButton(
                      tooltip: 'ক্যামেরা',
                      onPressed: () => _photo(camera: true),
                      icon: const Icon(Icons.photo_camera_outlined),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: hasText ? 'পাঠান' : 'ভয়েস রেকর্ড করুন',
          style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
          onPressed: hasText ? _sendText : _startVoice,
          icon: Icon(hasText ? Icons.send_rounded : Icons.mic_rounded),
        ),
      ],
    );
  }

  Widget _recordingBar() {
    final recent = _levels.length > 30
        ? _levels.sublist(_levels.length - 30)
        : _levels;
    return Row(
      children: [
        IconButton(
          tooltip: 'বাতিল করুন',
          onPressed: () => _endVoice(send: false),
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
        ),
        Expanded(
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              children: [
                const Icon(Icons.fiber_manual_record_rounded,
                    color: AppColors.error, size: 14),
                const SizedBox(width: 6),
                Text(voiceTime(_clock.elapsed.inSeconds),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(width: 10),
                Expanded(
                  child: WaveBars(
                      levels: [
                        ...List.filled(30 - recent.length, 0),
                        ...recent,
                      ],
                      progress: 1),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          tooltip: 'ভয়েস পাঠান',
          style: IconButton.styleFrom(fixedSize: const Size(48, 48)),
          onPressed: () => _endVoice(send: true),
          icon: const Icon(Icons.send_rounded),
        ),
      ],
    );
  }
}

/// Squeezes a recording's loudness samples into [bars] values.
List<int> summariseLevels(List<int> levels, {int bars = 28}) {
  if (levels.length <= bars) return List.of(levels);
  return [
    for (var i = 0; i < bars; i++)
      levels
          .sublist(i * levels.length ~/ bars, (i + 1) * levels.length ~/ bars)
          .reduce((a, b) => a > b ? a : b),
  ];
}

class WaveBars extends StatelessWidget {
  const WaveBars({super.key, required this.levels, required this.progress});
  final List<int> levels;

  /// 0–1: bars before this point use the strong colour.
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 28,
        child: CustomPaint(
            size: Size.infinite, painter: _WavePainter(levels, progress)),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.levels, this.progress);
  final List<int> levels;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final bars = levels.isEmpty ? List.filled(28, 0) : levels;
    final step = size.width / bars.length;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = (step * 0.55).clamp(1.5, 4);
    for (final (i, v) in bars.indexed) {
      final h = 3 + (size.height - 6) * v / 100;
      final x = step * (i + 0.5);
      paint.color = (i + 0.5) / bars.length <= progress
          ? AppColors.primary
          : AppColors.primary.withValues(alpha: 0.35);
      canvas.drawLine(Offset(x, (size.height - h) / 2),
          Offset(x, (size.height + h) / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
