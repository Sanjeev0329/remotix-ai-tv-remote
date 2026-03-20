import 'dart:developer' as developer;

/// Simple logging utility for debug and error messages.
class AppLogger {
  AppLogger._();

  static const String _tag = 'SamsungRemote';

  static void d(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(message, name: _tag, error: error, stackTrace: stackTrace);
  }

  static void e(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      'ERROR: $message',
      name: _tag,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
