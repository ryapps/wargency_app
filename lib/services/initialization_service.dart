import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:ui';
import 'cloudinary_service.dart';
import '../config/app_config.dart';
import '../config/firebase_config.dart';

/// Service for initializing all app dependencies and services
/// 
/// Call this in main() before runApp():
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await InitializationService.initialize(environment);
///   runApp(MyApp());
/// }
/// ```
class InitializationService {
  static bool _initialized = false;

  /// Check if initialization is complete
  static bool get isInitialized => _initialized;

  /// Initialize all app services and dependencies
  /// 
  /// Order is important:
  /// 1. Flutter binding
  /// 2. Environment variables
  /// 3. Firebase
  /// 4. Cloudinary
  /// 5. Local storage (Hive)
  /// 6. Logging and analytics
  static Future<void> initialize({
    AppEnvironment environment = AppEnvironment.development,
    bool enableCrashlytics = true,
    bool enableAnalytics = true,
  }) async {
    if (_initialized) {
      debugPrint('InitializationService: Already initialized, skipping');
      return;
    }

    try {
      debugPrint('InitializationService: Starting initialization...');

      // Step 1: Set environment
      AppConfig.setEnvironment(environment);
      debugPrint('InitializationService: Environment set to ${environment.toString()}');

      // Step 2: Load environment variables from .env file
      await _loadEnvironmentVariables(environment);
      debugPrint('InitializationService: Environment variables loaded');

      // Step 3: Initialize Firebase
      await _initializeFirebase();
      debugPrint('InitializationService: Firebase initialized');

      // Step 4: Initialize Cloudinary
      await _initializeCloudinary();
      debugPrint('InitializationService: Cloudinary initialized');

      // Step 5: Initialize Hive for local storage
      await _initializeHive();
      debugPrint('InitializationService: Hive initialized');

      // Step 6: Setup error handling and logging
      if (enableCrashlytics) {
        await _initializeCrashlytics();
        debugPrint('InitializationService: Crashlytics initialized');
      }

      // Step 7: Setup Firebase Analytics
      if (enableAnalytics) {
        await _initializeAnalytics();
        debugPrint('InitializationService: Analytics initialized');
      }

      _initialized = true;
      debugPrint('InitializationService: ✓ Initialization complete');
    } catch (e, stackTrace) {
      debugPrint('InitializationService: ✗ Initialization failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Load environment variables from appropriate .env file
  static Future<void> _loadEnvironmentVariables(AppEnvironment environment) async {
    final String envFile = switch (environment) {
      AppEnvironment.development => '.env.development',
      AppEnvironment.staging => '.env.staging',
      AppEnvironment.production => '.env.production',
    };

    try {
      await dotenv.load(fileName: envFile);
      debugPrint('Loaded environment from: $envFile');

      // Verify critical variables are loaded
      final cloudName = dotenv.get('CLOUDINARY_CLOUD_NAME', fallback: '');
      if (cloudName.isEmpty) {
        throw Exception('Missing CLOUDINARY_CLOUD_NAME in $envFile');
      }
    } catch (e) {
      debugPrint('Failed to load environment variables: $e');
      rethrow;
    }
  }

  /// Initialize Firebase services
  static Future<void> _initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      debugPrint('Firebase Core initialized');

      // Firebase is now ready for use
      debugPrint('Firebase initialization complete');
    } catch (e) {
      debugPrint('Failed to initialize Firebase: $e');
      rethrow;
    }
  }

  /// Initialize Cloudinary service
  static Future<void> _initializeCloudinary() async {
    try {
      final cloudinaryService = CloudinaryService();
      await cloudinaryService.initialize();

      // Validate configuration
      final isValid = await cloudinaryService.validateConfiguration();
      if (!isValid) {
        throw Exception('Cloudinary configuration validation failed');
      }
      debugPrint('Cloudinary configuration validated');
    } catch (e) {
      debugPrint('Failed to initialize Cloudinary: $e');
      rethrow;
    }
  }

  /// Initialize Hive for local storage and caching
  static Future<void> _initializeHive() async {
    try {
      await Hive.initFlutter();

      // Register Hive adapters for custom types here
      // await Hive.registerAdapter(ReportAdapter());
      // etc.

      debugPrint('Hive initialized');
    } catch (e) {
      debugPrint('Failed to initialize Hive: $e');
      rethrow;
    }
  }

  /// Initialize Firebase Crashlytics for error reporting
  static Future<void> _initializeCrashlytics() async {
    try {
      // Set up error handling to log to Crashlytics
      FlutterError.onError = (errorDetails) {
        FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
      };

      // Capture async errors
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };

      debugPrint('Crashlytics error handling configured');
    } catch (e) {
      debugPrint('Failed to initialize Crashlytics: $e');
      rethrow;
    }
  }

  /// Initialize Firebase Analytics
  static Future<void> _initializeAnalytics() async {
    try {
      final analytics = FirebaseAnalytics.instance;
      
      // Log app opened event
      await analytics.logAppOpen();

      debugPrint('Firebase Analytics initialized');
    } catch (e) {
      debugPrint('Failed to initialize Analytics: $e');
      rethrow;
    }
  }

  /// Cleanup and dispose resources
  /// Call this when shutting down the app
  static Future<void> dispose() async {
    try {
      // Close Hive boxes
      await Hive.close();
      debugPrint('Hive closed');

      // Dispose Cloudinary service
      CloudinaryService().dispose();
      debugPrint('Cloudinary service disposed');

      _initialized = false;
      debugPrint('InitializationService: Cleanup complete');
    } catch (e) {
      debugPrint('Error during cleanup: $e');
    }
  }
}
