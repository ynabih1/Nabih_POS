import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceInputService {
  final SpeechToText _speech = SpeechToText();

  bool _initialized = false;
  bool _isListening = false;
  bool _sessionProcessed = false;
  bool _sessionCancelled = false;
  String _latestTranscript = '';
  String _resolvedLocaleId = 'ar_EG';

  void Function(String transcript)? _onTranscript;
  void Function(String finalTranscript)? _onFinalResult;
  void Function(String message)? _onError;
  void Function(double level)? _onSoundLevel;
  void Function()? _onStopped;

  bool get isListening => _isListening;

  Future<bool> _ensurePermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) return true;
    final requested = await Permission.microphone.request();
    return requested.isGranted;
  }

  Future<bool> _ensureInitialized() async {
    if (_initialized) return true;

    final available = await _speech.initialize(
      onStatus: _handleStatus,
      onError: _handleError,
    );
    if (!available) return false;

    try {
      final locales = await _speech.locales();
      LocaleName? egyptian;
      LocaleName? anyArabic;
      for (final loc in locales) {
        final id = loc.localeId.toLowerCase().replaceAll('-', '_');
        if (id == 'ar_eg' || id.startsWith('ar_eg')) {
          egyptian = loc;
          break;
        }
        if (anyArabic == null && (id == 'ar' || id.startsWith('ar_'))) {
          anyArabic = loc;
        }
      }
      _resolvedLocaleId =
          egyptian?.localeId ?? anyArabic?.localeId ?? 'ar_EG';
    } catch (_) {
      _resolvedLocaleId = 'ar_EG';
    }

    _initialized = true;
    return true;
  }

  Future<bool> startListening({
    required void Function(String transcript) onTranscript,
    required void Function(String finalTranscript) onFinalResult,
    required void Function(String message) onError,
    required void Function() onStopped,
    void Function(double level)? onSoundLevel,
  }) async {
    if (_isListening) {
      await confirm();
      return false;
    }

    final granted = await _ensurePermission();
    if (!granted) {
      onError('يرجى السماح بصلاحية الميكروفون للمتابعة');
      return false;
    }

    final ready = await _ensureInitialized();
    if (!ready) {
      onError('خدمة التعرف الصوتي غير متاحة على هذا الجهاز');
      return false;
    }

    _onTranscript = onTranscript;
    _onFinalResult = onFinalResult;
    _onError = onError;
    _onStopped = onStopped;
    _onSoundLevel = onSoundLevel;

    _latestTranscript = '';
    _sessionProcessed = false;
    _sessionCancelled = false;
    _isListening = true;

    try {
      await _speech.listen(
        onResult: _handleResult,
        onSoundLevelChange: (double level) {
          _onSoundLevel?.call(level);
        },
        listenOptions: SpeechListenOptions(
          localeId: _resolvedLocaleId,
          listenFor: const Duration(seconds: 25),
          pauseFor: const Duration(seconds: 3),
          listenMode: ListenMode.confirmation,
          partialResults: true,
          cancelOnError: false,
        ),
      );
      return true;
    } catch (_) {
      _isListening = false;
      _sessionProcessed = true;
      onError('تعذر تشغيل الميكروفون');
      onStopped();
      return false;
    }
  }

  void _handleResult(SpeechRecognitionResult result) {
    if (_sessionCancelled) return;
    final words = result.recognizedWords.trim();
    if (words.isNotEmpty) {
      _latestTranscript = words;
      _onTranscript?.call(_latestTranscript);
    }
    if (result.finalResult) {
      _finalizeSession();
    }
  }

  void _handleStatus(String status) {
    if (status == 'listening') {
      _isListening = true;
      return;
    }
    if (status == 'notListening' || status == 'done') {
      if (_isListening) {
        _finalizeSession();
      }
    }
  }

  void _handleError(SpeechRecognitionError error) {
    final msg = error.errorMsg.toLowerCase();
    if (msg.contains('permission')) {
      _isListening = false;
      if (!_sessionProcessed && !_sessionCancelled) {
        _sessionProcessed = true;
        _onError?.call('يرجى السماح بصلاحية الميكروفون للمتابعة');
        _onStopped?.call();
      }
      return;
    }
    if (_isListening) {
      _finalizeSession();
    }
  }

  void _finalizeSession() {
    if (_sessionProcessed) return;
    _sessionProcessed = true;
    _isListening = false;

    final transcript = _latestTranscript.trim();
    final cancelled = _sessionCancelled;
    final onFinal = _onFinalResult;
    final onStop = _onStopped;

    _latestTranscript = '';
    onStop?.call();

    if (!cancelled) {
      onFinal?.call(transcript);
    }
  }

  Future<void> confirm() async {
    _sessionCancelled = false;
    final snapshot = _latestTranscript.trim();
    try {
      await _speech.stop();
    } catch (_) {
      // نتجاهل أخطاء الإيقاف غير الحرجة
    }
    if (!_sessionProcessed) {
      _latestTranscript = snapshot;
      _finalizeSession();
    }
  }

  Future<void> cancel() async {
    _sessionCancelled = true;
    _sessionProcessed = true;
    _isListening = false;
    _latestTranscript = '';
    final onStop = _onStopped;
    try {
      await _speech.cancel();
    } catch (_) {
      // نتجاهل أخطاء الإلغاء غير الحرجة
    }
    onStop?.call();
  }

  Future<void> dispose() async {
    _sessionCancelled = true;
    _sessionProcessed = true;
    _isListening = false;
    try {
      await _speech.cancel();
    } catch (_) {
      // تجاهل
    }
  }
}
