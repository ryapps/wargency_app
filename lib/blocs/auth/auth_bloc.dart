import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wargency_app/core/utils/logger.dart';
import '../../services/auth_service.dart';
import '../../services/cache_service.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// BLoC for managing authentication state and operations
/// Handles user registration, login, logout, and password recovery
/// Validates: Requirements 1, 2, 3, 4, 5, 46
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService = AuthService();
  final CacheService _cacheService = CacheService();
  late StreamSubscription<User?> _authStateSubscription;
  Timer? _sessionRefreshTimer;
  bool _initialAuthCheckComplete = false;

  AuthBloc() : super(const AuthInitial()) {
    // Register event handlers
    on<AuthCheckStatusRequested>(_onAuthCheckStatusRequested);
    on<AuthRegisterRequested>(_onAuthRegisterRequested);
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthGoogleSignInRequested>(_onAuthGoogleSignInRequested);
    on<AuthPasswordResetRequested>(_onAuthPasswordResetRequested);
    on<AuthConfirmPasswordResetRequested>(_onAuthConfirmPasswordResetRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthResendVerificationRequested>(_onAuthResendVerificationRequested);
    on<AuthSessionRefreshRequested>(_onAuthSessionRefreshRequested);

    // Listen to authentication state changes
    _initializeAuthListener();
  }

  /// Initialize listener for Firebase authentication state changes
  void _initializeAuthListener() {
    _authStateSubscription = _authService.authStateChanges.listen((user) {
      if (user != null) {
        emit(AuthAuthenticated(
          user: user,
          emailVerified: user.emailVerified,
        ));
        // Start session refresh timer when authenticated
        _startSessionRefreshTimer();
      } else {
        emit(const AuthUnauthenticated());
        // Cancel session refresh timer when unauthenticated
        _stopSessionRefreshTimer();
      }
    });
  }

  /// Start periodic session token refresh (every 55 minutes)
  /// Requirement 5: Session management - keep token valid
  void _startSessionRefreshTimer() {
    _sessionRefreshTimer?.cancel();
    _sessionRefreshTimer = Timer.periodic(
      const Duration(minutes: 55),
      (_) {
        add(const AuthSessionRefreshRequested());
      },
    );
  }

  /// Stop session refresh timer
  void _stopSessionRefreshTimer() {
    _sessionRefreshTimer?.cancel();
    _sessionRefreshTimer = null;
  }

  /// Handle check status event
  Future<void> _onAuthCheckStatusRequested(
    AuthCheckStatusRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Only show loading/splash screen on initial auth check
    if (!_initialAuthCheckComplete) {
      // Emit loading state to show splash screen
      emit(const AuthLoading());
      
      try {
        // Add a small delay to ensure splash screen is visible
        await Future.delayed(const Duration(milliseconds: 500));
        
        final user = _authService.currentUser;
        if (user != null) {
          emit(AuthAuthenticated(
            user: user,
            emailVerified: user.emailVerified,
          ));
        } else {
          emit(const AuthUnauthenticated());
        }
      } catch (e, stackTrace) {
        AppLogger.critical(
          LogTags.auth,
          'Error checking auth status',
          exception: e,
          stackTrace: stackTrace,
        );
        emit(AuthFailure(message: 'Failed to check authentication status'));
      } finally {
        _initialAuthCheckComplete = true;
      }
    }
  }

  /// Handle registration event
  Future<void> _onAuthRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Don't emit loading state - let UI handle loading state
    // This prevents showing splash screen during registration
    try {
      final result = await _authService.registerWithEmailAndPassword(
        email: event.email,
        password: event.password,
        displayName: event.displayName,
      );

      if (result.success) {
        emit(AuthRegistrationSuccess(
          message: 'Registration successful. Please verify your email.',
        ));
        // Emit verification required state after brief delay
        await Future.delayed(const Duration(milliseconds: 500));
        emit(AuthEmailVerificationRequired(email: event.email));
      } else {
        emit(AuthFailure(message: result.error ?? 'Registration failed'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error during registration',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Registration failed: ${e.toString()}'));
    }
  }

  /// Handle login event
  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Don't emit loading state - let UI handle loading state
    // This prevents showing splash screen during login
    try {
      final result = await _authService.loginWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      if (result.success && result.data != null) {
        emit(AuthAuthenticated(
          user: result.data!,
          emailVerified: result.data!.emailVerified,
        ));
      } else if (result.error?.contains('locked') ?? false) {
        // Extract lockout duration from error message if available
        emit(const AuthAccountLocked(
          message: 'Account locked due to too many login attempts',
          lockoutDurationMinutes: 15,
        ));
      } else {
        emit(AuthFailure(message: result.error ?? 'Login failed'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error during login',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Login failed: ${e.toString()}'));
    }
  }

  /// Handle Google Sign-In event
  Future<void> _onAuthGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    // Don't emit loading state - let UI handle loading state
    // This prevents showing splash screen during Google Sign-In
    try {
      final result = await _authService.signInWithGoogle();

      if (result.success && result.data != null) {
        emit(AuthAuthenticated(
          user: result.data!,
          emailVerified: result.data!.emailVerified,
        ));
      } else {
        emit(AuthFailure(message: result.error ?? 'Google Sign-In failed'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error during Google Sign-In',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Google Sign-In failed: ${e.toString()}'));
    }
  }

  /// Handle password reset request event
  Future<void> _onAuthPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final result = await _authService.sendPasswordResetEmail(event.email);

      if (result.success) {
        emit(AuthPasswordResetEmailSent(email: event.email));
      } else {
        emit(AuthFailure(message: result.error ?? 'Failed to send reset email'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error sending password reset email',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Failed to send reset email: ${e.toString()}'));
    }
  }

  /// Handle confirm password reset event
  Future<void> _onAuthConfirmPasswordResetRequested(
    AuthConfirmPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final result = await _authService.confirmPasswordReset(
        code: event.code,
        newPassword: event.newPassword,
      );

      if (result.success) {
        emit(const AuthPasswordResetSuccess());
        // Emit unauthenticated state so user needs to login with new password
        await Future.delayed(const Duration(milliseconds: 500));
        emit(const AuthUnauthenticated());
      } else {
        emit(AuthFailure(message: result.error ?? 'Password reset failed'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error confirming password reset',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Password reset failed: ${e.toString()}'));
    }
  }

  /// Handle logout event
  /// Requirement 5: Logout with cache clearing
  /// Requirement 46: Role-based access control - clear cached data on logout
  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      // Clear all cached data before logout
      await _clearSessionData();

      final result = await _authService.logout();

      if (result.success) {
        // Reset initial check flag so splash screen appears on next login
        _initialAuthCheckComplete = false;
        
        // Add small delay to ensure state change is processed
        await Future.delayed(const Duration(milliseconds: 100));
        
        emit(const AuthUnauthenticated());
      } else {
        emit(AuthFailure(message: result.error ?? 'Logout failed'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error during logout',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Logout failed: ${e.toString()}'));
    }
  }

  /// Clear all session and cached data
  /// Unsubscribe from listeners and clear Hive cache
  Future<void> _clearSessionData() async {
    try {
      AppLogger.info(LogTags.auth, 'Clearing session data...');

      // Stop session refresh timer
      _stopSessionRefreshTimer();

      // Clear all cached data
      await _cacheService.clearCache();

      AppLogger.info(LogTags.auth, 'Session data cleared successfully');
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.auth,
        'Error clearing session data',
        exception: e,
        stackTrace: stackTrace,
      );
      // Don't rethrow - logout should continue even if cache clear fails
    }
  }

  /// Handle resend email verification event
  Future<void> _onAuthResendVerificationRequested(
    AuthResendVerificationRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    try {
      final result = await _authService.resendEmailVerification();

      if (result.success) {
        emit(AuthRegistrationSuccess(
          message: 'Verification email sent. Check your inbox.',
        ));
      } else {
        emit(AuthFailure(message: result.error ?? 'Failed to resend verification'));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Error resending email verification',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(AuthFailure(message: 'Failed to resend verification: ${e.toString()}'));
    }
  }

  /// Handle session token refresh event
  /// Requirement 5: Session token refresh logic
  Future<void> _onAuthSessionRefreshRequested(
    AuthSessionRefreshRequested event,
    Emitter<AuthState> emit,
  ) async {
    try {
      AppLogger.info(LogTags.auth, 'Refreshing session token...');

      final user = _authService.currentUser;
      if (user != null) {
        // Force token refresh by getting a new one
        final newToken = await user.getIdToken(true);
        
        AppLogger.info(
          LogTags.auth,
          'Session token refreshed successfully',
        );

        // Emit authenticated state to confirm refresh
        emit(AuthAuthenticated(
          user: user,
          emailVerified: user.emailVerified,
        ));
      } else {
        // User is no longer authenticated
        emit(const AuthUnauthenticated());
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.auth,
        'Error refreshing session token',
        exception: e,
        stackTrace: stackTrace,
      );
      // Session refresh failure is not critical - app can continue
      // but will attempt refresh again in 55 minutes
    }
  }

  @override
  Future<void> close() {
    _authStateSubscription.cancel();
    _stopSessionRefreshTimer();
    return super.close();
  }
}
