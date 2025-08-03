import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

class TtsService {
  static final FlutterTts _tts = FlutterTts();
  static bool _isSpeaking = false;

  static Future<void> _configureTts() async {
    await _tts.setLanguage("es-MX");
    await _tts.setPitch(1.0);
    await _tts.setSpeechRate(0.5);
    await _tts.awaitSpeakCompletion(true);

    _tts.setStartHandler(() {
      _isSpeaking = true;
    });

    _tts.setCompletionHandler(() {
      _isSpeaking = false;
    });

    _tts.setErrorHandler((msg) {
      _isSpeaking = false;
      debugPrint("TTS error: $msg");
    });
  }

  static Future<void> speak(String text) async {
    await _configureTts();
    await _tts.speak(text);
  }

  static bool get isSpeaking => _isSpeaking;

  static Future<void> stop() async {
    try {
      _isSpeaking = false;
      await _tts.stop();
    } catch (e) {
      debugPrint("TTS stop error: $e");
    }
  }
}
