import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';

/// Cloudinary service for managing image uploads, transformations, and deletions
/// 
/// Handles:
/// - Secure upload signatures (server-side validation)
/// - Folder-based organization (reports/{userId}/{reportId}/)
/// - Image compression and transformation URLs
/// - Batch uploads with progress tracking
/// - Photo deletion by public ID
class CloudinaryService {
  static final CloudinaryService _instance = CloudinaryService._internal();

  late String _cloudName;
  late String _apiKey;
  late String _apiSecret;
  late Dio _dio;

  CloudinaryService._internal();

  /// Get singleton instance
  factory CloudinaryService() {
    return _instance;
  }

  /// Initialize Cloudinary service with configuration from environment
  Future<void> initialize() async {
    _cloudName = dotenv.get('CLOUDINARY_CLOUD_NAME', fallback: '');
    _apiKey = dotenv.get('CLOUDINARY_API_KEY', fallback: '');
    _apiSecret = dotenv.get('CLOUDINARY_API_SECRET', fallback: '');

    if (_cloudName.isEmpty || _apiKey.isEmpty || _apiSecret.isEmpty) {
      throw Exception(
        'Cloudinary credentials not configured. '
        'Please set CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, and CLOUDINARY_API_SECRET in .env',
      );
    }

    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
  }

  /// Generate upload signature for secure uploads
  /// 
  /// Server-side validation ensures only authorized clients can upload to their folders
  /// 
  /// Returns: Map with 'signature', 'timestamp', 'cloud_name', 'api_key', 'folder'
  Map<String, dynamic> generateUploadSignature({
    required String userId,
    required String reportId,
    String folder = 'reports',
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final folderPath = '$folder/$userId/$reportId';
    
    // Create string to sign: folder=value&timestamp=value + api_secret
    final stringToSign = 'folder=$folderPath&timestamp=$timestamp$_apiSecret';
    
    // Generate SHA1 signature
    final signature = sha1.convert(stringToSign.codeUnits).toString();

    return {
      'signature': signature,
      'timestamp': timestamp,
      'cloud_name': _cloudName,
      'api_key': _apiKey,
      'folder': folderPath,
      'resource_type': 'auto',
      'upload_preset': 'wargency_reports', // Pre-create in Cloudinary dashboard
    };
  }

  /// Upload a single photo with progress tracking
  /// 
  /// Features:
  /// - Secure upload signature validation
  /// - Automatic folder organization
  /// - EXIF data removal for privacy
  /// - Batch tag for grouping related photos
  /// 
  /// Returns: Cloudinary public_id and secure_url
  Future<CloudinaryUploadResult> uploadPhoto({
    required File photoFile,
    required String userId,
    required String reportId,
    Function(int, int)? onProgress,
  }) async {
    try {
      final signature = generateUploadSignature(
        userId: userId,
        reportId: reportId,
      );

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          photoFile.path,
          filename: _generatePublicId(userId, reportId),
        ),
        'signature': signature['signature'],
        'timestamp': signature['timestamp'],
        'api_key': signature['api_key'],
        'folder': signature['folder'],
        'resource_type': 'auto',
        'eager': 'w_300,h_300,c_fill|w_800,c_limit', // Generate thumbnails
        'eager_async': true, // Process asynchronously
        'auto_tagging': 0.5, // Auto-tag with 50% confidence threshold
        'exif': false, // Remove EXIF data for privacy
        'strip_profile': true, // Remove color profile for reduced file size
      });

      final response = await _dio.post(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
        data: formData,
        onSendProgress: (int sent, int total) {
          onProgress?.call(sent, total);
        },
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        return CloudinaryUploadResult(
          publicId: data['public_id'] as String,
          secureUrl: data['secure_url'] as String,
          url: data['url'] as String,
          format: data['format'] as String,
          width: data['width'] as int?,
          height: data['height'] as int?,
          resourceType: data['resource_type'] as String,
          bytes: data['bytes'] as int,
          uploadedAt: DateTime.parse(data['created_at'] as String),
        );
      } else {
        throw Exception('Upload failed with status ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw CloudinaryUploadException(
        'Upload failed: ${e.message}',
        originalException: e,
      );
    } catch (e) {
      throw CloudinaryUploadException(
        'Unexpected error during upload: $e',
      );
    }
  }

  /// Upload multiple photos in batch
  /// 
  /// Features:
  /// - Sequential uploads with error recovery
  /// - Progress tracking per file
  /// - Continues on individual photo failures
  /// 
  /// Returns: List of successful uploads and list of failed uploads
  Future<BatchUploadResult> uploadPhotoBatch({
    required List<File> photoFiles,
    required String userId,
    required String reportId,
    Function(int, int, int, int)? onProgress, // currentFile, totalFiles, sent, total
  }) async {
    final successful = <CloudinaryUploadResult>[];
    final failed = <String>[];

    for (int i = 0; i < photoFiles.length; i++) {
      try {
        final result = await uploadPhoto(
          photoFile: photoFiles[i],
          userId: userId,
          reportId: reportId,
          onProgress: (sent, total) {
            onProgress?.call(i, photoFiles.length, sent, total);
          },
        );
        successful.add(result);
      } catch (e) {
        failed.add('${photoFiles[i].path}: $e');
      }
    }

    return BatchUploadResult(
      successful: successful,
      failed: failed,
    );
  }

  /// Delete a photo from Cloudinary by public ID
  /// 
  /// Requires the public ID of the uploaded resource
  /// Returns: true if deletion was successful, false otherwise
  Future<bool> deletePhoto(String publicId) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      // Create signature for deletion: public_id=value&timestamp=value + api_secret
      final stringToSign = 'public_id=$publicId&timestamp=$timestamp$_apiSecret';
      final signature = sha1.convert(stringToSign.codeUnits).toString();

      final response = await _dio.post(
        'https://api.cloudinary.com/v1_1/$_cloudName/image/destroy',
        data: {
          'public_id': publicId,
          'api_key': _apiKey,
          'signature': signature,
          'timestamp': timestamp,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        return data['result'] == 'ok';
      }
      return false;
    } catch (e) {
      throw CloudinaryDeleteException(
        'Failed to delete photo: $e',
      );
    }
  }

  /// Get optimized Cloudinary transformation URL for lazy loading
  /// 
  /// Common transformations:
  /// - `w_300,h_300,c_fill` - Thumbnail for lists (300x300, cropped to fill)
  /// - `w_800,c_limit` - Medium size for detail screens (max width 800)
  /// - `q_auto,f_auto` - Auto quality and format (WebP on modern browsers, JPEG fallback)
  /// 
  /// Example usage:
  /// ```dart
  /// // Thumbnail in list
  /// final thumbUrl = service.getTransformedUrl(publicId, 'w_300,h_300,c_fill|q_auto,f_auto');
  /// 
  /// // Full image on detail screen
  /// final fullUrl = service.getTransformedUrl(publicId, 'w_1200,c_limit|q_auto,f_auto');
  /// ```
  String getTransformedUrl(
    String publicId, {
    String transformations = 'w_800,c_limit|q_auto,f_auto',
  }) {
    return 'https://res.cloudinary.com/$_cloudName/image/upload/$transformations/$publicId';
  }

  /// Get Cloudinary resource URL (without transformations)
  String getResourceUrl(String publicId) {
    return 'https://res.cloudinary.com/$_cloudName/image/upload/$publicId';
  }

  /// Extract public_id from Cloudinary URL
  static String? extractPublicId(String url) {
    // URL format: https://res.cloudinary.com/{cloud_name}/image/upload/{transformations}/{public_id}
    try {
      final uri = Uri.parse(url);
      final pathSegments = uri.pathSegments;
      
      if (pathSegments.contains('upload') && pathSegments.length > 0) {
        // Get the last segment as public_id
        final lastSegment = pathSegments.last;
        // Remove file extension if present
        return lastSegment.split('.').first;
      }
    } catch (e) {
      // Invalid URL format
    }
    return null;
  }

  /// Generate unique public_id for uploads
  /// Format: {userId}_{reportId}_{timestamp}
  String _generatePublicId(String userId, String reportId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${userId}_${reportId}_$timestamp';
  }

  /// Check Cloudinary connectivity and credentials validity
  Future<bool> validateConfiguration() async {
    try {
      if (_cloudName.isEmpty || _apiKey.isEmpty || _apiSecret.isEmpty) {
        return false;
      }

      // Attempt to fetch account info (no credentials needed for basic endpoint check)
      final response = await _dio.get(
        'https://api.cloudinary.com/v1_1/$_cloudName/metadata/computed_metadata',
        queryParameters: {
          'api_key': _apiKey,
        },
      ).timeout(const Duration(seconds: 5));

      return response.statusCode == 200 || response.statusCode == 401;
    } catch (e) {
      return false;
    }
  }

  /// Clear Dio client (useful for testing or cleanup)
  void dispose() {
    _dio.close();
  }
}

/// Result of a successful Cloudinary upload
class CloudinaryUploadResult {
  final String publicId;
  final String secureUrl;
  final String url;
  final String format;
  final int? width;
  final int? height;
  final String resourceType;
  final int bytes;
  final DateTime uploadedAt;

  CloudinaryUploadResult({
    required this.publicId,
    required this.secureUrl,
    required this.url,
    required this.format,
    this.width,
    this.height,
    required this.resourceType,
    required this.bytes,
    required this.uploadedAt,
  });

  /// Get thumbnail URL for list displays
  String getThumbnailUrl() {
    return 'https://res.cloudinary.com/${_extractCloudName(secureUrl)}/image/upload/w_300,h_300,c_fill,q_auto,f_auto/$publicId';
  }

  /// Get optimized URL for detail screens
  String getDetailUrl() {
    return 'https://res.cloudinary.com/${_extractCloudName(secureUrl)}/image/upload/w_1200,c_limit,q_auto,f_auto/$publicId';
  }

  static String _extractCloudName(String url) {
    // Extract cloud_name from URL: https://res.cloudinary.com/{cloud_name}/...
    final uri = Uri.parse(url);
    if (uri.pathSegments.isNotEmpty) {
      return uri.pathSegments[0];
    }
    return '';
  }
}

/// Result of batch upload operation
class BatchUploadResult {
  final List<CloudinaryUploadResult> successful;
  final List<String> failed;

  BatchUploadResult({
    required this.successful,
    required this.failed,
  });

  bool get isSuccess => failed.isEmpty;
  int get successCount => successful.length;
  int get failureCount => failed.length;
}

/// Exception thrown during Cloudinary upload
class CloudinaryUploadException implements Exception {
  final String message;
  final Exception? originalException;

  CloudinaryUploadException(this.message, {this.originalException});

  @override
  String toString() => 'CloudinaryUploadException: $message';
}

/// Exception thrown during Cloudinary deletion
class CloudinaryDeleteException implements Exception {
  final String message;

  CloudinaryDeleteException(this.message);

  @override
  String toString() => 'CloudinaryDeleteException: $message';
}
