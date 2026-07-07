import 'package:wargency_app/core/utils/logger.dart';
import 'package:wargency_app/models/offline_report_model.dart';
import '../config/hive_config.dart';

/// Service for managing local caching of reports and offline queue
/// Validates: Requirements 40, 41, 42
class CacheService {
  /// Cache reports in Hive for offline viewing and fast startup
  /// Requirement 40: Cache Reports Locally
  /// Requirement 42: Fast Application Startup - cache categories for quick startup
  Future<void> cacheReports(List<Map<String, dynamic>> reports) async {
    try {
      AppLogger.info(LogTags.cache, 'Caching ${reports.length} reports...');
      
      final box = HiveConfig.getReportsBox();
      
      // Clear existing cache and add new reports
      await box.clear();
      
      for (int i = 0; i < reports.length; i++) {
        await box.put('report_$i', reports[i]);
      }
      
      // Store metadata about cache
      await box.put('_cache_timestamp', DateTime.now().toIso8601String());
      await box.put('_cache_count', reports.length);
      
      AppLogger.info(
        LogTags.cache,
        'Successfully cached ${reports.length} reports',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to cache reports',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Cache categories in Hive for fast startup
  /// Requirement 42: Fast Application Startup - pre-cache categories
  Future<void> cacheCategories(List<Map<String, dynamic>> categories) async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Caching ${categories.length} categories...',
      );
      
      final box = HiveConfig.getCategoriesBox();
      
      // Clear existing cache and add new categories
      await box.clear();
      
      for (int i = 0; i < categories.length; i++) {
        await box.put('category_$i', categories[i]);
      }
      
      // Store metadata about cache
      await box.put('_cache_timestamp', DateTime.now().toIso8601String());
      await box.put('_cache_count', categories.length);
      
      AppLogger.info(
        LogTags.cache,
        'Successfully cached ${categories.length} categories',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to cache categories',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Retrieve cached reports from Hive
  /// Requirement 40: Cache Reports Locally - retrieve for offline viewing
  Future<List<Map<String, dynamic>>> getCachedReports() async {
    try {
      AppLogger.info(LogTags.cache, 'Retrieving cached reports...');
      
      final box = HiveConfig.getReportsBox();
      final reports = <Map<String, dynamic>>[];
      
      // Get all reports except metadata keys
      for (final key in box.keys) {
        if (!key.toString().startsWith('_')) {
          final report = box.get(key);
          if (report is Map) {
            reports.add(Map<String, dynamic>.from(report));
          }
        }
      }
      
      AppLogger.info(
        LogTags.cache,
        'Retrieved ${reports.length} cached reports',
      );
      
      return reports;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to retrieve cached reports',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Retrieve cached categories from Hive
  /// Requirement 42: Fast Application Startup - load essential data from cache
  Future<List<Map<String, dynamic>>> getCachedCategories() async {
    try {
      AppLogger.info(LogTags.cache, 'Retrieving cached categories...');
      
      final box = HiveConfig.getCategoriesBox();
      final categories = <Map<String, dynamic>>[];
      
      // Get all categories except metadata keys
      for (final key in box.keys) {
        if (!key.toString().startsWith('_')) {
          final category = box.get(key);
          if (category is Map) {
            categories.add(Map<String, dynamic>.from(category));
          }
        }
      }
      
      AppLogger.info(
        LogTags.cache,
        'Retrieved ${categories.length} cached categories',
      );
      
      return categories;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to retrieve cached categories',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Clear all cached data
  Future<void> clearCache() async {
    try {
      AppLogger.info(LogTags.cache, 'Clearing all cache...');
      
      await HiveConfig.getReportsBox().clear();
      await HiveConfig.getCategoriesBox().clear();
      
      AppLogger.info(LogTags.cache, 'Cache cleared successfully');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to clear cache',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Queue a report for offline submission
  /// Requirement 41: Queue Report Submissions for Offline Mode
  Future<void> queueOfflineReport(OfflineReport offlineReport) async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Queueing offline report ${offlineReport.id}...',
      );
      
      final box = HiveConfig.getOfflineQueueBox();
      await box.put(offlineReport.id, offlineReport.toJson());
      
      AppLogger.info(
        LogTags.cache,
        'Offline report ${offlineReport.id} queued successfully',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to queue offline report',
        exception: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Retrieve all queued offline reports
  /// Requirement 41: Queue Report Submissions for Offline Mode
  Future<List<OfflineReport>> getOfflineQueue() async {
    try {
      AppLogger.info(LogTags.cache, 'Retrieving offline queue...');
      
      final box = HiveConfig.getOfflineQueueBox();
      final offlineReports = <OfflineReport>[];
      
      for (final value in box.values) {
        if (value is Map<String, dynamic>) {
          offlineReports.add(OfflineReport.fromJson(value));
        }
      }
      
      AppLogger.info(
        LogTags.cache,
        'Retrieved ${offlineReports.length} offline reports from queue',
      );
      
      return offlineReports;
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to retrieve offline queue',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Update an offline report's status
  /// Used by offline sync service to track sync progress
  Future<void> updateOfflineReportStatus(
    String reportId,
    OfflineReportStatus status, {
    int? syncAttempts,
  }) async {
    try {
      final box = HiveConfig.getOfflineQueueBox();
      final json = box.get(reportId);
      
      if (json != null && json is Map<String, dynamic>) {
        final offlineReport = OfflineReport.fromJson(json);
        final updated = offlineReport.copyWith(
          status: status,
          syncAttempts: syncAttempts ?? offlineReport.syncAttempts,
        );
        
        await box.put(reportId, updated.toJson());
        
        AppLogger.info(
          LogTags.cache,
          'Updated offline report $reportId status to ${status.name}',
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to update offline report status',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Remove a synced offline report from queue
  /// Requirement 41: Queue Report Submissions - clean up after sync
  Future<void> removeOfflineReport(String reportId) async {
    try {
      final box = HiveConfig.getOfflineQueueBox();
      await box.delete(reportId);
      
      AppLogger.info(
        LogTags.cache,
        'Removed offline report $reportId from queue',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to remove offline report',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get pending offline reports (not yet synced)
  Future<List<OfflineReport>> getPendingOfflineReports() async {
    try {
      final allReports = await getOfflineQueue();
      return allReports
          .where((report) => report.status == OfflineReportStatus.pending)
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to get pending offline reports',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Get failed offline reports for retry
  Future<List<OfflineReport>> getFailedOfflineReports() async {
    try {
      final allReports = await getOfflineQueue();
      return allReports
          .where((report) => report.status == OfflineReportStatus.failed)
          .toList();
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to get failed offline reports',
        exception: e,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// Check if cache is valid (not too old)
  /// Optional: implement TTL-based cache invalidation
  bool isCacheValid({Duration cacheDuration = const Duration(hours: 24)}) {
    try {
      final box = HiveConfig.getReportsBox();
      final cacheTimestamp = box.get('_cache_timestamp');
      
      if (cacheTimestamp == null) {
        return false;
      }
      
      final cachedAt = DateTime.parse(cacheTimestamp as String);
      final now = DateTime.now();
      
      return now.difference(cachedAt) < cacheDuration;
    } catch (e) {
      AppLogger.warning(
        LogTags.cache,
        'Error checking cache validity: $e',
      );
      return false;
    }
  }

  /// Invalidate cache
  Future<void> invalidateCache() async {
    try {
      AppLogger.info(LogTags.cache, 'Invalidating cache...');
      final box = HiveConfig.getReportsBox();
      await box.delete('_cache_timestamp');
      AppLogger.info(LogTags.cache, 'Cache invalidated');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Failed to invalidate cache',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }
}
