/// Transport abstraction so USB can later be replaced by Wi-Fi or Bluetooth
/// without touching the protocol or presentation layers.
abstract class DockTransport {
  /// Opens the underlying link and throws [DockTransportException] on failure.
  Future<void> open();

  /// Newline-delimited protocol lines from the device.
  Stream<String> get lines;

  Future<void> writeLine(String line);

  Future<void> close();

  /// Human readable link description for the settings screen.
  String get description;
}

class DockTransportException implements Exception {
  const DockTransportException(this.message, {this.code = 'transport_error'});

  final String code;
  final String message;

  @override
  String toString() => 'DockTransportException($code): $message';
}

typedef DockTransportFactory = Future<DockTransport> Function();
