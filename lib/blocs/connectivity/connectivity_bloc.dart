import 'package:bloc/bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:wargency_app/core/utils/logger.dart';

part 'connectivity_event.dart';
part 'connectivity_state.dart';

/// BLoC for managing network connectivity status
/// Monitors device connection and notifies listeners of changes
class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  final Connectivity _connectivity = Connectivity();

  ConnectivityBloc() : super(const ConnectivityInitial()) {
    on<ConnectivityInitializeRequested>(_onInitializeRequested);
    on<ConnectivityStatusChanged>(_onStatusChanged);

    _initialize();
  }

  /// Initialize connectivity monitoring
  void _initialize() {
    add(const ConnectivityInitializeRequested());
  }

  /// Handle initialize event
  Future<void> _onInitializeRequested(
    ConnectivityInitializeRequested event,
    Emitter<ConnectivityState> emit,
  ) async {
    try {
      // Check initial connectivity
      final results = await _connectivity.checkConnectivity();

      if (results.isNotEmpty && results.first != ConnectivityResult.none) {
        emit(ConnectivityOnline(connectionType: results.first));
      } else {
        emit(const ConnectivityOffline());
      }

      AppLogger.info(
        LogTags.connectivity,
        'Initial connectivity status: ${results.isNotEmpty ? results.first : "none"}',
      );

      // Listen to connectivity changes
      await emit.forEach(
        _connectivity.onConnectivityChanged,
        onData: (results) {
          if (results.isNotEmpty && results.first != ConnectivityResult.none) {
            AppLogger.info(
              LogTags.connectivity,
              'Connectivity changed to: ${results.first}',
            );
            return ConnectivityOnline(connectionType: results.first);
          } else {
            AppLogger.info(
              LogTags.connectivity,
              'Device went offline',
            );
            return const ConnectivityOffline();
          }
        },
        onError: (error, stackTrace) {
          AppLogger.error(
            LogTags.connectivity,
            'Error monitoring connectivity',
            exception: error,
            stackTrace: stackTrace,
          );
          return state;
        },
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        LogTags.connectivity,
        'Error initializing connectivity',
        exception: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Handle connectivity status change
  Future<void> _onStatusChanged(
    ConnectivityStatusChanged event,
    Emitter<ConnectivityState> emit,
  ) async {
    if (event.results.isNotEmpty &&
        event.results.first != ConnectivityResult.none) {
      emit(ConnectivityOnline(connectionType: event.results.first));
    } else {
      emit(const ConnectivityOffline());
    }
  }
}
