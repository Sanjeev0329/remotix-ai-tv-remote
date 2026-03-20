import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/voice_intent.dart';
import '../utils/logger.dart';

/// Which cloud AI provider to use.
enum AiProvider {
  openAi,
  gemini,
}

/// Configuration for the AI voice assistant.
///
/// Put your API key + model + endpoint here (or wire this from a settings
/// screen / secure storage in the future).
class AiVoiceConfig {
  const AiVoiceConfig({
    required this.enabled,
    this.provider = AiProvider.openAi,
    this.apiKey,
    this.model,
    this.baseUrl,
  });

  /// Whether AI voice is enabled at all.
  final bool enabled;

  /// Selected cloud provider.
  final AiProvider provider;

  /// API key for the provider.
  final String? apiKey;

  /// Model name, e.g. "gpt-4.1-mini" or "gemini-2.0-flash".
  final String? model;

  /// Optional custom base URL (for proxies / gateways).
  final String? baseUrl;

  bool get hasCredentials => enabled && apiKey != null && apiKey!.isNotEmpty;
}

/// AI Voice assistant: turns natural language into a [VoiceIntent] using
/// a cloud model (OpenAI / Gemini). If misconfigured or offline, callers
/// should gracefully fall back to the existing rule-based engine.
class AiVoiceService {
  AiVoiceService({
    required AiVoiceConfig config,
    http.Client? client,
  })  : _config = config,
        _client = client ?? http.Client();

  final AiVoiceConfig _config;
  final http.Client _client;

  Future<VoiceIntent?> analyze(String text) async {
    if (!_config.hasCredentials) return null;

    try {
      switch (_config.provider) {
        case AiProvider.openAi:
          return _analyzeWithOpenAi(text);
        case AiProvider.gemini:
          return _analyzeWithGemini(text);
      }
    } catch (e, st) {
      AppLogger.e('AI voice analyze failed', e, st);
      return null;
    }
  }

  Future<VoiceIntent?> _analyzeWithOpenAi(String text) async {
    final apiKey = _config.apiKey!;
    final model = _config.model ?? 'gpt-4.1-mini';
    final base = _config.baseUrl?.trim().isNotEmpty == true
        ? _config.baseUrl!.trim()
        : 'https://api.openai.com';

    final uri = Uri.parse('$base/v1/chat/completions');

    final body = jsonEncode({
      'model': model,
      'response_format': {'type': 'json_schema', 'json_schema': _intentSchema},
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a TV remote voice assistant. Convert the user speech into a single intent JSON object.',
        },
        {
          'role': 'user',
          'content': text,
        },
      ],
    });

    final resp = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: body,
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      AppLogger.e('OpenAI error: ${resp.statusCode} ${resp.body}');
      return null;
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final content = data['choices']?[0]?['message']?['content'];
    if (content is! String || content.isEmpty) return null;

    final json = jsonDecode(content);
    return _intentFromJson(json);
  }

  Future<VoiceIntent?> _analyzeWithGemini(String text) async {
    final apiKey = _config.apiKey!;
    final model = _config.model ?? 'gemini-2.0-flash';
    final base = _config.baseUrl?.trim().isNotEmpty == true
        ? _config.baseUrl!.trim()
        : 'https://generativelanguage.googleapis.com';

    final uri = Uri.parse(
        '$base/v1beta/models/$model:generateContent?key=$apiKey');

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {
              'text':
                  'You are a TV remote voice assistant. Convert the user speech into a SINGLE JSON object that matches this schema:\n$_intentSchema\nUser: $text',
            },
          ],
        },
      ],
    });

    final resp = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: body,
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      AppLogger.e('Gemini error: ${resp.statusCode} ${resp.body}');
      return null;
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final textPart = candidates[0]['content']?['parts']?[0]?['text'];
    if (textPart is! String || textPart.isEmpty) return null;

    final json = jsonDecode(textPart);
    return _intentFromJson(json);
  }

  VoiceIntent? _intentFromJson(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    final typeStr = (json['type'] as String?)?.toLowerCase();
    if (typeStr == null) return null;
    VoiceIntentType? type;
    switch (typeStr) {
      case 'navigation':
        type = VoiceIntentType.navigation;
        break;
      case 'volume':
        type = VoiceIntentType.volume;
        break;
      case 'mute':
        type = VoiceIntentType.mute;
        break;
      case 'applaunch':
      case 'app_launch':
        type = VoiceIntentType.appLaunch;
        break;
      case 'mediasearch':
      case 'media_search':
        type = VoiceIntentType.mediaSearch;
        break;
    }
    if (type == null) return null;

    return VoiceIntent(
      type: type,
      query: json['query'] as String?,
      appName: json['appName'] as String?,
      direction: json['direction'] as String?,
      volumeDelta: json['volumeDelta'] as int?,
    );
  }
}

/// JSON schema used with providers that support structured outputs.
const Map<String, dynamic> _intentSchema = {
  'name': 'VoiceIntent',
  'schema': {
    'type': 'object',
    'properties': {
      'type': {
        'type': 'string',
        'description':
            'One of: navigation, volume, mute, appLaunch, mediaSearch',
      },
      'query': {
        'type': 'string',
        'description':
            'For mediaSearch: the movie / show / song / video to search for.',
      },
      'appName': {
        'type': 'string',
        'description':
            'For appLaunch: app name like youtube, netflix, prime video.',
      },
      'direction': {
        'type': 'string',
        'description':
            'For navigation: home, back, up, down, left, right, menu, exit.',
      },
      'volumeDelta': {
        'type': 'integer',
        'description':
            'Optional intensity of volume change (e.g. 1 small, 3 big).',
      },
    },
    'required': ['type'],
  },
};

