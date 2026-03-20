import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/remote_service.dart';
import '../services/voice_command_service.dart';

/// ViewModel for voice recognition UI state.
class VoiceProvider with ChangeNotifier {
  VoiceProvider({
    required RemoteService remoteService,
    VoiceCommandService? voiceService,
  })  : _remote = remoteService,
        _voice = voiceService ?? VoiceCommandService() {
    _sub = _voice.recognizedTextStream.listen((text) {
      recognizedText = text;
      notifyListeners();
    });

    // Automatically react to speech engine status so that when the user
    // finishes speaking, we stop listening and execute the command without
    // requiring a second tap on the mic button.
    _statusSub = _voice.statusStream.listen((status) async {
      // Typical statuses: "listening", "notListening"
      if (status != 'listening' && isListening) {
        isListening = false;
        notifyListeners();

        if (recognizedText.trim().isNotEmpty) {
          final result = await _voice.handleVoiceCommand(
            recognizedText,
            _remote,
          );
          if (!result.handled) {
            lastError = result.error ?? 'Could not understand';
          }
          notifyListeners();
        }
      }
    });
  }

  final RemoteService _remote;
  final VoiceCommandService _voice;
  late final StreamSubscription<String> _sub;
  late final StreamSubscription<String> _statusSub;

  bool isListening = false;
  String recognizedText = '';
  String? lastError;

  Future<void> toggleListening() async {
    lastError = null;
    if (isListening) {
      // User explicitly stopped; just stop listening now.
      await _voice.stopListening();
      isListening = false;
      notifyListeners();
      return;
    }

    await _voice.startListening();
    isListening = true;
    notifyListeners();
  }

  @override
  void dispose() {
    try {
      _voice.dispose();
    } catch (_) {}
    _sub.cancel();
    _statusSub.cancel();
    super.dispose();
  }
}

