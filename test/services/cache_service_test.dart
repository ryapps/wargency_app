import 'package:flutter_test/flutter_test.dart';
import 'package:wargency_app/models/offline_report_model.dart';

void main() {
  group('OfflineReport Model', () {
    test('OfflineReport can be created with valid data', () {
      final reportData = {
        'category': 'Fire',
        'title': 'House Fire',
        'description': 'Fire in residential area',
      };

      final offlineReport = OfflineReport(
        reportData: reportData,
        photoFilePaths: ['/path/to/photo1.jpg'],
      );

      expect(offlineReport.id, isNotEmpty);
      expect(offlineReport.reportData, equals(reportData));
      expect(offlineReport.photoFilePaths, hasLength(1));
      expect(offlineReport.status, equals(OfflineReportStatus.pending));
      expect(offlineReport.syncAttempts, equals(0));
    });

    test('OfflineReport can be converted to JSON', () {
      final reportData = {'category': 'Fire'};
      final offlineReport = OfflineReport(
        reportData: reportData,
        photoFilePaths: ['/path/photo.jpg'],
      );

      final json = offlineReport.toJson();

      expect(json['id'], equals(offlineReport.id));
      expect(json['reportData'], equals(reportData));
      expect(json['photoFilePaths'], hasLength(1));
      expect(json['status'], isNotEmpty);
      expect(json['syncAttempts'], equals(0));
      expect(json['createdAt'], isNotEmpty);
    });

    test('OfflineReport can be created from JSON', () {
      final json = {
        'id': 'test-id-123',
        'reportData': {'category': 'Fire'},
        'photoFilePaths': ['/path/photo.jpg'],
        'status': 'OfflineReportStatus.pending',
        'syncAttempts': 0,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final offlineReport = OfflineReport.fromJson(json);

      expect(offlineReport.id, equals('test-id-123'));
      expect(offlineReport.reportData, equals({'category': 'Fire'}));
      expect(offlineReport.photoFilePaths, hasLength(1));
      expect(offlineReport.status, equals(OfflineReportStatus.pending));
      expect(offlineReport.syncAttempts, equals(0));
    });

    test('OfflineReport copyWith creates a new instance with modified fields', () {
      final offlineReport = OfflineReport(
        reportData: {'category': 'Fire'},
        status: OfflineReportStatus.pending,
      );

      final updated = offlineReport.copyWith(
        status: OfflineReportStatus.synced,
        syncAttempts: 1,
      );

      expect(updated.id, equals(offlineReport.id));
      expect(updated.status, equals(OfflineReportStatus.synced));
      expect(updated.syncAttempts, equals(1));
      expect(offlineReport.status, equals(OfflineReportStatus.pending));
    });

    test('OfflineReport with no photos is valid', () {
      final offlineReport = OfflineReport(
        reportData: {'category': 'Fire'},
        photoFilePaths: [],
      );

      expect(offlineReport.photoFilePaths, isEmpty);
    });

    test('OfflineReport with multiple photos is valid', () {
      final offlineReport = OfflineReport(
        reportData: {'category': 'Fire'},
        photoFilePaths: [
          '/path/photo1.jpg',
          '/path/photo2.jpg',
          '/path/photo3.jpg',
        ],
      );

      expect(offlineReport.photoFilePaths, hasLength(3));
    });

    test('OfflineReport toString provides meaningful output', () {
      final offlineReport = OfflineReport(
        reportData: {'category': 'Fire'},
      );

      final toString = offlineReport.toString();

      expect(toString, contains('OfflineReport'));
      expect(toString, contains(offlineReport.id));
      expect(toString, contains('pending'));
    });
  });

  group('OfflineReportStatus Enum', () {
    test('OfflineReportStatus has three states', () {
      expect(OfflineReportStatus.values, hasLength(3));
    });

    test('OfflineReportStatus enum values are correct', () {
      expect(OfflineReportStatus.pending.name, equals('pending'));
      expect(OfflineReportStatus.synced.name, equals('synced'));
      expect(OfflineReportStatus.failed.name, equals('failed'));
    });
  });
}
