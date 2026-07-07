import 'package:flutter/material.dart';
import 'package:wargency_app/core/utils/logger.dart';

/// Configuration for BLoC listeners that handle state changes
/// Implements Requirements: 1, 2, 3, 4, 5, 46
/// - Requirement 5: Session management - logout with cache clearing
/// - Requirement 46: Role-based access control - user role management
class BlocListenersConfig {
  /// Configure all BLoC listeners for the app
  /// Should be called in the app widget tree after BLoCs are provided
  /// Note: This method is deprecated. Use BlocListener widgets in the widget tree instead.
  /// This is kept for backwards compatibility but should be replaced with proper BlocListener widgets.
  @Deprecated('Use BlocListener widgets in widget tree instead')
  static void configureListeners(BuildContext context) {
    // This method is deprecated and should not be called anymore
    // BLocListeners should be configured in the widget tree instead
    AppLogger.warning(
      LogTags.bloc,
      'BlocListenersConfig.configureListeners is deprecated. Use BlocListener widgets instead.',
    );
  }

  /// Configure AuthBloc listener for authentication state changes
  /// Handles:
  /// - Loading state display
  /// - Authentication success/failure
  /// - Account lockout (rate limiting)
  /// - Email verification requirement
  @Deprecated('Use BlocListener widget in widget tree instead')
  static void _configureAuthBlocListener(BuildContext context) {
    // Deprecated - not used anymore
  }

  /// Configure UserBloc listener for user data state changes
  /// Handles:
  /// - User data loading
  /// - Role changes (citizen to officer/admin)
  /// - User profile updates
  /// - User data cleared on logout
  @Deprecated('Use BlocListener widget in widget tree instead')
  static void _configureUserBlocListener(BuildContext context) {
    // Deprecated - not used anymore
  }

  /// Handle role-based access control
  /// Requirement 46: Role-based access control implementation
  /// - Citizen: Can create reports, view nearby reports, upvote
  /// - Officer: Can verify reports, update status, add notes
  /// - Admin: Can manage users, categories, and analytics
  @Deprecated('Use BlocListener widget in widget tree instead')
  static void _handleRoleBasedAccess(BuildContext context, String role) {
    // Deprecated - not used anymore
  }
}
