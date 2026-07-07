/// Application-wide constants and enums
library;

// Report status enum
enum ReportStatus {
  pending,
  verified,
  inProgress,
  resolved,
  closed;

  String get value => name.replaceAll(RegExp(r'(?<=[a-z])(?=[A-Z])'), ' ')
      .replaceFirst(name[0], name[0].toUpperCase());

  static ReportStatus fromString(String status) {
    return ReportStatus.values.firstWhere(
      (e) => e.name == status.toLowerCase(),
      orElse: () => ReportStatus.pending,
    );
  }
}

// User roles enum
enum UserRole {
  citizen,
  officer,
  admin;

  String get value => name[0].toUpperCase() + name.substring(1);

  static UserRole fromString(String role) {
    return UserRole.values.firstWhere(
      (e) => e.name == role.toLowerCase(),
      orElse: () => UserRole.citizen,
    );
  }
}

// Notification types enum
enum NotificationType {
  reportStatusChange,
  newReport,
  criticalAlert;

  static NotificationType fromString(String type) {
    return NotificationType.values.firstWhere(
      (e) => e.name == type,
      orElse: () => NotificationType.reportStatusChange,
    );
  }
}

/// Firestore collection names
class CollectionNames {
  static const String users = 'users';
  static const String reports = 'reports';
  static const String categories = 'categories';
  static const String notifications = 'notifications';
  static const String auditLogs = 'audit_logs';
}

/// Common error messages
class ErrorMessages {
  static const String unknownError = 'An unknown error occurred';
  static const String networkError = 'Network connection error';
  static const String firebaseError = 'Firebase error occurred';
  static const String authenticationError = 'Authentication failed';
  static const String authorizationError = 'You do not have permission for this action';
  static const String validationError = 'Please check your input';
  static const String locationError = 'Unable to get location';
  static const String cameraError = 'Unable to access camera';
  static const String photoUploadError = 'Failed to upload photo';
  static const String reportCreationError = 'Failed to create report';
  static const String notFoundError = 'Resource not found';
}

/// Success messages
class SuccessMessages {
  static const String reportCreated = 'Report created successfully';
  static const String reportUpdated = 'Report updated successfully';
  static const String reportDeleted = 'Report deleted successfully';
  static const String reportVerified = 'Report verified successfully';
  static const String photoUploaded = 'Photo uploaded successfully';
  static const String logoutSuccess = 'Logged out successfully';
  static const String passwordReset = 'Password reset email sent';
}

/// Validation messages
class ValidationMessages {
  static const String emailRequired = 'Email is required';
  static const String invalidEmail = 'Please enter a valid email';
  static const String passwordRequired = 'Password is required';
  static const String passwordTooShort = 'Password must be at least 8 characters';
  static const String passwordMismatch = 'Passwords do not match';
  static const String nameRequired = 'Name is required';
  static const String categoryRequired = 'Please select a category';
  static const String locationRequired = 'Location is required';
  static const String descriptionRequired = 'Description is required';
  static const String descriptionTooShort = 'Description must be at least 10 characters';
  static const String tooManyPhotos = 'Maximum 5 photos allowed';
  static const String photoTooLarge = 'Photo size exceeds 5MB limit';
}

/// Asset paths (for future use with image assets)
class AssetPaths {
  static const String defaultAvatar = 'assets/images/default_avatar.png';
  static const String logoLight = 'assets/images/logo_light.png';
  static const String logoDark = 'assets/images/logo_dark.png';
}

/// Cloudinary transformation presets
class CloudinaryTransformations {
  static const String thumbnailUrl = 'w_300,h_300,c_fill,q_auto:eco';
  static const String listViewUrl = 'w_500,h_500,c_fill,q_auto:eco';
  static const String detailViewUrl = 'w_1200,h_1200,c_limit,q_auto:best';
  static const String profilePhotoUrl = 'w_200,h_200,c_fill,r_max,q_auto:eco';
}

/// Default constants
class DefaultConstants {
  static const int defaultPhotoQuality = 85;
  static const int defaultImageQuality = 90;
  static const int maxCacheSize = 1000; // Number of items in cache
  static const int backgroundTaskInterval = 300; // seconds (5 minutes)
}

/// Status workflow transitions
class StatusWorkflow {
  static const Map<ReportStatus, List<ReportStatus>> validTransitions = {
    ReportStatus.pending: [ReportStatus.verified],
    ReportStatus.verified: [ReportStatus.inProgress],
    ReportStatus.inProgress: [ReportStatus.resolved],
    ReportStatus.resolved: [ReportStatus.closed],
    ReportStatus.closed: [],
  };

  static bool isValidTransition(
    ReportStatus fromStatus,
    ReportStatus toStatus,
  ) {
    return validTransitions[fromStatus]?.contains(toStatus) ?? false;
  }
}
