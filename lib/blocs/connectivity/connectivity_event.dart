part of 'connectivity_bloc.dart';

/// Base class for connectivity events
abstract class ConnectivityEvent extends Equatable {
  const ConnectivityEvent();

  @override
  List<Object?> get props => [];
}

/// Event to initialize connectivity tracking
class ConnectivityInitializeRequested extends ConnectivityEvent {
  const ConnectivityInitializeRequested();
}

/// Event emitted when connectivity status changes (internal)
class ConnectivityStatusChanged extends ConnectivityEvent {
  final List<ConnectivityResult> results;

  const ConnectivityStatusChanged({required this.results});

  @override
  List<Object> get props => [results];
}
