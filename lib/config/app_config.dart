import 'firebase_config.dart';

/// Main application configuration
class AppConfig {
  static AppEnvironment _environment = AppEnvironment.development;

  /// Get current app environment
  static AppEnvironment get environment => _environment;

  /// Set app environment (call this early in main)
  static void setEnvironment(AppEnvironment env) {
    _environment = env;
  }

  /// Get Firebase configuration for current environment
  static Map<String, String> getFirebaseConfig() {
    return FirebaseConfig.getConfig(_environment);
  }

  /// Get Cloudinary configuration
  static Map<String, String> getCloudinaryConfig() {
    return FirebaseConfig.cloudinaryConfig;
  }

  /// App constants
  static const String appName = 'Wargency';
  static const String appVersion = '1.0.0';

  /// API configuration
  static const String baseUrl = 'https://api.wargency.com';
  static const int connectTimeout = 30000; // 30 seconds
  static const int receiveTimeout = 30000; // 30 seconds

  /// Location configuration
  static const double defaultMapZoom = 15.0;
  static const double nearbyReportRadius = 5.0; // 5 kilometers

  /// Report configuration
  static const int maxPhotosPerReport = 5;
  static const int maxPhotoSizeMB = 5;
  static const int compressedPhotoSizeMB = 2;
  static const int paginationPageSize = 20;

  /// Authentication configuration
  static const int maxLoginAttempts = 5;
  static const int loginLockoutMinutes = 15;
  static const int passwordMinLength = 8;
  static const int passwordResetTokenExpiryHours = 1;

  /// Cache configuration
  static const int cacheExpiryHours = 24;

  /// Notification configuration
  static const double officerNotificationRadiusKm = 2.0;
  static const int clusterReportThreshold = 5;
  static const int clusterTimeWindowMinutes = 60;

  /// Performance targets
  static const int maxStartupTimeMs = 3000; // 3 seconds
}
