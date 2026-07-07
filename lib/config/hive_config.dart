import 'package:hive_flutter/hive_flutter.dart';
import 'package:wargency_app/core/utils/logger.dart';


/// Hive local database configuration
class HiveConfig {
  static const String boxNameReports = 'reports';
  static const String boxNameCategories = 'categories';
  static const String boxNameOfflineQueue = 'offline_queue';
  static const String boxNameUser = 'user';
  static const String boxNameSettings = 'settings';

  /// Initialize Hive database
  static Future<void> initialize() async {
    try {
      AppLogger.info(LogTags.cache, 'Initializing Hive database...');
      
      await Hive.initFlutter();

      // Register adapters here if using custom objects
      // Hive.registerAdapter(ReportAdapter());
      // Hive.registerAdapter(CategoryAdapter());

      // Open boxes
      await Hive.openBox(boxNameReports);
      await Hive.openBox(boxNameCategories);
      await Hive.openBox(boxNameOfflineQueue);
      await Hive.openBox(boxNameUser);
      await Hive.openBox(boxNameSettings);

      AppLogger.info(LogTags.cache, 'Hive database initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.cache,
        'Failed to initialize Hive',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Get reports box
  static Box getReportsBox() {
    return Hive.box(boxNameReports);
  }

  /// Get categories box
  static Box getCategoriesBox() {
    return Hive.box(boxNameCategories);
  }

  /// Get offline queue box
  static Box getOfflineQueueBox() {
    return Hive.box(boxNameOfflineQueue);
  }

  /// Get user box
  static Box getUserBox() {
    return Hive.box(boxNameUser);
  }

  /// Get settings box
  static Box getSettingsBox() {
    return Hive.box(boxNameSettings);
  }

  /// Clear all boxes
  static Future<void> clearAll() async {
    try {
      AppLogger.info(LogTags.cache, 'Clearing all Hive boxes...');
      
      await Hive.deleteBoxFromDisk(boxNameReports);
      await Hive.deleteBoxFromDisk(boxNameCategories);
      await Hive.deleteBoxFromDisk(boxNameOfflineQueue);
      await Hive.deleteBoxFromDisk(boxNameUser);
      await Hive.deleteBoxFromDisk(boxNameSettings);
      
      AppLogger.info(LogTags.cache, 'All Hive boxes cleared successfully');
    } catch (e) {
      AppLogger.error(
        LogTags.cache,
        'Failed to clear Hive boxes',
        exception: e,
      );
    }
  }
}
