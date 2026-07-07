import 'package:uuid/uuid.dart';

/// Status of an offline report in the queue
enum OfflineReportStatus {
  pending,  // Waiting to be synced
  synced,   // Successfully synced to Firestore
  failed,   // Sync failed
}

/// Model for storing reports and photos offline for sync when connectivity returns
/// Validates: Requirements 41 - Queue Report Submissions for Offline Mode
class OfflineReport {
  /// Unique local identifier for the offline report
  final String id;

  /// The report data as a Map (will be serialized to Firestore)
  final Map<String, dynamic> reportData;

  /// List of local file paths for photos to be uploaded
  final List<String> photoFilePaths;

  /// Current status of the offline report
  OfflineReportStatus status;

  /// Number of sync attempts
  int syncAttempts;

  /// Timestamp when the report was created offline
  final DateTime createdAt;

  /// Constructor for creating a new offline report
  OfflineReport({
    String? id,
    required this.reportData,
    this.photoFilePaths = const [],
    this.status = OfflineReportStatus.pending,
    this.syncAttempts = 0,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  /// Convert OfflineReport to JSON for Hive storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'reportData': reportData,
      'photoFilePaths': photoFilePaths,
      'status': status.toString(),
      'syncAttempts': syncAttempts,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Create OfflineReport from JSON stored in Hive
  factory OfflineReport.fromJson(Map<String, dynamic> json) {
    return OfflineReport(
      id: json['id'] as String,
      reportData: json['reportData'] as Map<String, dynamic>,
      photoFilePaths: List<String>.from(json['photoFilePaths'] as List),
      status: _parseStatus(json['status'] as String),
      syncAttempts: json['syncAttempts'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Parse status string back to enum
  static OfflineReportStatus _parseStatus(String statusString) {
    return OfflineReportStatus.values.firstWhere(
      (status) => status.toString() == statusString,
      orElse: () => OfflineReportStatus.pending,
    );
  }

  /// Create a copy of this OfflineReport with modified fields
  OfflineReport copyWith({
    String? id,
    Map<String, dynamic>? reportData,
    List<String>? photoFilePaths,
    OfflineReportStatus? status,
    int? syncAttempts,
    DateTime? createdAt,
  }) {
    return OfflineReport(
      id: id ?? this.id,
      reportData: reportData ?? this.reportData,
      photoFilePaths: photoFilePaths ?? this.photoFilePaths,
      status: status ?? this.status,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'OfflineReport(id: $id, status: ${status.name}, syncAttempts: $syncAttempts, createdAt: $createdAt)';
  }
}
