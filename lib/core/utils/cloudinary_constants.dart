/// Cloudinary configuration constants and transformation presets
/// 
/// Defines standard transformations for different use cases:
/// - Thumbnails for lists (optimized for small screens)
/// - Medium images for detail screens
/// - Full-size images with quality optimization
/// - Special transformations for different report types

class CloudinaryConstants {
  /// Base Cloudinary upload URL
  static const String uploadUrl = 'https://api.cloudinary.com/v1_1';

  /// Folder structure for organizing reports
  /// Format: reports/{userId}/{reportId}
  static const String folderBase = 'reports';

  /// Upload presets
  static const String uploadPreset = 'wargency_reports';

  /// Resource type for uploads
  static const String resourceType = 'auto';

  /// Maximum file size before compression (in MB)
  static const int maxPhotoSizeMB = 5;

  /// Target file size after compression (in MB)
  static const int targetPhotoSizeMB = 2;

  /// MIME types for image uploads
  static const List<String> allowedMimeTypes = [
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/heic',
    'image/heif',
  ];

  /// Helper method to build folder path
  static String buildFolderPath({
    required String userId,
    required String reportId,
  }) {
    return '$folderBase/$userId/$reportId';
  }

  /// Helper method to build public ID
  static String buildPublicId({
    required String userId,
    required String reportId,
    required int timestamp,
  }) {
    return '${userId}_${reportId}_$timestamp';
  }

  /// Get appropriate transformation based on context
  static String getTransformation({
    required String context,
    String? customTransformations,
  }) {
    if (customTransformations != null) {
      return customTransformations;
    }

    switch (context) {
      case 'list_thumbnail':
        return CloudinaryTransformations.listThumbnail;
      case 'medium':
        return CloudinaryTransformations.mediumImage;
      case 'detail':
        return CloudinaryTransformations.detailImage;
      case 'full_quality':
        return CloudinaryTransformations.fullQuality;
      case 'avatar':
        return CloudinaryTransformations.avatarThumbnail;
      case 'comparison':
        return CloudinaryTransformations.comparisonImage;
      case 'mobile_optimized':
        return CloudinaryTransformations.mobileOptimized;
      case 'og_image':
        return CloudinaryTransformations.openGraphImage;
      default:
        return CloudinaryTransformations.detailImage;
    }
  }

  /// Validate MIME type
  static bool isValidMimeType(String mimeType) {
    return allowedMimeTypes.contains(mimeType.toLowerCase());
  }

  /// Validate file size (in bytes)
  static bool isValidFileSize(int sizeInBytes) {
    final sizeInMB = sizeInBytes / (1024 * 1024);
    return sizeInMB <= maxPhotoSizeMB;
  }

  /// Get recommended compression quality based on network type
  static int getCompressionQuality(String networkType) {
    switch (networkType) {
      case '2g':
        return 60;
      case '3g':
        return 70;
      case '4g':
        return 85;
      case '5g':
      case 'wifi':
        return 90;
      default:
        return 80;
    }
  }
}

/// Image transformation presets for different use cases
abstract class CloudinaryTransformations {
  /// Thumbnail for report list items
  /// - Dimensions: 300x300
  /// - Crop: Intelligent fill
  /// - Format: Auto (WebP for modern browsers)
  /// - Quality: Auto (50-80%)
  /// - Use case: Quick-loading list previews
  static const String listThumbnail = 'w_300,h_300,c_fill,q_auto,f_auto';

  /// Medium image for report preview or medium screens
  /// - Max width: 600px
  /// - Maintain aspect ratio
  /// - Format: Auto
  /// - Quality: Auto
  /// - Use case: Preview dialogs, tablet views
  static const String mediumImage = 'w_600,c_limit,q_auto,f_auto';

  /// Full image for detail screens
  /// - Max width: 1200px
  /// - Maintain aspect ratio
  /// - Format: Auto
  /// - Quality: Auto
  /// - Use case: Report detail view, high-resolution display
  static const String detailImage = 'w_1200,c_limit,q_auto,f_auto';

  /// High-quality image for archival or download
  /// - No size limit
  /// - Full quality
  /// - Original format or WebP
  /// - Use case: User download, admin records
  static const String fullQuality = 'q_100,f_auto';

  /// Avatar-sized thumbnail
  /// - Dimensions: 150x150
  /// - Square crop with gravity on face if detected
  /// - Use case: Officer/user profiles
  static const String avatarThumbnail = 'w_150,h_150,c_thumb,g_face,q_auto,f_auto';

  /// Before-after comparison transformation
  /// - Dimensions: 400x300 for side-by-side
  /// - Use case: Report evidence before/after
  static const String comparisonImage = 'w_400,h_300,c_fill,q_auto,f_auto';

  /// Mobile optimized (worst case slow network)
  /// - Max width: 200px
  /// - Heavily compressed
  /// - Use case: Fallback for 2G/3G connections
  static const String mobileOptimized = 'w_200,c_limit,q_60,f_auto';

  /// SEO-friendly open graph image
  /// - Dimensions: 1200x630 (standard OG size)
  /// - Use case: Social sharing
  static const String openGraphImage = 'w_1200,h_630,c_fill,q_auto,f_auto';
}

/// Image effect transformations
abstract class CloudinaryEffects {
  /// Convert to grayscale
  static const String grayscale = 'e_grayscale';

  /// Apply sepia tone
  static const String sepia = 'e_sepia';

  /// Increase contrast for better visibility
  static const String highContrast = 'e_contrast:50';

  /// Sharpen image details
  static const String sharpen = 'e_sharpen:300';

  /// Apply blur effect
  static const String blur = 'e_blur:300';

  /// Auto-enhance (improve colors, contrast)
  static const String autoEnhance = 'e_auto_color';
}

/// Rotation and flip transformations
abstract class CloudinaryOrientation {
  /// Auto-rotate based on EXIF data
  static const String autoRotate = 'a_auto';

  /// Horizontal flip
  static const String flipHorizontal = 'a_hflip';

  /// Vertical flip
  static const String flipVertical = 'a_vflip';
}

/// Tagging strategies for organizing uploads
abstract class CloudinaryTags {
  /// Base tags applied to all uploads
  static const List<String> allUploads = ['wargency', 'mobile-app'];

  /// Tags for citizen reports
  static const List<String> citizenReport = ['citizen-report', 'issue'];

  /// Tags for officer evidence
  static const List<String> officerEvidence = ['officer-evidence', 'verification'];

  /// Tags for administrative photos
  static const List<String> adminPhoto = ['admin', 'system'];
}

/// Configuration for different upload contexts
abstract class CloudinaryUploadContexts {
  /// Citizen creating a new report
  static const Map<String, dynamic> citizenReportUpload = {
    'eager': 'w_300,h_300,c_fill|w_800,c_limit', // Generate thumbnails
    'eager_async': true, // Process thumbnails asynchronously
    'auto_tagging': 0.5, // Auto-tag with 50% confidence
    'exif': false, // Remove EXIF for privacy
    'strip_profile': true, // Remove color profile
    'fetch_format': 'auto', // Auto determine best format
  };

  /// Officer uploading evidence photos
  static const Map<String, dynamic> officerEvidenceUpload = {
    'eager': 'w_600,c_limit|w_1200,c_limit', // Generate preview sizes
    'eager_async': true,
    'auto_tagging': 0.6, // Higher confidence for evidence
    'exif': true, // Keep EXIF for officer photos (location, time)
    'strip_profile': true,
    'fetch_format': 'auto',
  };
}

/// Error messages
abstract class CloudinaryErrorMessages {
  static const String invalidCredentials = 'Cloudinary credentials not configured';
  static const String uploadFailed = 'Photo upload failed. Please try again.';
  static const String deleteFailed = 'Photo deletion failed. Please try again.';
  static const String invalidFile = 'Invalid file format or size';
  static const String networkError = 'Network error. Please check your connection.';
  static const String invalidPublicId = 'Invalid photo identifier';
  static const String batchPartialFailure = 'Some photos failed to upload';
}

/// Success messages
abstract class CloudinarySuccessMessages {
  static const String uploadSuccess = 'Photo uploaded successfully';
  static const String deleteSuccess = 'Photo deleted successfully';
  static const String batchUploadSuccess = 'All photos uploaded successfully';
}

/// Retry configuration for failed uploads
abstract class CloudinaryRetryConfig {
  /// Maximum number of retry attempts
  static const int maxRetries = 3;

  /// Initial backoff in seconds
  static const int initialBackoffSeconds = 1;

  /// Maximum backoff in seconds
  static const int maxBackoffSeconds = 30;

  /// Backoff multiplier for exponential backoff
  static const double backoffMultiplier = 2.0;
}

/// Cloud optimization settings
abstract class CloudinaryCloudOptimization {
  /// Enable automatic format selection (JPEG, WebP, etc.)
  static const bool autoFormat = true;

  /// Enable automatic quality adjustment based on device
  static const bool autoQuality = true;

  /// Default quality level (1-100)
  static const int defaultQuality = 80;

  /// Quality for thumbnails
  static const int thumbnailQuality = 70;

  /// Quality for mobile devices
  static const int mobileQuality = 75;

  /// Quality for high-quality displays
  static const int hqQuality = 90;

  /// Enable responsive images
  static const bool responsiveImages = true;

  /// Enable progressive JPEG
  static const bool progressiveJpeg = true;
}

/// Performance metrics
abstract class CloudinaryPerformance {
  /// Target upload time for 2MB photo on 4G (in seconds)
  static const int targetUploadTime4G = 5;

  /// Target upload time for 2MB photo on 3G (in seconds)
  static const int targetUploadTime3G = 15;

  /// Cache duration for transformed images (in hours)
  static const int imageCacheDuration = 24;

  /// Thumbnail cache duration (in hours)
  static const int thumbnailCacheDuration = 72;
}
