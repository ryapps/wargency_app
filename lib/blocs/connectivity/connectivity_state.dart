part of 'connectivity_bloc.dart';

/// Base class for connectivity states
abstract class ConnectivityState extends Equatable {
  const ConnectivityState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class ConnectivityInitial extends ConnectivityState {
  const ConnectivityInitial();
}

/// State when device is online
class ConnectivityOnline extends ConnectivityState {
  final ConnectivityResult connectionType;

  const ConnectivityOnline({required this.connectionType});

  @override
  List<Object> get props => [connectionType];

  /// Get human-readable connection type
  String get connectionTypeLabel {
    switch (connectionType) {
      case ConnectivityResult.mobile:
        return 'Mobile Data';
      case ConnectivityResult.wifi:
        return 'WiFi';
      case ConnectivityResult.ethernet:
        return 'Ethernet';
      case ConnectivityResult.vpn:
        return 'VPN';
      case ConnectivityResult.bluetooth:
        return 'Bluetooth';
      case ConnectivityResult.other:
        return 'Other Connection';
      default:
        return 'Connected';
    }
  }
}

/// State when device is offline
class ConnectivityOffline extends ConnectivityState {
  const ConnectivityOffline();
}
