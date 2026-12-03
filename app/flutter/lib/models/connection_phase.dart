/// Connection state machine: disconnected -> connecting -> connected ->
/// degraded -> disconnected.
enum ConnectionPhase {
  disconnected,
  connecting,
  connected,
  degraded;

  bool get isLive => this == ConnectionPhase.connected || this == ConnectionPhase.degraded;

  bool get hasLink => this != ConnectionPhase.disconnected;

  String get label => switch (this) {
        ConnectionPhase.disconnected => 'Disconnected',
        ConnectionPhase.connecting => 'Connecting',
        ConnectionPhase.connected => 'Connected',
        ConnectionPhase.degraded => 'Degraded',
      };
}

/// A structured error from the transport or from the device itself.
class DockError {
  const DockError({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}
