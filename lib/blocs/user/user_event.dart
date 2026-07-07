part of 'user_bloc.dart';

/// Base class for all user events
abstract class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load user data from Firestore
class UserLoadRequested extends UserEvent {
  final String uid;

  const UserLoadRequested({required this.uid});

  @override
  List<Object> get props => [uid];
}

/// Event to watch user data for real-time updates
class UserWatchRequested extends UserEvent {
  final String uid;

  const UserWatchRequested({required this.uid});

  @override
  List<Object> get props => [uid];
}

/// Event to update user profile
class UserProfileUpdateRequested extends UserEvent {
  final String uid;
  final String? displayName;
  final String? profilePhotoUrl;

  const UserProfileUpdateRequested({
    required this.uid,
    this.displayName,
    this.profilePhotoUrl,
  });

  @override
  List<Object?> get props => [uid, displayName, profilePhotoUrl];
}

/// Event to clear user data when logging out
class UserClearRequested extends UserEvent {
  const UserClearRequested();
}

/// Internal event to handle received user data from watch subscription
class UserDataReceived extends UserEvent {
  final models.UserModel user;

  const UserDataReceived({required this.user});

  @override
  List<Object> get props => [user.uid];
}

/// Internal event to handle deleted user data
class UserDataDeleted extends UserEvent {
  const UserDataDeleted();
}
