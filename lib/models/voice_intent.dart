/// High-level intent understood from a spoken phrase.
///
/// This is designed so that a local rules engine or a cloud AI model
/// (OpenAI / Gemini, etc.) can both map natural language into the same
/// structure. The rest of the app only needs to deal with intents, not
/// raw text.
enum VoiceIntentType {
  navigation,
  volume,
  mute,
  appLaunch,
  mediaSearch,
}

class VoiceIntent {
  const VoiceIntent({
    required this.type,
    this.query,
    this.appName,
    this.direction,
    this.volumeDelta,
  });

  final VoiceIntentType type;

  /// For media search, e.g. "arijit singh songs".
  final String? query;

  /// For app launch, e.g. "youtube", "netflix".
  final String? appName;

  /// For navigation like "go back", "go home" etc.
  final String? direction;

  /// For "increase the volume a lot" (future use).
  final int? volumeDelta;
}

