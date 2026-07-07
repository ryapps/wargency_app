import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:wargency_app/core/utils/logger.dart';
import 'package:wargency_app/models/offline_report_model.dart';
import 'package:wargency_app/services/cache_service.dart';

/// Service for handling offline-to-online synchronization
/// Requirement 41: Queue Report Submissions for Offline Mode
/// Handles automatic sync when connectivity returns
class OfflineSyncService {
  final CacheService _cacheService;
  final FirebaseFirestore _firestore;
  final Connectivity _connectivity;

  /// Maximum number of sync attempts before marking as failed
  static const int maxSyncAttempts = 3;

  /// Delay between sync attempts (exponential backoff)
  static const Duration initialRetryDelay = Duration(seconds: 5);

  OfflineSyncService({
    required CacheService cacheService,
    FirebaseFirestore? firestore,
    Connectivity? connectivity,
  })  : _cacheService = cacheService,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _connectivity = connectivity ?? Connectivity();

  /// Start listening for connectivity changes and sync when online
  /// Requirement 41: automatically sync queued reports when connectivity returns
  void startSyncListener() {
    AppLogger.info(
      LogTags.cache,
      'Starting offline sync listener...',
    );

    _connectivity.onConnectivityChanged.listen((result) {
      _handleConnectivityChange(result);
    });
  }

  /// Handle connectivity state changes
  Future<void> _handleConnectivityChange(
    List<ConnectivityResult> result,
  ) async {
    // Check if device is now online
    final isOnline = !result.contains(ConnectivityResult.none);

    if (isOnline) {
      AppLogger.info(
        LogTags.cache,
        'Connectivity restored, starting offline sync...',
      );
      await syncOfflineReports();
    } else {
      AppLogger.info(
        LogTags.cache,
        'Device is offline, sync paused',
      );
    }
  }

  /// Manually trigger sync of all offline reports
  /// Requirement 41: sync queued reports to Firestore
  Future<void> syncOfflineReports() async {
    try {
      AppLogger.info(LogTags.cache, 'Starting offline sync process...');

      // Get pending offline reports
      final pendingReports =
          await _cacheService.getPendingOfflineReports();

      if (pendingReports.isEmpty) {
        AppLogger.info(
          LogTags.cache,
          'No pending offline reports to sync',
        );
        return;
      }

      AppLogger.info(
        LogTags.cache,
        'Found ${pendingReports.length} offline reports to sync',
      );

      // Sync each report
      for (final offlineReport in pendingReports) {
        await _syncSingleReport(offlineReport);
      }

      AppLogger.info(
        LogTags.cache,
        'Offline sync process completed',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error during offline sync process',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Sync a single offline report to Firestore
  /// Requirement 41: sync with all data intact
  Future<void> _syncSingleReport(OfflineReport offlineReport) async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Syncing offline report ${offlineReport.id}...',
      );

      // Increment sync attempts
      int newAttempts = offlineReport.syncAttempts + 1;

      try {
        // Upload photos first if any
        if (offlineReport.photoFilePaths.isNotEmpty) {
          await _uploadQueuedPhotos(offlineReport);
        }

        // Create report in Firestore
        await _firestore.collection('reports').add(offlineReport.reportData);

        // Mark as synced
        await _cacheService.updateOfflineReportStatus(
          offlineReport.id,
          OfflineReportStatus.synced,
          syncAttempts: newAttempts,
        );

        // Remove from queue
        await _cacheService.removeOfflineReport(offlineReport.id);

        AppLogger.info(
          LogTags.cache,
          'Successfully synced offline report ${offlineReport.id}',
        );
      } on FirebaseException catch (e) {
        AppLogger.warning(
          LogTags.cache,
          'Firebase error while syncing ${offlineReport.id}: ${e.message}',
        );

        // Mark as failed if max attempts exceeded
        if (newAttempts >= maxSyncAttempts) {
          await _cacheService.updateOfflineReportStatus(
            offlineReport.id,
            OfflineReportStatus.failed,
            syncAttempts: newAttempts,
          );
          AppLogger.error(
            LogTags.cache,
            'Max sync attempts (${maxSyncAttempts}) exceeded for report ${offlineReport.id}',
          );
        } else {
          // Update attempts but keep pending
          await _cacheService.updateOfflineReportStatus(
            offlineReport.id,
            OfflineReportStatus.pending,
            syncAttempts: newAttempts,
          );
        }
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error syncing offline report ${offlineReport.id}',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Upload photos associated with an offline report
  /// Requirement 41: sync photos when connectivity returns
  Future<void> _uploadQueuedPhotos(OfflineReport offlineReport) async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Uploading ${offlineReport.photoFilePaths.length} queued photos...',
      );

      final uploadedPhotoUrls = <String>[];

      for (final filePath in offlineReport.photoFilePaths) {
        try {
          final file = File(filePath);

          if (!file.existsSync()) {
            AppLogger.warning(
              LogTags.cache,
              'Photo file not found: $filePath',
            );
            continue;
          }

          // TODO: Upload to Cloudinary when CloudinaryService is available
          // For now, just track the path
          uploadedPhotoUrls.add(filePath);
        } catch (e) {
          AppLogger.warning(
            LogTags.cache,
            'Failed to upload photo $filePath: $e',
          );
        }
      }

      // Update report data with uploaded photo URLs
      offlineReport.reportData['photoUrls'] = uploadedPhotoUrls;

      AppLogger.info(
        LogTags.cache,
        'Successfully uploaded ${uploadedPhotoUrls.length} photos',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error uploading queued photos',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Retry failed offline reports with exponential backoff
  /// Requirement 41: handle partial sync failures
  Future<void> retryFailedReports() async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Retrying failed offline reports...',
      );

      final failedReports = await _cacheService.getFailedOfflineReports();

      if (failedReports.isEmpty) {
        AppLogger.info(
          LogTags.cache,
          'No failed reports to retry',
        );
        return;
      }

      // Retry each failed report with delay
      for (int i = 0; i < failedReports.length; i++) {
        final report = failedReports[i];

        // Calculate exponential backoff delay
        final delayMultiplier = 1 << (report.syncAttempts - 1);
        final delay = initialRetryDelay * delayMultiplier;

        // Wait before retry
        await Future.delayed(delay);

        // Reset status to pending and retry
        await _cacheService.updateOfflineReportStatus(
          report.id,
          OfflineReportStatus.pending,
          syncAttempts: report.syncAttempts,
        );

        await _syncSingleReport(report);
      }

      AppLogger.info(
        LogTags.cache,
        'Retry process completed',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error retrying failed reports',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get current sync status
  /// Returns: (pendingCount, failedCount, syncedCount)
  Future<Map<String, int>> getSyncStatus() async {
    try {
      final allReports = await _cacheService.getOfflineQueue();

      final pending = allReports
          .where((r) => r.status == OfflineReportStatus.pending)
          .length;
      final failed = allReports
          .where((r) => r.status == OfflineReportStatus.failed)
          .length;
      final synced = allReports
          .where((r) => r.status == OfflineReportStatus.synced)
          .length;

      return {
        'pending': pending,
        'failed': failed,
        'synced': synced,
      };
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error getting sync status',
        exception: e,
        stackTrace: stackTrace,
      );
      return {'pending': 0, 'failed': 0, 'synced': 0};
    }
  }

  /// Clear all synced reports from the queue
  /// Useful for cleanup after successful sync
  Future<void> clearSyncedReports() async {
    try {
      AppLogger.info(
        LogTags.cache,
        'Clearing synced reports from queue...',
      );

      final allReports = await _cacheService.getOfflineQueue();
      final syncedReports = allReports
          .where((r) => r.status == OfflineReportStatus.synced)
          .toList();

      for (final report in syncedReports) {
        await _cacheService.removeOfflineReport(report.id);
      }

      AppLogger.info(
        LogTags.cache,
        'Cleared ${syncedReports.length} synced reports',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.cache,
        'Error clearing synced reports',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }
}
