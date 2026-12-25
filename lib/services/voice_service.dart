import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../l10n/app_strings.dart';

/// Reads text aloud with the phone's built-in text-to-speech engine.
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final FlutterTts _tts = FlutterTts();
  final ValueNotifier<bool> speaking = ValueNotifier(false);
  bool _ready = false;

  Future<void> _setup() async {
    if (_ready) return;
    _tts.setStartHandler(() => speaking.value = true);
    _tts.setCompletionHandler(() => speaking.value = false);
    _tts.setCancelHandler(() => speaking.value = false);
    _tts.setErrorHandler((dynamic message) => speaking.value = false);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    _ready = true;
  }

  /// Speaks [text]. Returns false if the phone has no voice for the language
  /// (common for Urdu: the user can install it in Google Text-to-speech).
  Future<bool> speak(String text, AppLanguage lang) async {
    await _setup();
    final candidates =
        lang == AppLanguage.ur ? ['ur-PK', 'ur-IN', 'ur'] : ['en-US', 'en-GB'];

    String? chosen;
    for (final code in candidates) {
      final ok = await _tts.isLanguageAvailable(code);
      if (ok == true) {
        chosen = code;
        break;
      }
    }
    if (chosen == null) return false;

    await _tts.stop();
    await _tts.setLanguage(chosen);
    await _tts.speak(text);
    return true;
  }

  Future<void> stop() async {
    await _tts.stop();
    speaking.value = false;
  }
}
