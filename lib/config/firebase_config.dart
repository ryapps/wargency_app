/// Firebase configuration for different environments
/// 
/// To get these credentials:
/// 1. Go to Firebase Console (https://console.firebase.google.com)
/// 2. Select your project
/// 3. Click Settings icon → Project settings
/// 4. Under "Your apps" section, find your app and click it
/// 5. Copy the values from the configuration
/// 
/// Note: For security, consider using environment variables instead of hardcoding
class FirebaseConfig {
  /// Development Firebase project configuration
  /// Replace with your Firebase Dev project credentials
  static const Map<String, String> developmentConfig = {
    'apiKey': 'AIzaSyCzCQTROG_iNNQ9DKXgVnTH1jDKMqT6VDo',
    'appId': '1:639259225261:android:c7f410a6d3beb2a8116a24',
    'messagingSenderId': '639259225261',
    'projectId': 'wargency-b7c56',
  };

  /// Staging Firebase project configuration
  /// Replace with your Firebase Staging project credentials
  static const Map<String, String> stagingConfig = {
    'apiKey': 'YOUR_STAGING_API_KEY',
    'appId': 'YOUR_STAGING_APP_ID',
    'messagingSenderId': 'YOUR_STAGING_MESSAGING_SENDER_ID',
    'projectId': 'YOUR_STAGING_PROJECT_ID',
  };

  /// Production Firebase project configuration
  /// Replace with your Firebase Production project credentials
  /// IMPORTANT: For production, use environment variables or secure credential storage
  static const Map<String, String> productionConfig = {
    'apiKey': 'YOUR_PROD_API_KEY',
    'appId': 'YOUR_PROD_APP_ID',
    'messagingSenderId': 'YOUR_PROD_MESSAGING_SENDER_ID',
    'projectId': 'YOUR_PROD_PROJECT_ID',
  };

  /// Cloudinary configuration for image hosting
  static const Map<String, String> cloudinaryConfig = {
    'cloudName': 'YOUR_CLOUDINARY_CLOUD_NAME',
    'apiKey': 'YOUR_CLOUDINARY_API_KEY',
    'apiSecret': 'YOUR_CLOUDINARY_API_SECRET',
  };

  /// Get Firebase configuration based on environment
  static Map<String, String> getConfig(AppEnvironment environment) {
    switch (environment) {
      case AppEnvironment.development:
        return developmentConfig;
      case AppEnvironment.staging:
        return stagingConfig;
      case AppEnvironment.production:
        return productionConfig;
    }
  }
}

/// Application environment enum
enum AppEnvironment { development, staging, production }
