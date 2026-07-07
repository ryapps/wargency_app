part of 'user_bloc.dart';

/// Base class for all user states
abstract class UserState extends Equatable {
  const UserState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class UserInitial extends UserState {
  const UserInitial();
}

/// Loading state
class UserLoading extends UserState {
  const UserLoading();
}

/// State when user data is loaded successfully
class UserLoaded extends UserState {
  final models.UserModel user;

  const UserLoaded({required this.user});

  @override
  List<Object> get props => [user.uid];
}

/// State when user data is being watched for real-time updates
class UserWatching extends UserState {
  final models.UserModel user;

  const UserWatching({required this.user});

  @override
  List<Object> get props => [user.uid];
}

/// State when user data fails to load
class UserFailure extends UserState {
  final String message;

  const UserFailure({required this.message});

  @override
  List<Object> get props => [message];
}

/// State when user is cleared (logged out)
class UserCleared extends UserState {
  const UserCleared();
}
