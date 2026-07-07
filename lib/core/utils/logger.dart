import 'package:firebase_crashlytics/firebase_crashlytics.dart';

/// Application logger utility for consistent logging and error tracking
class AppLogger {
  /// Log debug messages
  static void debug(String tag, String message) {
    _log('[DEBUG] $tag: $message');
  }

  /// Log info messages
  static void info(String tag, String message) {
    _log('[INFO] $tag: $message');
  }

  /// Log warning messages
  static void warning(String tag, String message) {
    _log('[WARNING] $tag: $message');
  }

  /// Log error messages with optional stack trace
  static void error(
    String tag,
    String message, {
    dynamic exception,
    StackTrace? stackTrace,
  }) {
    _log('[ERROR] $tag: $message');
    if (exception != null) {
      FirebaseCrashlytics.instance.recordError(exception, stackTrace);
    }
  }

  /// Log critical errors
  static void critical(
    String tag,
    String message, {
    required dynamic exception,
    required StackTrace stackTrace,
  }) {
    _log('[CRITICAL] $tag: $message');
    FirebaseCrashlytics.instance.recordError(exception, stackTrace);
  }

  /// Internal logging method
  static void _log(String message) {
    // In a real app, you could send this to a logging service
    // For now, just use debugPrint for development
    // ignore: avoid_print
    print(message);
  }
}

/// Tag constants for consistent logging
class LogTags {
  static const String auth = 'AUTH';
  static const String reports = 'REPORTS';
  static const String location = 'LOCATION';
  static const String storage = 'STORAGE';
  static const String firestore = 'FIRESTORE';
  static const String notifications = 'NOTIFICATIONS';
  static const String cache = 'CACHE';
  static const String hive = 'HIVE';
  static const String network = 'NETWORK';
  static const String connectivity = 'CONNECTIVITY';
  static const String maps = 'MAPS';
  static const String analytics = 'ANALYTICS';
  static const String bloc = 'BLOC';
}
