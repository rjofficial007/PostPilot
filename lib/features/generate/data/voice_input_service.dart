import 'package:speech_to_text/speech_to_text.dart';

/// Speech-to-text for idea dictation. Wraps the platform plugin behind a
/// tiny interface so the UI never touches the SDK directly.
class VoiceInputService {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;

  bool get isListening => _speech.isListening;

  Future<bool> ensureInitialized() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize();
    return _initialized;
  }

  /// Starts listening; [onResult] receives partial + final transcripts.
  /// Returns false when the mic/speech is unavailable (permission denied,
  /// unsupported device).
  Future<bool> start({
    required String localeId,
    required void Function(String text, bool isFinal) onResult,
  }) async {
    if (!await ensureInitialized()) return false;
    if (_speech.isListening) return true;

    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        localeId: localeId,
        listenMode: ListenMode.dictation,
      ),
    );
    return true;
  }

  Future<void> stop() async {
    if (_speech.isListening) await _speech.stop();
  }

  Future<void> dispose() => _speech.cancel();
}
