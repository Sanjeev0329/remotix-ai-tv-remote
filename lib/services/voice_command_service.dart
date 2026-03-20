import 'dart:async';
import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../models/remote_command.dart';
import '../models/voice_intent.dart';
import '../services/ai_voice_service.dart';
import '../services/remote_service.dart';
import '../utils/logger.dart';

/// Result of recognizing a voice command.
class VoiceCommandResult {
  const VoiceCommandResult({
    required this.recognizedText,
    required this.handled,
    this.error,
  });

  final String recognizedText;
  final bool handled;
  final String? error;
}

/// Voice control: microphone -> speech-to-text -> intent -> TV actions.
class VoiceCommandService {
  VoiceCommandService({
    stt.SpeechToText? speechToText,
    AiVoiceService? aiVoiceService,
    AiVoiceConfig? aiConfig,
  })  : _speech = speechToText ?? stt.SpeechToText(),
        _ai = aiVoiceService ??
            AiVoiceService(
              config: aiConfig ??
                  const AiVoiceConfig(
                    enabled: false,
                  ),
            );

  final stt.SpeechToText _speech;
  final AiVoiceService _ai;

  final _recognizedController = StreamController<String>.broadcast();
  Stream<String> get recognizedTextStream => _recognizedController.stream;

  // Expose raw status from speech_to_text so the UI can auto-stop.
  final _statusController = StreamController<String>.broadcast();
  Stream<String> get statusStream => _statusController.stream;

  bool get isListening => _speech.isListening;

  Future<bool> initialize() async {
    return _speech.initialize(
      onError: (e) => _recognizedController.add('Speech error: ${e.errorMsg}'),
      onStatus: (status) => _statusController.add(status),
    );
  }

  Future<void> startListening() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      _recognizedController.add('Microphone permission denied');
      return;
    }
    if (Platform.isIOS) {
      final speech = await Permission.speech.request();
      if (!speech.isGranted) {
        _recognizedController.add('Speech recognition permission denied');
        return;
      }
    }

    final ok = await initialize();
    if (!ok) {
      _recognizedController.add('Speech recognition unavailable');
      return;
    }

    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.confirmation,
      ),
      onResult: (result) async {
        if (result.recognizedWords.isNotEmpty) {
          _recognizedController.add(result.recognizedWords);
        }
        // When engine marks result as final, stop listening so the UI
        // can execute the command automatically.
        if (result.finalResult) {
          await _speech.stop();
        }
      },
    );
  }

  Future<void> stopListening() async {
    await _speech.stop();
  }

  /// Detect intent from the spoken command and trigger the correct TV command.
  Future<VoiceCommandResult> handleVoiceCommand(String text, RemoteService remote) async {
    final lowerText = text.toLowerCase().trim();
    AppLogger.d('Voice Command: $lowerText');

    // 1. Volume commands
    if (lowerText.contains('volume up')) {
      remote.sendCommand(RemoteCommand.volumeUp);
      return VoiceCommandResult(recognizedText: text, handled: true);
    } else if (lowerText.contains('volume down')) {
      remote.sendCommand(RemoteCommand.volumeDown);
      return VoiceCommandResult(recognizedText: text, handled: true);
    } else if (lowerText.contains('mute')) {
      remote.sendCommand(RemoteCommand.mute);
      return VoiceCommandResult(recognizedText: text, handled: true);
    } 
    
    // 2. Navigation commands
    else if (lowerText.contains('home') || lowerText.contains('go home')) {
      remote.sendCommand(RemoteCommand.home);
      return VoiceCommandResult(recognizedText: text, handled: true);
    } 
    
    // 3. YouTube / App commands
    else if (lowerText.contains('open youtube')) {
      await remote.launchApp('111299001912'); // YouTube Tizen ID
      return VoiceCommandResult(recognizedText: text, handled: true);
    } else if (lowerText.contains('play') && lowerText.contains('song')) {
      // Example: "play believer song"
      final query = lowerText.replaceFirst('play', '').trim();
      await _youtubeSearch(remote, query);
      return VoiceCommandResult(recognizedText: text, handled: true);
    } else if (lowerText.contains('search')) {
      // Example: "search avengers trailer"
      final query = lowerText.replaceFirst('search', '').trim();
      await _youtubeSearch(remote, query);
      return VoiceCommandResult(recognizedText: text, handled: true);
    }

    // Fallback to the more advanced (existing) handler if the simple ones don't match
    return handleRecognizedText(text, remote: remote);
  }

  Future<VoiceCommandResult> handleRecognizedText(
    String text, {
    required RemoteService remote,
  }) async {
    final normalized = _normalize(text);
    if (normalized.isEmpty) {
      return const VoiceCommandResult(recognizedText: '', handled: false);
    }

    try {
      // -------- AI intent (if configured) --------
      final aiIntent = await _ai.analyze(text);
      if (aiIntent != null) {
        final handled = await _handleAiIntent(aiIntent, remote);
        if (handled) {
          return VoiceCommandResult(recognizedText: text, handled: true);
        }
      }

      // -------- Basic navigation intents --------
      if (_containsAny(normalized, const ['go back', 'back', 'previous'])) {
        remote.sendCommand(RemoteCommand.back);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }

      if (_containsAny(normalized, const ['home', 'go home', 'main menu'])) {
        remote.sendCommand(RemoteCommand.home);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }

      if (_containsAny(normalized, const ['mute', 'silence'])) {
        remote.sendCommand(RemoteCommand.mute);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }

      // -------- Volume intents (simple NLP) --------
      final mentionsVolume = _containsAny(normalized, const ['volume', 'vol', 'sound']);
      final upWords = _containsAny(normalized, const [
        'up',
        'increase',
        'raise',
        'louder',
        'turn up',
        'boost',
      ]);
      final downWords = _containsAny(normalized, const [
        'down',
        'decrease',
        'lower',
        'quieter',
        'turn down',
        'reduce',
      ]);

      if (mentionsVolume && upWords && !downWords) {
        remote.sendCommand(RemoteCommand.volumeUp);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }
      if (mentionsVolume && downWords && !upWords) {
        remote.sendCommand(RemoteCommand.volumeDown);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }

      // Short commands
      if (normalized == 'volume up' || normalized == 'vol up') {
        remote.sendCommand(RemoteCommand.volumeUp);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }
      if (normalized == 'volume down' || normalized == 'vol down') {
        remote.sendCommand(RemoteCommand.volumeDown);
        return VoiceCommandResult(recognizedText: text, handled: true);
      }

      // -------- App open intents --------
      // Examples:
      // - "open netflix"
      // - "launch youtube"
      // - "start netflix"
      final openVerb = _containsAny(normalized, const ['open', 'launch', 'start']);
      if (openVerb) {
        final app = _extractAppName(normalized);
        final appId = _appIdForName(app);
        if (appId != null) {
          await remote.launchApp(appId);
          return VoiceCommandResult(recognizedText: text, handled: true);
        }
        if (app == 'youtube') {
          await _openYouTube(remote);
          return VoiceCommandResult(recognizedText: text, handled: true);
        }
      }

      // -------- Search / play intents (YouTube default) --------
      // - "play arijit singh songs" -> YouTube search query "arijit singh songs"
      // - "search avengers trailer" -> YouTube search query "avengers trailer"
      if (normalized.startsWith('play ')) {
        final query = normalized.replaceFirst('play', '').trim();
        if (query.isNotEmpty) {
          await _youtubeSearch(remote, query);
          return VoiceCommandResult(recognizedText: text, handled: true);
        }
      }

      if (normalized.startsWith('search ')) {
        final query = normalized.replaceFirst('search', '').trim();
        if (query.isNotEmpty) {
          await _youtubeSearch(remote, query);
          return VoiceCommandResult(recognizedText: text, handled: true);
        }
      }
    } catch (e) {
      return VoiceCommandResult(
        recognizedText: text,
        handled: false,
        error: e.toString(),
      );
    }

    return VoiceCommandResult(
      recognizedText: text,
      handled: false,
      error: 'Unknown command',
    );
  }

  String _normalize(String input) {
    // Lowercase, remove extra punctuation, collapse whitespace.
    final lower = input.toLowerCase();
    final cleaned = lower.replaceAll(RegExp(r'[^a-z0-9\\s]'), ' ');
    return cleaned.replaceAll(RegExp(r'\\s+'), ' ').trim();
  }

  bool _containsAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(k)) return true;
    }
    return false;
  }

  String _extractAppName(String normalized) {
    // Basic extraction for "open <app>" / "launch <app>" / "start <app>"
    final words = normalized.split(' ');
    if (words.isEmpty) return '';
    final i = words.indexWhere((w) => w == 'open' || w == 'launch' || w == 'start');
    if (i == -1 || i + 1 >= words.length) return '';
    final app = words.sublist(i + 1).join(' ').trim();
    // Common apps are single token. If user says "open netflix app", strip trailing filler.
    return app
        .replaceAll('app', '')
        .replaceAll('please', '')
        .trim()
        .split(' ')
        .first;
  }

  String? _appIdForName(String appName) {
    switch (appName) {
      case 'netflix':
        // Common Samsung Tizen Netflix app id.
        return '11101200001';
      case 'youtube':
        return '111299001912';
      default:
        return null;
    }
  }

  Future<void> _openYouTube(RemoteService remote) async {
    // YouTube Tizen app ID commonly used on Samsung TVs.
    // If this doesn't work on a specific model, we can add a settings screen to configure app IDs.
    const youtubeAppId = '111299001912';
    await remote.launchApp(youtubeAppId);
    await Future.delayed(const Duration(seconds: 2));
  }

  Future<void> _youtubeSearch(RemoteService remote, String query) async {
    await _openYouTube(remote);

    // Heuristic navigation to move focus to the YouTube search field.
    // This sequence may vary slightly by model but works on most:
    // - Go up to the top navigation bar
    // - Move left towards the search icon
    for (int i = 0; i < 3; i++) {
      remote.sendCommand(RemoteCommand.up);
      await Future.delayed(const Duration(milliseconds: 250));
    }
    for (int i = 0; i < 4; i++) {
      remote.sendCommand(RemoteCommand.left);
      await Future.delayed(const Duration(milliseconds: 250));
    }
    // Press enter to open the search box (and on-screen keyboard).
    remote.sendCommand(RemoteCommand.enter);
    await Future.delayed(const Duration(seconds: 2));

    // Type the query into the search field and then submit it.
    remote.sendText(query);
    await Future.delayed(const Duration(seconds: 1));
    remote.sendCommand(RemoteCommand.enter);
  }

  Future<bool> _handleAiIntent(
    VoiceIntent intent,
    RemoteService remote,
  ) async {
    switch (intent.type) {
      case VoiceIntentType.navigation:
        final dir = (intent.direction ?? '').toLowerCase();
        if (dir == 'home') {
          remote.sendCommand(RemoteCommand.home);
          return true;
        }
        if (dir == 'back') {
          remote.sendCommand(RemoteCommand.back);
          return true;
        }
        if (dir == 'up') {
          remote.sendCommand(RemoteCommand.up);
          return true;
        }
        if (dir == 'down') {
          remote.sendCommand(RemoteCommand.down);
          return true;
        }
        if (dir == 'left') {
          remote.sendCommand(RemoteCommand.left);
          return true;
        }
        if (dir == 'right') {
          remote.sendCommand(RemoteCommand.right);
          return true;
        }
        return false;

      case VoiceIntentType.volume:
        final delta = intent.volumeDelta ?? 1;
        if (delta >= 0) {
          for (int i = 0; i < delta; i++) {
            remote.sendCommand(RemoteCommand.volumeUp);
          }
        } else {
          for (int i = 0; i < -delta; i++) {
            remote.sendCommand(RemoteCommand.volumeDown);
          }
        }
        return true;

      case VoiceIntentType.mute:
        remote.sendCommand(RemoteCommand.mute);
        return true;

      case VoiceIntentType.appLaunch:
        final appName = (intent.appName ?? '').toLowerCase();
        final appId = _appIdForName(appName);
        if (appId != null) {
          await remote.launchApp(appId);
          return true;
        }
        if (appName == 'youtube') {
          await _openYouTube(remote);
          return true;
        }
        return false;

      case VoiceIntentType.mediaSearch:
        final q = intent.query ?? '';
        if (q.isEmpty) return false;
        await _youtubeSearch(remote, q);
        return true;
    }
  }

  void dispose() {
    _speech.cancel();
    _recognizedController.close();
    _statusController.close();
  }
}

