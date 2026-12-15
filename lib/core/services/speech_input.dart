import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../errors/app_failure.dart';

/// Turns Bangla speech into text with the phone's own speech service
/// (Google on most Android phones; it usually needs internet).
class SpeechInput {
  final _speech = SpeechToText();

  Future<void> start({
    required void Function(String text) onText,
    required void Function() onEnd,
    required void Function(String message) onError,
    Duration pause = const Duration(seconds: 3),
  }) async {
    final ready = await _speech.initialize(
        options: [SpeechToText.androidNoBluetooth]);
    if (!ready) {
      throw AppFailure(await _speech.hasPermission
          ? 'এই ফোনে কথা থেকে লেখার সুবিধা নেই। Google অ্যাপ চালু বা আপডেট করুন।'
          : 'মাইক্রোফোনের অনুমতি দিন (ফোনের সেটিংস → অ্যাপ → Bazaroo)।');
    }
    // initialize() keeps only its first callbacks, so set them every time.
    _speech.statusListener = (status) {
      if (status == SpeechToText.doneStatus) onEnd();
    };
    _speech.errorListener = (e) => onError(_message(e.errorMsg));
    await _speech.listen(
      onResult: (r) => onText(r.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'bn_BD',
        listenMode: ListenMode.dictation,
        cancelOnError: true,
        pauseFor: pause,
        listenFor: const Duration(minutes: 1),
      ),
    );
  }

  Future<void> stop() => _speech.stop();

  Future<void> cancel() async {
    _speech.statusListener = null;
    _speech.errorListener = null;
    await _speech.cancel();
  }

  static String _message(String code) => switch (code) {
        'error_no_match' ||
        'error_speech_timeout' =>
          'কথা শোনা যায়নি। আবার বলুন।',
        'error_network' ||
        'error_network_timeout' ||
        'error_server' ||
        'error_server_disconnected' =>
          'ইন্টারনেট সংযোগ পরীক্ষা করে আবার বলুন।',
        'error_permission' =>
          'মাইক্রোফোনের অনুমতি দিন (ফোনের সেটিংস → অ্যাপ → Bazaroo)।',
        'error_language_not_supported' ||
        'error_language_unavailable' =>
          'এই ফোনে বাংলা ভয়েস চালু নেই। Google অ্যাপ আপডেট করুন।',
        _ => 'কথা বোঝা যায়নি। আবার চেষ্টা করুন।',
      };
}

final speechInputProvider = Provider<SpeechInput>((ref) => SpeechInput());

/// "আমার টমেটো লাগবে।" → "টমেটো": drops words that only wrap the request,
/// because search needs every word to match.
String spokenQuery(String spoken) {
  const filler = {
    'আমি', 'আমার', 'আমাকে', 'একটা', 'একটু', 'কিছু', 'কিনতে', 'কিনব', 'কিনবো',
    'চাই', 'চাচ্ছি', 'লাগবে', 'দরকার', 'দেখাও', 'দেখান', 'খুঁজছি', 'খুঁজুন',
    'খোঁজ', 'দাম', 'কত', 'কোথায়', 'পাব', 'পাবো', 'পাওয়া', 'যাবে', 'আছে', 'কি',
  };
  final words = spoken
      .replaceAll(RegExp(r'[।?!,.]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final kept = words.where((w) => !filler.contains(w)).toList();
  return (kept.isEmpty ? words : kept).join(' ');
}
