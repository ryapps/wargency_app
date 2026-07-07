import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:wargency_app/core/utils/logger.dart';
import '../../models/user_model.dart' as models;
import '../../repositories/user_repository.dart';

part 'user_event.dart';
part 'user_state.dart';

/// BLoC for managing user data and role information
/// Handles loading user data from Firestore and role-based access control
/// Validates: Requirements 1, 46 (role-based access control)
class UserBloc extends Bloc<UserEvent, UserState> {
  final UserRepository _userRepository = UserRepository();
  StreamSubscription<models.UserModel?>? _userWatchSubscription;

  UserBloc() : super(const UserInitial()) {
    on<UserLoadRequested>(_onUserLoadRequested);
    on<UserWatchRequested>(_onUserWatchRequested);
    on<UserProfileUpdateRequested>(_onUserProfileUpdateRequested);
    on<UserClearRequested>(_onUserClearRequested);
    on<UserDataReceived>(_onUserDataReceived);
    on<UserDataDeleted>(_onUserDataDeleted);
  }

  /// Handle load user data event
  Future<void> _onUserLoadRequested(
    UserLoadRequested event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      AppLogger.info(
        LogTags.firestore,
        'Loading user data for UID: ${event.uid}',
      );

      final user = await _userRepository.getUserById(event.uid);

      if (user != null) {
        emit(UserLoaded(user: user));

        AppLogger.info(
          LogTags.firestore,
          'User data loaded: ${user.displayName} (${user.role})',
        );
      } else {
        emit(const UserFailure(
          message: 'User not found',
        ));
      }
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.firestore,
        'Error loading user data',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(UserFailure(
        message: 'Failed to load user data: ${e.toString()}',
      ));
    }
  }

  /// Handle watch user data for real-time updates
  /// Requirement 46: Role-based access control - watch for role changes
  Future<void> _onUserWatchRequested(
    UserWatchRequested event,
    Emitter<UserState> emit,
  ) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'Watching user data for UID: ${event.uid}',
      );

      // Cancel previous subscription if exists
      await _userWatchSubscription?.cancel();

      // First load the user
      final user = await _userRepository.getUserById(event.uid);

      if (user == null) {
        emit(const UserFailure(message: 'User not found'));
        return;
      }

      emit(UserWatching(user: user));

      // Then listen for changes
      _userWatchSubscription = _userRepository.watchUser(event.uid).listen(
        (watchedUser) {
          if (watchedUser != null) {
            add(UserDataReceived(user: watchedUser));
          } else {
            add(const UserDataDeleted());
          }
        },
        onError: (error, stackTrace) {
          AppLogger.error(
            LogTags.firestore,
            'Error watching user data',
            exception: error,
            stackTrace: stackTrace,
          );
          emit(UserFailure(
            message: 'Error watching user data: ${error.toString()}',
          ));
        },
      );
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.firestore,
        'Error setting up user watch',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(UserFailure(
        message: 'Failed to watch user data: ${e.toString()}',
      ));
    }
  }

  /// Handle user profile update event
  Future<void> _onUserProfileUpdateRequested(
    UserProfileUpdateRequested event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      await _userRepository.updateUser(
        event.uid,
        displayName: event.displayName,
        profilePhotoUrl: event.profilePhotoUrl,
      );

      AppLogger.info(
        LogTags.firestore,
        'User profile updated: ${event.uid}',
      );

      // Reload user data
      add(UserLoadRequested(uid: event.uid));
    } catch (e, stackTrace) {
      AppLogger.critical(
        LogTags.firestore,
        'Error updating user profile',
        exception: e,
        stackTrace: stackTrace,
      );
      emit(UserFailure(
        message: 'Failed to update profile: ${e.toString()}',
      ));
    }
  }

  /// Handle clear user data event
  /// Called when user logs out to clear cached user data
  Future<void> _onUserClearRequested(
    UserClearRequested event,
    Emitter<UserState> emit,
  ) async {
    try {
      AppLogger.info(LogTags.firestore, 'Clearing user data...');

      // Cancel watch subscription
      await _userWatchSubscription?.cancel();
      _userWatchSubscription = null;

      emit(const UserCleared());
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Error clearing user data',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Handle user data received from watch subscription
  Future<void> _onUserDataReceived(
    UserDataReceived event,
    Emitter<UserState> emit,
  ) async {
    try {
      AppLogger.info(
        LogTags.firestore,
        'User data updated: ${event.user.displayName}',
      );
      emit(UserWatching(user: event.user));
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.firestore,
        'Error processing user data',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Handle user data deleted event
  Future<void> _onUserDataDeleted(
    UserDataDeleted event,
    Emitter<UserState> emit,
  ) async {
    AppLogger.warning(
      LogTags.firestore,
      'User document was deleted',
    );
    emit(const UserFailure(message: 'User document was deleted'));
  }

  @override
  Future<void> close() {
    _userWatchSubscription?.cancel();
    return super.close();
  }
}
