import 'dart:convert';

import 'package:esp_dock/protocol/dock_message.dart';
import 'package:esp_dock/protocol/dock_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('decodes a handshake acknowledgement with sensor availability', () {
    final DockMessage message = DockProtocol.decode(jsonEncode(<String, Object?>{
      'type': 'hello_ack',
      'protocol': 1,
      'device_id': 'esp32c3-usb',
      'firmware': '0.2.0',
      'sensors': <String, Object?>{'mpu6050': true, 'bmp280': false, 'max30102': false},
    }));

    expect(message, isA<HelloAck>());
    final HelloAck ack = message as HelloAck;
    expect(ack.device.deviceId, 'esp32c3-usb');
    expect(ack.device.firmware, '0.2.0');
    expect(ack.device.protocolVersion, 1);
    expect(ack.device.sensors.mpu6050, isTrue);
    expect(ack.device.sensors.bmp280, isFalse);
  });

  test('keeps missing readings null instead of inventing values', () {
    final DockMessage message = DockProtocol.decode(jsonEncode(<String, Object?>{
      'type': 'telemetry',
      'seq': 12,
      'ts_ms': 1234,
      'temperature': null,
      'humidity': null,
      'pressure': null,
      'altitude': null,
      'heart_rate': null,
      'motion': null,
    }));

    final TelemetryMessage telemetry = message as TelemetryMessage;
    expect(telemetry.telemetry.seq, 12);
    expect(telemetry.telemetry.deviceUptimeMs, 1234);
    expect(telemetry.telemetry.temperatureC, isNull);
    expect(telemetry.telemetry.heartRateBpm, isNull);
    expect(telemetry.telemetry.motion, isNull);
  });

  test('decodes motion, heart rate and pressure when present', () {
    final DockMessage message = DockProtocol.decode(jsonEncode(<String, Object?>{
      'type': 'telemetry',
      'seq': 4,
      'ts_ms': 9000,
      'temperature': 21.4,
      'humidity': 48,
      'pressure': 1008.6,
      'altitude': 12.5,
      'heart_rate': 68,
      'motion': <String, Object?>{'x': 0.0, 'y': 0.1, 'z': 0.99, 'shake': true},
    }));

    final TelemetryMessage telemetry = message as TelemetryMessage;
    expect(telemetry.telemetry.temperatureC, 21.4);
    expect(telemetry.telemetry.pressureHpa, 1008.6);
    expect(telemetry.telemetry.heartRateBpm, 68);
    expect(telemetry.telemetry.motion?.shake, isTrue);
    expect(telemetry.telemetry.motion?.magnitude, closeTo(0.995, 0.01));
  });

  test('decodes heartbeats, acknowledgements and device errors', () {
    expect(
      (DockProtocol.decode('{"type":"heartbeat","uptime_ms":6500}') as HeartbeatMessage)
          .uptimeMs,
      6500,
    );
    final AckMessage ack =
        DockProtocol.decode('{"type":"ack","command":"request_calibration"}') as AckMessage;
    expect(ack.command, 'request_calibration');
    final ErrorMessage error =
        DockProtocol.decode('{"type":"error","code":"unknown_command","message":"Nope"}')
            as ErrorMessage;
    expect(error.code, 'unknown_command');
    expect(error.message, 'Nope');
  });

  test('unknown message types are surfaced, not fatal', () {
    final DockMessage message = DockProtocol.decode('{"type":"future_thing"}');
    expect(message, isA<UnknownMessage>());
    expect((message as UnknownMessage).type, 'future_thing');
  });

  test('malformed lines raise a typed protocol error', () {
    for (final String line in <String>['{oops', '[]', '{"type":42}', '   ', '{"no":"type"}']) {
      expect(
        () => DockProtocol.decode(line),
        throwsA(isA<DockProtocolException>()),
        reason: 'line: $line',
      );
    }
  });

  test('encodes one JSON object per line for hello and commands', () {
    final String hello = DockProtocol.hello();
    expect(hello.endsWith('\n'), isTrue);
    final Map<String, dynamic> helloJson =
        jsonDecode(hello.trim()) as Map<String, dynamic>;
    expect(helloJson['type'], 'hello');
    expect(helloJson['protocol'], 1);
    expect(helloJson['client'], 'esp-dock-app');

    final Map<String, dynamic> command = jsonDecode(
      DockProtocol.command('set_mode', <String, Object?>{'mode': 'focus'}).trim(),
    ) as Map<String, dynamic>;
    expect(command['type'], 'command');
    expect(command['command'], 'set_mode');
    expect(command['mode'], 'focus');
  });
}
