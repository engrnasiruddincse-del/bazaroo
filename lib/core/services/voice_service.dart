import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../errors/app_failure.dart';

/// Records voice messages into app storage.
class VoiceRecorder {
  AudioRecorder? _recorder;

  /// Asks for the microphone the first time, then starts recording.
  Future<void> start() async {
    final recorder = _recorder ??= AudioRecorder();
    if (!await recorder.hasPermission()) {
      throw const AppFailure(
          'ভয়েস পাঠাতে মাইক্রোফোনের অনুমতি দিন (ফোনের সেটিংস → অ্যাপ → Bazaroo)।');
    }
    final dir =
        Directory('${(await getApplicationDocumentsDirectory()).path}/voice');
    await dir.create(recursive: true);
    await recorder.start(
      const RecordConfig(
          encoder: AudioEncoder.aacLc, bitRate: 64000, numChannels: 1),
      path: '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.m4a',
    );
  }

  /// Loudness from 0 to 100, several times a second while recording.
  Stream<int> get levels =>
      (_recorder?.onAmplitudeChanged(const Duration(milliseconds: 120)) ??
              const Stream<Amplitude>.empty())
          .map((a) => a.current.isFinite
              ? ((a.current + 45) / 45 * 100).clamp(0, 100).round()
              : 0);

  /// Finishes and returns the file path.
  Future<String?> stop() async => _recorder?.stop();

  /// Stops and deletes the recording.
  Future<void> cancel() async => _recorder?.cancel();

  Future<void> dispose() async => _recorder?.dispose();
}

final voiceRecorderProvider = Provider.autoDispose<VoiceRecorder>((ref) {
  final r = VoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});

class VoicePlayback {
  const VoicePlayback(
      {this.path = '', this.playing = false, this.position = Duration.zero});
  final String path;
  final bool playing;
  final Duration position;
}

/// Plays one voice message at a time. Stops when the chat is closed.
class VoicePlayer extends Notifier<VoicePlayback> {
  AudioPlayer? _player;

  @override
  VoicePlayback build() {
    ref.onDispose(() => _player?.dispose());
    return const VoicePlayback();
  }

  AudioPlayer _create() {
    final p = AudioPlayer();
    p.onPositionChanged.listen((pos) {
      if (ref.mounted && state.playing) {
        state = VoicePlayback(path: state.path, playing: true, position: pos);
      }
    });
    p.onPlayerComplete.listen((_) {
      if (ref.mounted) state = const VoicePlayback();
    });
    return p;
  }

  Future<void> toggle(String path) async {
    if (state.path == path && state.playing) return pause();
    if (!File(path).existsSync()) {
      throw const AppFailure('ভয়েস ফাইলটি পাওয়া যাচ্ছে না');
    }
    final player = _player ??= _create();
    if (state.path == path) {
      state = VoicePlayback(
          path: path, playing: true, position: state.position);
      await player.resume();
    } else {
      state = VoicePlayback(path: path, playing: true);
      try {
        await player.play(DeviceFileSource(path));
      } catch (e) {
        if (ref.mounted) state = const VoicePlayback();
        throw AppFailure('ভয়েস চালানো যায়নি', cause: e);
      }
    }
  }

  Future<void> pause() async {
    if (!state.playing) return;
    state = VoicePlayback(path: state.path, position: state.position);
    await _player?.pause();
  }
}

final voicePlayerProvider =
    NotifierProvider.autoDispose<VoicePlayer, VoicePlayback>(VoicePlayer.new);
