import 'dart:convert';

import '../models/device_info.dart';
import '../models/telemetry.dart';
import 'dock_message.dart';

/// Raised for a line that is not valid protocol traffic. The connection stays
/// open: a malformed line is reported and skipped, as the protocol requires.
class DockProtocolException implements Exception {
  const DockProtocolException(this.code, this.message, {this.raw});

  final String code;
  final String message;
  final String? raw;

  @override
  String toString() => 'DockProtocolException($code): $message';
}

/// Encodes outbound messages and decodes inbound JSON lines.
abstract final class DockProtocol {
  static const int version = 1;
  static const String clientName = 'esp-dock-app';

  /// Maximum accepted line length; protects the UI isolate from runaway input.
  static const int maxLineLength = 8192;

  static String hello() => _encode(<String, Object?>{
        'type': 'hello',
        'protocol': version,
        'client': clientName,
      });

  static String command(String name, [Map<String, Object?>? arguments]) =>
      _encode(<String, Object?>{
        'type': 'command',
        'command': name,
        ...?arguments,
      });

  static DockMessage decode(String line) {
    final String trimmed = line.trim();
    if (trimmed.isEmpty) {
      throw const DockProtocolException('empty_line', 'Empty line');
    }
    if (trimmed.length > maxLineLength) {
      throw const DockProtocolException(
        'line_too_long',
        'Message exceeded the supported line length',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (error) {
      throw DockProtocolException(
        'malformed_json',
        error.message,
        raw: trimmed,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const DockProtocolException(
        'not_an_object',
        'Message must be a JSON object',
      );
    }

    final Object? type = decoded['type'];
    if (type is! String) {
      throw const DockProtocolException(
        'missing_type',
        'Message has no string "type" field',
      );
    }

    switch (type) {
      case 'hello_ack':
        return HelloAck(
          device: DeviceInfo(
            deviceId: _string(decoded['device_id'], fallback: 'unknown'),
            firmware: _string(decoded['firmware'], fallback: 'unknown'),
            protocolVersion: _int(decoded['protocol']) ?? version,
            sensors: SensorAvailability.fromJson(decoded['sensors']),
          ),
        );
      case 'telemetry':
        return TelemetryMessage(_telemetry(decoded));
      case 'heartbeat':
        return HeartbeatMessage(uptimeMs: _int(decoded['uptime_ms']) ?? 0);
      case 'ack':
        final Object? command = decoded['command'];
        if (command is! String) {
          throw const DockProtocolException(
            'bad_ack',
            'Acknowledgement has no command name',
          );
        }
        final Object? detail = decoded['detail'];
        return AckMessage(
          command: command,
          detail: detail is String ? detail : null,
        );
      case 'error':
        return ErrorMessage(
          code: _string(decoded['code'], fallback: 'device_error'),
          message: _string(decoded['message'], fallback: 'Device reported an error'),
        );
      default:
        return UnknownMessage(type);
    }
  }

  static Telemetry _telemetry(Map<String, dynamic> json) {
    final Object? seq = json['seq'];
    if (seq is! num) {
      throw const DockProtocolException(
        'bad_telemetry',
        'Telemetry frame has no sequence number',
      );
    }
    final Object? heartRate = json['heart_rate'];
    return Telemetry(
      seq: seq.toInt(),
      deviceUptimeMs: _int(json['ts_ms']) ?? 0,
      receivedAt: DateTime.now(),
      temperatureC: _double(json['temperature']),
      humidityPct: _double(json['humidity']),
      pressureHpa: _double(json['pressure']),
      altitudeM: _double(json['altitude']),
      heartRateBpm: heartRate is num && heartRate.toInt() > 0 ? heartRate.toInt() : null,
      motion: MotionSample.fromJson(json['motion']),
    );
  }

  static String _encode(Map<String, Object?> message) => '${jsonEncode(message)}\n';

  static String _string(Object? value, {required String fallback}) =>
      value is String && value.isNotEmpty ? value : fallback;

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  static double? _double(Object? value) {
    if (value is! num) return null;
    final double result = value.toDouble();
    return result.isFinite ? result : null;
  }
}
