import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:wargency_app/core/utils/logger.dart';

/// Local notification service for displaying notifications to users
/// Handles both Android and iOS notification display
class LocalNotificationService {
  static final LocalNotificationService _instance =
      LocalNotificationService._internal();

  factory LocalNotificationService() {
    return _instance;
  }

  LocalNotificationService._internal();

  late FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin;
  bool _isInitialized = false;
  bool _isInitializing = false;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize local notification service (called on first notification)
  Future<void> initialize() async {
    if (_isInitialized) {
      return;
    }

    if (_isInitializing) {
      // Wait for initialization to complete if already in progress
      int attempts = 0;
      while (_isInitializing && attempts < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
      }
      return;
    }

    _isInitializing = true;

    try {
      _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

      // Android initialization settings
      const AndroidInitializationSettings androidInitializationSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization settings
      final DarwinInitializationSettings iosInitializationSettings =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        onDidReceiveLocalNotification:
            (int id, String? title, String? body, String? payload) {
          AppLogger.info(
            LogTags.notifications,
            'iOS notification tapped: id=$id, title=$title, body=$body, payload=$payload',
          );
          _handleNotificationTap(id, payload);
        },
      );

      // Initialize the plugin
      final InitializationSettings initializationSettings =
          InitializationSettings(
        android: androidInitializationSettings,
        iOS: iosInitializationSettings,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          AppLogger.info(
            LogTags.notifications,
            'Notification tapped: id=${response.id}, payload=${response.payload}',
          );
          _handleNotificationTap(response.id, response.payload);
        },
      );

      // Request iOS permissions
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );

      // Create notification channels for Android 8+
      await _createNotificationChannels();

      _isInitialized = true;
      AppLogger.info(
        LogTags.notifications,
        'LocalNotificationService initialized successfully',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to initialize LocalNotificationService',
        exception: e,
        stackTrace: stackTrace,
      );
      _isInitialized = false;
    } finally {
      _isInitializing = false;
    }
  }

  /// Create notification channels for Android 8+
  Future<void> _createNotificationChannels() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation == null) return;

    try {
      // Main notification channel
      await androidImplementation.createNotificationChannel(
        const AndroidNotificationChannel(
          'wargency_notifications',
                    'Wargency Notifications',

          description: 'Notifications for report status changes and nearby reports',
          importance: Importance.high,
          showBadge: true,
        ),
      );

      // High priority channel for critical alerts
      await androidImplementation.createNotificationChannel(
        const AndroidNotificationChannel(
          'wargency_critical_alerts',
          'Critical Alerts',
          description: 'High priority alerts for critical incidents',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
      );

      // Officer assignments channel
      await androidImplementation.createNotificationChannel(
        const AndroidNotificationChannel(
          'wargency_officer_assignments',
          'Officer Assignments',
          description: 'Notifications for report assignments',
          importance: Importance.high,
          showBadge: true,
        ),
      );

      AppLogger.info(
        LogTags.notifications,
        'Notification channels created successfully',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to create notification channels',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Show a report status change notification
  /// Requirement 28: Citizen Notifications for Report Status Changes
  Future<void> showReportStatusNotification({
    required String reportId,
    required String newStatus,
    String? rejectionReason,
    String? reportTitle,
  }) async {
    try {
      // Ensure initialized before showing notification
      if (!_isInitialized) {
        await initialize();
      }

      final String title = 'Report Status Updated';
      final String body = reportTitle != null
          ? '$reportTitle is now $newStatus'
          : 'Your report is now $newStatus';

      final String fullBody = rejectionReason != null
          ? '$body\nReason: $rejectionReason'
          : body;

      await _showNotification(
        id: reportId.hashCode,
        title: title,
        body: fullBody,
        payload: 'report_status_change:$reportId',
        channelId: 'wargency_notifications',
        importance: newStatus == 'Rejected' ? Importance.high : Importance.defaultImportance,
      );

      AppLogger.info(
        LogTags.notifications,
        'Report status notification shown for report: $reportId, status: $newStatus',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to show report status notification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Show a new nearby report notification for officers
  /// Requirement 29: Officer Notifications for New Reports
  Future<void> showNewReportNotification({
    required String reportId,
    required String category,
    required double distance,
    String? address,
  }) async {
    try {
      // Ensure initialized before showing notification
      if (!_isInitialized) {
        await initialize();
      }

      final String title = 'New Report Nearby';
      final String body =
          'New $category report found ${distance.toStringAsFixed(1)}km away';
      final String fullBody = address != null ? '$body\n$address' : body;

      await _showNotification(
        id: reportId.hashCode,
        title: title,
        body: fullBody,
        payload: 'new_report:$reportId',
        channelId: 'wargency_officer_assignments',
        importance: Importance.high,
      );

      AppLogger.info(
        LogTags.notifications,
        'New report notification shown: $reportId, category: $category, distance: $distance km',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to show new report notification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Show a critical incident alert notification for admins
  /// Requirement 30: Admin Notifications for Critical Incidents
  Future<void> showCriticalAlertNotification({
    required String reportId,
    required String category,
    required String location,
    required int reportCount,
  }) async {
    try {
      // Ensure initialized before showing notification
      if (!_isInitialized) {
        await initialize();
      }

      final String title = 'Critical Incident Alert';
      final String body =
          '$reportCount $category reports detected in $location (1 hour)';

      await _showNotification(
        id: reportId.hashCode,
        title: title,
        body: body,
        payload: 'critical_alert:$reportId',
        channelId: 'wargency_critical_alerts',
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
      );

      AppLogger.info(
        LogTags.notifications,
        'Critical alert notification shown: $category in $location, count: $reportCount',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to show critical alert notification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Show a generic notification
  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    String channelId = 'wargency_notifications',
  }) async {
    try {
      // Ensure initialized before showing notification
      if (!_isInitialized) {
        await initialize();
      }

      await _showNotification(
        id: DateTime.now().millisecondsSinceEpoch.hashCode,
        title: title,
        body: body,
        payload: payload,
        channelId: channelId,
      );

      AppLogger.info(
        LogTags.notifications,
        'Generic notification shown: $title',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to show generic notification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Internal method to show notification
  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    required String channelId,
    Importance importance = Importance.defaultImportance,
    bool enableVibration = false,
    bool playSound = false,
  }) async {
    if (!_isInitialized) {
      AppLogger.warning(
        LogTags.notifications,
        'LocalNotificationService not initialized, cannot show notification',
      );
      return;
    }

    try {
      final AndroidNotificationDetails androidNotificationDetails =
          AndroidNotificationDetails(
        channelId,
        'Wargency',
        channelDescription: 'Wargency Notifications',
        importance: importance,
        priority: Priority.high,
        enableVibration: enableVibration,
        playSound: playSound,
        sound: const RawResourceAndroidNotificationSound('notification'),
        ticker: title,
        styleInformation: BigTextStyleInformation(
          body,
          htmlFormatBigText: false,
          contentTitle: title,
          htmlFormatContentTitle: false,
        ),
      );

      final DarwinNotificationDetails iosNotificationDetails =
          DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: playSound,

      );

      final NotificationDetails notificationDetails = NotificationDetails(
        android: androidNotificationDetails,
        iOS: iosNotificationDetails,
      );

      await _flutterLocalNotificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to show notification with id: $id',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Handle notification tap
  static void _handleNotificationTap(int? id, String? payload) {
    if (payload == null) return;

    AppLogger.info(
      LogTags.notifications,
      'Handling notification tap with payload: $payload',
    );

    // Parse payload format: type:reportId
    final parts = payload.split(':');
    if (parts.length < 2) return;

    final type = parts[0];
    final reportId = parts[1];

    switch (type) {
      case 'report_status_change':
        _navigateToReport(reportId);
        break;
      case 'new_report':
        _navigateToReport(reportId);
        break;
      case 'critical_alert':
        _navigateToDashboard();
        break;
      default:
        AppLogger.warning(
          LogTags.notifications,
          'Unknown notification type: $type',
        );
    }
  }

  /// Navigate to report detail screen
  static void _navigateToReport(String reportId) {
    AppLogger.info(
      LogTags.notifications,
      'Navigating to report: $reportId',
    );
    // Implementation: Navigate to report detail screen
    // This will be implemented by the navigation/routing layer
  }

  /// Navigate to admin dashboard
  static void _navigateToDashboard() {
    AppLogger.info(
      LogTags.notifications,
      'Navigating to dashboard',
    );
    // Implementation: Navigate to admin dashboard
    // This will be implemented by the navigation/routing layer
  }

  /// Cancel a notification
  Future<void> cancelNotification(String reportId) async {
    try {
      await _flutterLocalNotificationsPlugin.cancel(reportId.hashCode);
      AppLogger.info(
        LogTags.notifications,
        'Notification cancelled for report: $reportId',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to cancel notification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _flutterLocalNotificationsPlugin.cancelAll();
      AppLogger.info(
        LogTags.notifications,
        'All notifications cancelled',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to cancel all notifications',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    try {
      final pendingNotifications =
          await _flutterLocalNotificationsPlugin.pendingNotificationRequests();
      AppLogger.info(
        LogTags.notifications,
        'Pending notifications count: ${pendingNotifications.length}',
      );
      return pendingNotifications;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.notifications,
        'Failed to get pending notifications',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }
}
