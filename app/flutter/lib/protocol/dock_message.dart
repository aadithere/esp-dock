import '../models/device_info.dart';
import '../models/telemetry.dart';

/// One decoded line of the ESP Dock JSON-lines protocol.
sealed class DockMessage {
  const DockMessage();
}

class HelloAck extends DockMessage {
  const HelloAck({required this.device});

  final DeviceInfo device;
}

class TelemetryMessage extends DockMessage {
  const TelemetryMessage(this.telemetry);

  final Telemetry telemetry;
}

class HeartbeatMessage extends DockMessage {
  const HeartbeatMessage({required this.uptimeMs});

  final int uptimeMs;
}

class AckMessage extends DockMessage {
  const AckMessage({required this.command, this.detail});

  final String command;
  final String? detail;
}

class ErrorMessage extends DockMessage {
  const ErrorMessage({required this.code, required this.message});

  final String code;
  final String message;
}

/// A well-formed message whose type this app version does not understand.
class UnknownMessage extends DockMessage {
  const UnknownMessage(this.type);

  final String type;
}
