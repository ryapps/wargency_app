import 'constants.dart';

/// Utility class for form validation and business logic validation
class Validators {
  /// Validate email format
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return ValidationMessages.emailRequired;
    }
    
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9.!#$%&' '*+/=?^_`{|}~-]+@[a-zA-Z0-9]'
      r'(?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9]'
      r'(?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$',
    );
    
    if (!emailRegex.hasMatch(email)) {
      return ValidationMessages.invalidEmail;
    }
    
    return null;
  }

  /// Validate password strength
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return ValidationMessages.passwordRequired;
    }
    
    if (password.length < 8) {
      return ValidationMessages.passwordTooShort;
    }
    
    return null;
  }

  /// Validate password confirmation
  static String? validatePasswordMatch(String? password, String? confirmation) {
    if (password != confirmation) {
      return ValidationMessages.passwordMismatch;
    }
    return null;
  }

  /// Validate name field
  static String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return ValidationMessages.nameRequired;
    }
    
    if (name.length < 2) {
      return 'Name must be at least 2 characters';
    }
    
    return null;
  }

  /// Validate report category
  static String? validateCategory(String? category) {
    if (category == null || category.isEmpty) {
      return ValidationMessages.categoryRequired;
    }
    return null;
  }

  /// Validate report location
  static String? validateLocation(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) {
      return ValidationMessages.locationRequired;
    }
    return null;
  }

  /// Validate report description
  static String? validateDescription(String? description) {
    if (description == null || description.isEmpty) {
      return ValidationMessages.descriptionRequired;
    }
    
    if (description.length < 10) {
      return ValidationMessages.descriptionTooShort;
    }
    
    return null;
  }

  /// Validate photo list for maximum count
  static String? validatePhotoCount(List<dynamic>? photos) {
    if (photos != null && photos.length > 5) {
      return ValidationMessages.tooManyPhotos;
    }
    return null;
  }

  /// Validate photo size (in bytes)
  static String? validatePhotoSize(int sizeInBytes) {
    final maxSizeBytes = 5 * 1024 * 1024; // 5 MB
    if (sizeInBytes > maxSizeBytes) {
      return ValidationMessages.photoTooLarge;
    }
    return null;
  }

  /// Validate report title (optional field)
  static String? validateTitle(String? title) {
    if (title == null || title.isEmpty) {
      return null; // Optional field
    }
    
    if (title.length < 3) {
      return 'Title must be at least 3 characters';
    }
    
    if (title.length > 100) {
      return 'Title cannot exceed 100 characters';
    }
    
    return null;
  }

  /// Check if password meets minimum requirements (used for property testing)
  static bool isPasswordValid(String password) {
    return password.length >= 8;
  }

  /// Check if all required report fields are present
  static bool areReportFieldsValid(
    String? category,
    double? latitude,
    double? longitude,
    String? description,
    List<dynamic>? photos,
  ) {
    return category != null &&
        category.isNotEmpty &&
        latitude != null &&
        longitude != null &&
        description != null &&
        description.isNotEmpty &&
        (photos == null || photos.length <= 5);
  }
}
