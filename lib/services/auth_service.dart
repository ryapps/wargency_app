import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:wargency_app/core/utils/logger.dart';
import '../config/app_config.dart';
import '../repositories/user_repository.dart';

/// Result wrapper for auth operations
class AuthResult<T> {
  final T? data;
  final String? error;
  final bool success;

  AuthResult({this.data, this.error, required this.success});

  factory AuthResult.success(T data) => AuthResult(data: data, success: true);
  factory AuthResult.failure(String error) =>
      AuthResult(error: error, success: false);
}

/// Tracks login attempts for rate limiting
class _LoginAttempt {
  int attemptCount = 0;
  DateTime? lockedUntil;

  bool get isLocked =>
      lockedUntil != null && DateTime.now().isBefore(lockedUntil!);
}

/// Firebase Authentication Service
/// Handles user registration, login, logout, password recovery, and Google Sign-In
class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal();

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  late final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  final UserRepository _userRepository = UserRepository();

  // Cache for login attempts tracking
  final Map<String, _LoginAttempt> _loginAttempts = {};

  /// Get current authenticated user
  User? get currentUser => _firebaseAuth.currentUser;

  /// Stream of authentication state changes
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Check if user is authenticated
  bool get isAuthenticated => _firebaseAuth.currentUser != null;

  /// Check if current user's email is verified
  bool get isEmailVerified => _firebaseAuth.currentUser?.emailVerified ?? false;

  Future<void> initializeGoogleSignIn() async {
  final clientId = dotenv.env['GOOGLE_SIGN_IN_CLIENT_ID'];

  debugPrint("SERVER CLIENT ID = $clientId");

  await _googleSignIn.initialize(
    serverClientId: clientId,
  );
}

  /// Register user with email and password
  /// Enforces minimum 8-character password and validates email format
  /// Sends verification email after successful registration
  Future<AuthResult<User>> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      AppLogger.info(LogTags.auth, 'Registering user with email: $email');

      // Validate email format
      if (!_isValidEmail(email)) {
        return AuthResult.failure('Please enter a valid email address');
      }

      // Validate password length
      if (password.length < AppConfig.passwordMinLength) {
        return AuthResult.failure(
          'Password must be at least ${AppConfig.passwordMinLength} characters',
        );
      }

      // Create user account
      UserCredential userCredential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);

      User user = userCredential.user!;

      // Update user profile
      await user.updateDisplayName(displayName);
      await user.reload();

      // Create user document in Firestore
      await _createUserDocument(user, email);

      // Send verification email
      await sendEmailVerification(user);

      AppLogger.info(LogTags.auth, 'User registered successfully: ${user.uid}');

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      final errorMessage = _mapAuthException(e);
      AppLogger.error(
        LogTags.auth,
        'Registration failed: $errorMessage',
        exception: e,
      );
      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Unexpected error during registration',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure('Registration failed. Please try again.');
    }
  }

  /// Login user with email and password
  /// Enforces rate limiting: 5 failed attempts in 15 minutes
  Future<AuthResult<User>> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      // Check rate limiting
      final loginAttempt = _loginAttempts[email] ?? _LoginAttempt();
      _loginAttempts[email] = loginAttempt;

      if (loginAttempt.isLocked) {
        final remainingTime = loginAttempt.lockedUntil!
            .difference(DateTime.now())
            .inSeconds;
        return AuthResult.failure(
          'Too many login attempts. Please try again in $remainingTime seconds.',
        );
      }

      AppLogger.info(LogTags.auth, 'Attempting login for email: $email');

      UserCredential userCredential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);

      // Reset login attempts on success
      _loginAttempts.remove(email);

      User user = userCredential.user!;

      AppLogger.info(LogTags.auth, 'User logged in successfully: ${user.uid}');

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      // Track failed login attempts
      final loginAttempt = _loginAttempts[email] ?? _LoginAttempt();
      loginAttempt.attemptCount++;

      if (loginAttempt.attemptCount >= AppConfig.maxLoginAttempts) {
        // Lock account for configured duration
        loginAttempt.lockedUntil = DateTime.now().add(
          Duration(minutes: AppConfig.loginLockoutMinutes),
        );
        _loginAttempts[email] = loginAttempt;

        AppLogger.warning(
          LogTags.auth,
          'Account locked due to too many login attempts: $email',
        );

        return AuthResult.failure(
          'Account locked due to too many login attempts. '
          'Please try again in ${AppConfig.loginLockoutMinutes} minutes.',
        );
      }

      _loginAttempts[email] = loginAttempt;
      final errorMessage = _mapAuthException(e);

      AppLogger.error(
        LogTags.auth,
        'Login failed: $errorMessage (Attempt ${loginAttempt.attemptCount}/${AppConfig.maxLoginAttempts})',
        exception: e,
      );

      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Unexpected error during login',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure('Login failed. Please try again.');
    }
  }

  /// Sign in with Google
  /// Creates user document if first-time Google sign-in
  Future<AuthResult<User>> signInWithGoogle() async {
    try {
      AppLogger.info(LogTags.auth, 'Initiating Google Sign-In');

      // Disconnect first to ensure fresh login
      const scopes = [
        'https://www.googleapis.com/auth/userinfo.email',
        'https://www.googleapis.com/auth/userinfo.profile',
        'openid',
      ];

      // Use signIn() instead of authenticate() to handle backgrounding better
      final GoogleSignInAccount? googleUser = await _googleSignIn.authenticate(
        scopeHint: scopes,
      );
      final googleAuthorization = await googleUser?.authorizationClient
          .authorizationForScopes(scopes);

      if (googleUser == null) {
        // User cancelled the sign-in
        return AuthResult.failure('Google Sign-In was cancelled');
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
        accessToken: googleAuthorization?.accessToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final user = userCredential.user!;

      // Create user document if new user
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        await _createUserDocument(user, user.email ?? '');
      }

      AppLogger.info(
        LogTags.auth,
        'Google Sign-In successful for user: ${user.uid}',
      );

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e, stackTrace) {
      AppLogger.error(
        LogTags.auth,
        'Firebase Auth Error during Google Sign-In: ${e.code}',
        exception: e,
        stackTrace: stackTrace,
      );

      String errorMessage = 'Google Sign-In failed';
      if (e.code == 'account-exists-with-different-credential') {
        errorMessage = 'An account already exists with this email';
      } else if (e.code == 'invalid-credential') {
        errorMessage = 'Invalid credentials. Please try again';
      }

      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Google Sign-In failed',
        exception: e,
        stackTrace: stackTrace,
      );

      // Handle specific Google Sign-In exceptions
      String errorMessage = 'Google Sign-In failed. Please try again.';
      if (e.toString().contains('Account reauth failed')) {
        errorMessage = 'Authentication was interrupted. Please try again.';
      } else if (e.toString().contains('Network error')) {
        errorMessage = 'Network error. Please check your connection.';
      }

      return AuthResult.failure(errorMessage);
    }
  }

  /// Send password reset email
  /// Password reset link expires in 1 hour (Firebase default)
  Future<AuthResult<void>> sendPasswordResetEmail(String email) async {
    try {
      AppLogger.info(LogTags.auth, 'Sending password reset email to: $email');

      await _firebaseAuth.sendPasswordResetEmail(email: email);

      AppLogger.info(LogTags.auth, 'Password reset email sent to: $email');

      return AuthResult.success(null);
    } on FirebaseAuthException catch (e) {
      final errorMessage = _mapAuthException(e);
      AppLogger.error(
        LogTags.auth,
        'Failed to send password reset email: $errorMessage',
        exception: e,
      );
      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Unexpected error sending password reset email',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure(
        'Failed to send reset email. Please try again.',
      );
    }
  }

  /// Confirm password reset with code and new password
  /// Password reset code must be from email sent within 1 hour
  Future<AuthResult<void>> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) async {
    try {
      // Validate new password
      if (newPassword.length < AppConfig.passwordMinLength) {
        return AuthResult.failure(
          'Password must be at least ${AppConfig.passwordMinLength} characters',
        );
      }

      AppLogger.info(LogTags.auth, 'Confirming password reset');

      await _firebaseAuth.confirmPasswordReset(
        code: code,
        newPassword: newPassword,
      );

      AppLogger.info(LogTags.auth, 'Password reset successful');

      return AuthResult.success(null);
    } on FirebaseAuthException catch (e) {
      final errorMessage = _mapAuthException(e);
      AppLogger.error(
        LogTags.auth,
        'Password reset confirmation failed: $errorMessage',
        exception: e,
      );
      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Unexpected error confirming password reset',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure('Password reset failed. Please try again.');
    }
  }

  /// Send email verification
  /// Verification email expires in 24 hours (Firebase default)
  Future<void> sendEmailVerification(User user) async {
    try {
      if (!user.emailVerified) {
        AppLogger.info(
          LogTags.auth,
          'Sending email verification to: ${user.email}',
        );

        await user.sendEmailVerification();

        AppLogger.info(
          LogTags.auth,
          'Email verification sent to: ${user.email}',
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.auth,
        'Failed to send email verification',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Resend email verification to current user
  Future<AuthResult<void>> resendEmailVerification() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        return AuthResult.failure('No user logged in');
      }

      AppLogger.info(
        LogTags.auth,
        'Resending email verification to: ${user.email}',
      );

      await user.sendEmailVerification();

      AppLogger.info(
        LogTags.auth,
        'Email verification resent to: ${user.email}',
      );

      return AuthResult.success(null);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Failed to resend email verification',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure(
        'Failed to resend verification email. Please try again.',
      );
    }
  }

  /// Sign out current user and disconnect Google Sign-In
  Future<AuthResult<void>> logout() async {
    try {
      AppLogger.info(
        LogTags.auth,
        'Logging out user: ${_firebaseAuth.currentUser?.uid}',
      );

      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();

      AppLogger.info(LogTags.auth, 'User logged out successfully');

      return AuthResult.success(null);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Logout failed',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure('Logout failed. Please try again.');
    }
  }

  /// Delete current user account
  /// Note: User may need to re-authenticate for security
  Future<AuthResult<void>> deleteAccount() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        return AuthResult.failure('No user logged in');
      }

      AppLogger.info(LogTags.auth, 'Deleting user account: ${user.uid}');

      // Delete user document from Firestore
      await _userRepository.deleteUser(user.uid);

      // Delete Firebase Auth user
      await user.delete();

      AppLogger.info(LogTags.auth, 'User account deleted successfully');

      return AuthResult.success(null);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return AuthResult.failure(
          'Please log in again before deleting your account',
        );
      }
      final errorMessage = _mapAuthException(e);
      AppLogger.error(
        LogTags.auth,
        'Failed to delete account: $errorMessage',
        exception: e,
      );
      return AuthResult.failure(errorMessage);
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.auth,
        'Unexpected error deleting account',
        exception: e,
        stackTrace: stackTrace,
      );
      return AuthResult.failure('Failed to delete account. Please try again.');
    }
  }

  /// Create user document in Firestore after authentication
  Future<void> _createUserDocument(User user, String email) async {
    try {
      await _userRepository.createUser(
        uid: user.uid,
        email: email,
        displayName: user.displayName ?? 'User',
        profilePhotoUrl: user.photoURL,
        role: 'citizen', // Default role for new users
      );

      AppLogger.info(
        LogTags.firestore,
        'User document created in Firestore: ${user.uid}',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Failed to create user document',
        exception: e,
        stackTrace: stackTrace,
      );
      // Don't rethrow - user is created, only Firestore document failed
    }
  }

  /// Map Firebase Auth exceptions to user-friendly messages
  String _mapAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'Password is too weak. Please use a stronger password.';
      case 'email-already-in-use':
        return 'Email address is already registered.';
      case 'invalid-email':
        return 'Email address is invalid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-credential':
        return 'Invalid credentials.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'too-many-requests':
        return 'Too many requests. Please try again later.';
      case 'invalid-verification-code':
        return 'Invalid verification code. Please check your email.';
      case 'expired-action-code':
        return 'Verification link has expired. Please request a new one.';
      default:
        return 'Authentication error: ${e.message}';
    }
  }

  /// Validate email format
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    return emailRegex.hasMatch(email);
  }
}
