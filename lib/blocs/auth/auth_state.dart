part of 'auth_bloc.dart';

/// Base class for all authentication states
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state when BLoC is created
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Loading state during authentication operations
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// State when user is authenticated
class AuthAuthenticated extends AuthState {
  final User user;
  final bool emailVerified;

  const AuthAuthenticated({
    required this.user,
    required this.emailVerified,
  });

  @override
  List<Object> get props => [user.uid, emailVerified];
}

/// State when user is not authenticated
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// State when authentication fails
class AuthFailure extends AuthState {
  final String message;

  const AuthFailure({required this.message});

  @override
  List<Object> get props => [message];
}

/// State after successful registration
class AuthRegistrationSuccess extends AuthState {
  final String message;

  const AuthRegistrationSuccess({required this.message});

  @override
  List<Object> get props => [message];
}

/// State when email verification needs to be completed
class AuthEmailVerificationRequired extends AuthState {
  final String email;

  const AuthEmailVerificationRequired({required this.email});

  @override
  List<Object> get props => [email];
}

/// State when password reset email is sent
class AuthPasswordResetEmailSent extends AuthState {
  final String email;

  const AuthPasswordResetEmailSent({required this.email});

  @override
  List<Object> get props => [email];
}

/// State when user account is locked due to too many login attempts
class AuthAccountLocked extends AuthState {
  final String message;
  final int lockoutDurationMinutes;

  const AuthAccountLocked({
    required this.message,
    required this.lockoutDurationMinutes,
  });

  @override
  List<Object> get props => [message, lockoutDurationMinutes];
}

/// State when password has been reset successfully
class AuthPasswordResetSuccess extends AuthState {
  const AuthPasswordResetSuccess();
}
