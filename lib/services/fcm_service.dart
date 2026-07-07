import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:wargency_app/core/utils/logger.dart';
import 'local_notification_service.dart';

/// Firebase Cloud Messaging service for push notification handling
class FCMService {
  static final FCMService _instance = FCMService._internal();

  factory FCMService() {
    return _instance;
  }

  FCMService._internal();

  bool _isInitialized = false;
  String? _deviceToken;

  /// Check if FCM is initialized
  bool get isInitialized => _isInitialized;

  /// Get the device FCM token
  String? get deviceToken => _deviceToken;

  /// Initialize Firebase Cloud Messaging
  Future<void> initialize() async {
    if (_isInitialized) {
      AppLogger.warning(LogTags.notifications, 'FCM already initialized');
      return;
    }

    try {
      AppLogger.info(LogTags.notifications, 'Initializing Firebase Cloud Messaging...');

      final messaging = FirebaseMessaging.instance;

      // Request notification permissions
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        providesAppNotificationSettings: true, 
        criticalAlert: true,
        provisional: false,
        sound: true,
      );

      _logPermissionStatus(settings);

      // Get device FCM token
      _deviceToken = await messaging.getToken();
      AppLogger.info(
        LogTags.notifications,
        'Device FCM Token: $_deviceToken',
      );

      // Handle token refresh
      messaging.onTokenRefresh.listen((newToken) {
        _deviceToken = newToken;
        AppLogger.info(
          LogTags.notifications,
          'FCM Token refreshed: $newToken',
        );
        _onTokenRefresh(newToken);
      }).onError((err) {
        AppLogger.error(
          LogTags.notifications,
          'Error listening to token refresh',
          exception: err,
        );
      });

      // Set up foreground message handler
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _handleForegroundMessage(message);
      });

      // Set up background message handler
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _handleNotificationTap(message);
      });

      _isInitialized = true;
      AppLogger.info(LogTags.notifications, 'Firebase Cloud Messaging initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to initialize Firebase Cloud Messaging',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Set up background message handler (top-level function required by FCM)
  static Future<void> setupBackgroundMessageHandler() async {
    FirebaseMessaging.onBackgroundMessage(_backgroundMessageHandler);
    AppLogger.info(LogTags.notifications, 'Background message handler set up');
  }

  /// Top-level background message handler
  /// Must be a top-level or static function
  static Future<void> _backgroundMessageHandler(RemoteMessage message) async {
    AppLogger.info(
      LogTags.notifications,
      'Handling background message: ${message.messageId}',
    );
    _handleBackgroundMessage(message);
  }

  /// Handle foreground messages
  static void _handleForegroundMessage(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'Received foreground message: ${message.messageId}',
    );

    if (message.notification != null) {
      AppLogger.info(
        LogTags.notifications,
        'Notification - Title: ${message.notification!.title}, Body: ${message.notification!.body}',
      );
    }

    AppLogger.info(
      LogTags.notifications,
      'Message data: ${message.data}',
    );

    // Parse notification payload and route based on type
    final data = message.data;
    final type = data['type'] ?? 'general';

    AppLogger.info(
      LogTags.notifications,
      'Processing notification type: $type',
    );

    switch (type) {
      case 'report_status_change':
        _handleReportStatusChange(message);
        break;
      case 'new_report':
        _handleNewReport(message);
        break;
      case 'critical_alert':
        _handleCriticalAlert(message);
        break;
      default:
        AppLogger.warning(LogTags.notifications, 'Unknown notification type: $type');
        // For test notifications without a type, still log the notification received
        if (message.notification != null) {
          AppLogger.info(
            LogTags.notifications,
            'Test notification received: ${message.notification!.title}',
          );
        }
    }
  }

  /// Handle background messages
  static void _handleBackgroundMessage(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'Processing background message: ${message.messageId}',
    );

    AppLogger.info(
      LogTags.notifications,
      'Background message data: ${message.data}',
    );

    final data = message.data;
    final type = data['type'] ?? 'general';

    AppLogger.info(
      LogTags.notifications,
      'Processing background notification type: $type',
    );

    switch (type) {
      case 'report_status_change':
        _handleReportStatusChange(message);
        break;
      case 'new_report':
        _handleNewReport(message);
        break;
      case 'critical_alert':
        _handleCriticalAlert(message);
        break;
      default:
        AppLogger.warning(LogTags.notifications, 'Unknown background notification type: $type');
        // For test notifications, still log received
        if (message.notification != null) {
          AppLogger.info(
            LogTags.notifications,
            'Test notification in background: ${message.notification!.title}',
          );
        }
    }
  }

  /// Handle notification tap
  static void _handleNotificationTap(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'User tapped notification: ${message.messageId}',
    );

    final data = message.data;
    final type = data['type'] ?? 'general';

    // Navigate based on notification type
    switch (type) {
      case 'report_status_change':
        // Navigate to report detail screen
        _navigateToReport(data['reportId']);
        break;
      case 'new_report':
        // Navigate to nearby reports or report detail
        _navigateToReport(data['reportId']);
        break;
      case 'critical_alert':
        // Navigate to admin dashboard or report detail
        _navigateToReport(data['reportId']);
        break;
      default:
        AppLogger.warning(LogTags.notifications, 'Unknown tap notification type: $type');
    }
  }

  /// Handle report status change notification (Requirement 28)
  /// Citizen Notifications for Report Status Changes
  static void _handleReportStatusChange(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'Handling report status change notification',
    );

    final data = message.data;
    final reportId = data['reportId'];
    final newStatus = data['newStatus'];
    final rejectionReason = data['rejectionReason'];
    final reportTitle = data['reportTitle'];

    AppLogger.info(
      LogTags.notifications,
      'Report $reportId status changed to $newStatus${rejectionReason != null ? ' - Reason: $rejectionReason' : ''}',
    );

    // Show local notification
    LocalNotificationService().showReportStatusNotification(
      reportId: reportId ?? 'unknown',
      newStatus: newStatus ?? 'Unknown',
      rejectionReason: rejectionReason,
      reportTitle: reportTitle,
    );
  }

  /// Handle new report notification (Requirement 29)
  /// Officer Notifications for New Reports
  static void _handleNewReport(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'Handling new report notification',
    );

    final data = message.data;
    final reportId = data['reportId'];
    final category = data['category'];
    final distance = double.tryParse(data['distance'] ?? '0') ?? 0;
    final address = data['address'];

    AppLogger.info(
      LogTags.notifications,
      'New $category report found $distance km away - Report ID: $reportId',
    );

    // Show local notification
    LocalNotificationService().showNewReportNotification(
      reportId: reportId ?? 'unknown',
      category: category ?? 'Unknown',
      distance: distance,
      address: address,
    );
  }

  /// Handle critical alert notification (Requirement 30)
  /// Admin Notifications for Critical Incidents
  static void _handleCriticalAlert(RemoteMessage message) {
    AppLogger.info(
      LogTags.notifications,
      'Handling critical alert notification',
    );

    final data = message.data;
    final reportId = data['reportId'];
    final category = data['category'];
    final location = data['location'];
    final reportCount = int.tryParse(data['reportCount'] ?? '1') ?? 1;

    AppLogger.info(
      LogTags.notifications,
      'Critical alert: $reportCount $category reports in $location',
    );

    // Show local notification
    LocalNotificationService().showCriticalAlertNotification(
      reportId: reportId ?? 'unknown',
      category: category ?? 'Unknown',
      location: location ?? 'Unknown',
      reportCount: reportCount,
    );
  }

  /// Navigate to report detail screen based on report ID
  static void _navigateToReport(String? reportId) {
    if (reportId != null) {
      AppLogger.info(
        LogTags.notifications,
        'Navigating to report: $reportId',
      );
      // Navigation implementation will be handled by NotificationRouter in UI layer
    }
  }

  /// Callback when FCM token is refreshed
  static void _onTokenRefresh(String newToken) {
    AppLogger.info(
      LogTags.notifications,
      'FCM token refreshed, update user document',
    );
    // Implementation: Update user document in Firestore with new token
  }

  /// Log permission status
  static void _logPermissionStatus(NotificationSettings settings) {
    String status = 'Notification Permissions: ';

    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
        status += 'Authorized';
        break;
      case AuthorizationStatus.provisional:
        status += 'Provisional';
        break;
      case AuthorizationStatus.denied:
        status += 'Denied';
        AppLogger.warning(LogTags.notifications, 'Notification permissions denied');
        break;
      case AuthorizationStatus.notDetermined:
        status += 'Not Determined';
        break;
    }

    AppLogger.info(LogTags.notifications, status);
  }

  /// Request notification permission (manual request if needed)
  Future<NotificationSettings> requestPermission() async {
    try {
      AppLogger.info(LogTags.notifications, 'Requesting notification permissions...');

      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        providesAppNotificationSettings: true, 
        criticalAlert: true,
        provisional: false,
        sound: true,
      );

      _logPermissionStatus(settings);
      return settings;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to request notification permission',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to check notification status',
        exception: e,
      );
      return false;
    }
  }

  /// Unsubscribe from a topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      AppLogger.info(LogTags.notifications, 'Unsubscribed from topic: $topic');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to unsubscribe from topic: $topic',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Subscribe to a topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      AppLogger.info(LogTags.notifications, 'Subscribed to topic: $topic');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to subscribe to topic: $topic',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }
}
