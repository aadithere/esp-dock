import 'dart:async';
import 'dart:convert';

import 'package:esp_dock/models/connection_phase.dart';
import 'package:esp_dock/services/device_connection.dart';
import 'package:esp_dock/transport/dock_transport.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTransport implements DockTransport {
  final StreamController<String> _lines = StreamController<String>();
  final List<String> written = <String>[];
  bool opened = false;
  bool closed = false;

  @override
  String get description => 'Fake USB · test';

  @override
  Stream<String> get lines => _lines.stream;

  @override
  Future<void> open() async => opened = true;

  @override
  Future<void> writeLine(String line) async => written.add(line);

  @override
  Future<void> close() async {
    closed = true;
    if (!_lines.isClosed) await _lines.close();
  }

  void emit(Map<String, Object?> message) => emitRaw(jsonEncode(message));

  void emitRaw(String line) {
    if (!_lines.isClosed) _lines.add(line);
  }
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

Map<String, Object?> _helloAck({
  bool mpu6050 = true,
  bool bmp280 = true,
  bool max30102 = false,
}) =>
    <String, Object?>{
      'type': 'hello_ack',
      'protocol': 1,
      'device_id': 'esp32c3-test',
      'firmware': '0.2.0',
      'sensors': <String, Object?>{
        'mpu6050': mpu6050,
        'bmp280': bmp280,
        'max30102': max30102,
      },
    };

Map<String, Object?> _telemetry({double? temperature = 21.4}) => <String, Object?>{
      'type': 'telemetry',
      'seq': 7,
      'ts_ms': 4000,
      'temperature': temperature,
      'humidity': 47.0,
      'pressure': 1009.2,
      'altitude': 8.4,
      'heart_rate': null,
      'motion': <String, Object?>{'x': 0.02, 'y': 0.11, 'z': 0.99, 'shake': true},
    };

void main() {
  test('handshake, telemetry and command acknowledgements flow end to end', () async {
    final FakeTransport transport = FakeTransport();
    final DeviceConnection connection = DeviceConnection(
      transportFactory: () async => transport,
      handshakeTimeout: const Duration(seconds: 2),
    );
    addTearDown(connection.dispose);

    await connection.connect();
    expect(transport.opened, isTrue);
    expect(
      (jsonDecode(transport.written.single.trim()) as Map<String, dynamic>)['type'],
      'hello',
    );
    expect(connection.phase, ConnectionPhase.connecting);

    transport.emit(_helloAck());
    await _settle();
    expect(connection.phase, ConnectionPhase.connected);
    expect(connection.device?.deviceId, 'esp32c3-test');
    expect(connection.device?.sensors.bmp280, isTrue);
    expect(connection.linkDescription, 'Fake USB · test');

    transport.emit(_telemetry());
    await _settle();
    expect(connection.telemetry?.seq, 7);
    expect(connection.telemetry?.temperatureC, 21.4);
    expect(connection.telemetry?.motion?.shake, isTrue);

    final Future<bool> pending = connection.sendCommand('ping');
    await _settle();
    expect(
      (jsonDecode(transport.written.last.trim()) as Map<String, dynamic>)['command'],
      'ping',
    );
    transport.emit(<String, Object?>{'type': 'ack', 'command': 'ping'});
    expect(await pending, isTrue);

    await connection.disconnect();
    expect(connection.phase, ConnectionPhase.disconnected);
    expect(transport.closed, isTrue);
  });

  test('a malformed line is reported without dropping the link', () async {
    final FakeTransport transport = FakeTransport();
    final DeviceConnection connection =
        DeviceConnection(transportFactory: () async => transport);
    addTearDown(connection.dispose);

    await connection.connect();
    transport.emit(_helloAck());
    await _settle();

    transport.emitRaw('{not-json');
    await _settle();

    expect(connection.phase, ConnectionPhase.connected);
    expect(connection.malformedLineCount, 1);
    expect(connection.lastError?.code, 'malformed_json');
  });

  test('device errors are surfaced and reject pending commands', () async {
    final FakeTransport transport = FakeTransport();
    final DeviceConnection connection =
        DeviceConnection(transportFactory: () async => transport);
    addTearDown(connection.dispose);

    await connection.connect();
    transport.emit(_helloAck());
    await _settle();

    final Future<bool> pending = connection.sendCommand('request_calibration');
    await _settle();
    transport.emit(<String, Object?>{
      'type': 'error',
      'code': 'unknown_command',
      'message': 'Unsupported request',
    });

    expect(await pending, isFalse);
    expect(connection.lastError?.code, 'unknown_command');
    expect(connection.isCalibrating, isFalse);
  });

  test('a silent device degrades after the heartbeat timeout', () async {
    final FakeTransport transport = FakeTransport();
    final DeviceConnection connection = DeviceConnection(
      transportFactory: () async => transport,
      heartbeatTimeout: const Duration(milliseconds: 120),
      dropTimeout: const Duration(seconds: 30),
      healthCheckInterval: const Duration(milliseconds: 30),
    );
    addTearDown(connection.dispose);

    await connection.connect();
    transport.emit(_helloAck());
    await _settle();
    expect(connection.phase, ConnectionPhase.connected);

    await Future<void>.delayed(const Duration(milliseconds: 350));

    expect(connection.phase, ConnectionPhase.degraded);
    expect(connection.lastError?.code, 'heartbeat_lost');

    await connection.disconnect();
    expect(connection.phase, ConnectionPhase.disconnected);
  });

  test('a missing device is reported as a retryable state', () async {
    final DeviceConnection connection = DeviceConnection(
      transportFactory: () async =>
          throw const DockTransportException('No USB device found.', code: 'no_device'),
    );
    addTearDown(connection.dispose);

    await connection.connect();
    expect(connection.phase, ConnectionPhase.disconnected);
    expect(connection.lastError?.code, 'no_device');

    await connection.disconnect();
    expect(connection.phase, ConnectionPhase.disconnected);
  });
}
