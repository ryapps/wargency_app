import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:wargency_app/core/utils/logger.dart';


/// Firebase initialization and configuration service
class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();

  factory FirebaseService() {
    return _instance;
  }

  FirebaseService._internal();

  bool _isInitialized = false;

  /// Check if Firebase is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize Firebase for the current platform and environment
  Future<void> initialize() async {
    if (_isInitialized) {
      AppLogger.warning(LogTags.firestore, 'Firebase already initialized');
      return;
    }

    try {
      AppLogger.info(LogTags.firestore, 'Initializing Firebase...');

      await Firebase.initializeApp();

      // Initialize Crashlytics
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      
      // Pass any uncaught errors from the Flutter framework to Crashlytics
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterError;
      
      // For async errors, use PlatformDispatcher
      if (kDebugMode) {
        // Disable Crashlytics collection in debug mode
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(false);
      }

      // Initialize Analytics
      FirebaseAnalytics.instance.logAppOpen();

      _isInitialized = true;
      AppLogger.info(LogTags.firestore, 'Firebase initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.firestore,
        'Failed to initialize Firebase',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Log a custom event to Firebase Analytics
  static Future<void> logEvent(String eventName, [Map<String, Object>? parameters]) async {
    try {
      await FirebaseAnalytics.instance.logEvent(
        name: eventName,
        parameters: parameters,
      );
    } catch (e) {
      AppLogger.error(
        LogTags.analytics,
        'Failed to log event: $eventName',
        exception: e,
      );
    }
  }

  /// Set user ID for analytics and crashlytics
  static Future<void> setUserId(String userId) async {
    try {
      await FirebaseAnalytics.instance.setUserId(id: userId);
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
    } catch (e) {
      AppLogger.error(
        LogTags.analytics,
        'Failed to set user ID',
        exception: e,
      );
    }
  }

  /// Clear user identification
  static Future<void> clearUserId() async {
    try {
      await FirebaseAnalytics.instance.setUserId(id: null);
      await FirebaseCrashlytics.instance.setUserIdentifier('');
    } catch (e) {
      AppLogger.error(
        LogTags.analytics,
        'Failed to clear user ID',
        exception: e,
      );
    }
  }

  /// Log custom error to Crashlytics
  static Future<void> logCustomError(String message, dynamic exception, StackTrace stackTrace) async {
    try {
      await FirebaseCrashlytics.instance.recordError(exception, stackTrace, reason: message);
    } catch (e) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to log custom error',
        exception: e,
      );
    }
  }
}
