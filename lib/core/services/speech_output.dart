import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../errors/app_failure.dart';

/// Reads Bangla aloud with the phone's own text-to-speech voice.
class SpeechOutput {
  FlutterTts? _tts;

  /// With [interrupt] false the text waits for what is being read now.
  Future<void> speak(String text, {bool interrupt = true}) async {
    final tts = _tts ?? await _create();
    if (interrupt) await tts.stop();
    await tts.speak(text);
  }

  Future<FlutterTts> _create() async {
    final tts = FlutterTts();
    for (final lang in const ['bn-BD', 'bn-IN']) {
      if (await tts.isLanguageAvailable(lang) == true) {
        await tts.setLanguage(lang);
        await tts.setSpeechRate(0.45);
        await tts.setQueueMode(1);
        return _tts = tts;
      }
    }
    throw const AppFailure(
        'এই ফোনে বাংলা পড়ে শোনানোর ভয়েস নেই। Play Store থেকে "Speech Services by Google" আপডেট করুন।');
  }

  Future<void> stop() async => _tts?.stop();
}

final speechOutputProvider = Provider<SpeechOutput>((ref) => SpeechOutput());
