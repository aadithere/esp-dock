import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/connection_phase.dart';
import '../models/device_info.dart';
import '../models/telemetry.dart';
import '../protocol/dock_message.dart';
import '../protocol/dock_protocol.dart';
import '../transport/dock_transport.dart';

/// Owns the USB link, the protocol handshake, heartbeat monitoring and the
/// reconnect loop. The UI listens to this object and never touches the port.
class DeviceConnection extends ChangeNotifier {
  DeviceConnection({
    required DockTransportFactory transportFactory,
    this.heartbeatTimeout = const Duration(seconds: 9),
    this.dropTimeout = const Duration(seconds: 24),
    this.handshakeTimeout = const Duration(seconds: 6),
    this.commandTimeout = const Duration(seconds: 4),
    this.healthCheckInterval = const Duration(seconds: 1),
    this.maxReconnectDelay = const Duration(seconds: 20),
  }) : _transportFactory = transportFactory;

  final DockTransportFactory _transportFactory;

  final Duration heartbeatTimeout;
  final Duration dropTimeout;
  final Duration handshakeTimeout;
  final Duration commandTimeout;
  final Duration healthCheckInterval;
  final Duration maxReconnectDelay;

  DockTransport? _transport;
  StreamSubscription<String>? _subscription;
  Timer? _watchdog;
  Timer? _handshakeTimer;
  Timer? _reconnectTimer;
  bool _disposed = false;

  ConnectionPhase _phase = ConnectionPhase.disconnected;
  DeviceInfo? _device;
  Telemetry? _telemetry;
  DockError? _lastError;
  DateTime? _lastSeen;
  DateTime? _lastHeartbeatAt;
  int _reconnectAttempt = 0;
  int _malformedLines = 0;
  bool _calibrating = false;
  bool _wantsLink = false;
  final Map<String, Completer<bool>> _pendingCommands = <String, Completer<bool>>{};

  ConnectionPhase get phase => _phase;
  DeviceInfo? get device => _device;
  Telemetry? get telemetry => _telemetry;
  DockError? get lastError => _lastError;
  DateTime? get lastSeen => _lastSeen;
  DateTime? get lastHeartbeatAt => _lastHeartbeatAt;
  int get malformedLineCount => _malformedLines;
  bool get isCalibrating => _calibrating;
  bool get isConnected => _phase.isLive;

  /// Description of the open link, shown in settings.
  String? get linkDescription => _transport?.description;

  /// True while a reconnect attempt is waiting for its backoff delay.
  Duration? _nextRetryIn;
  Duration? get nextRetryIn => _nextRetryIn;

  String get statusLabel => switch (_phase) {
        ConnectionPhase.disconnected => 'Disconnected',
        ConnectionPhase.connecting => 'Connecting',
        ConnectionPhase.connected => 'Connected',
        ConnectionPhase.degraded => 'Signal lost',
      };

  /// Opens the link and performs the handshake. Safe to call repeatedly.
  Future<void> connect() async {
    if (_phase == ConnectionPhase.connecting || _phase.isLive) return;
    _wantsLink = true;
    _reconnectAttempt = 0;
    _nextRetryIn = null;
    await _attemptConnect();
  }

  Future<void> disconnect() async {
    _wantsLink = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _nextRetryIn = null;
    await _teardown();
    _calibrating = false;
    _setPhase(ConnectionPhase.disconnected);
    _notify();
  }

  Future<void> _attemptConnect() async {
    if (_disposed) return;
    await _teardown();
    _setPhase(ConnectionPhase.connecting);
    _lastError = null;
    _notify();

    final DockTransport transport;
    try {
      transport = await _transportFactory();
    } on DockTransportException catch (error) {
      _fail(error.code, error.message);
      return;
    } catch (_) {
      _fail('usb_error', 'Could not reach the dock over USB.');
      return;
    }
    if (_disposed) {
      unawaited(transport.close());
      return;
    }

    _transport = transport;
    try {
      await transport.open();
      await transport.writeLine(DockProtocol.hello());
    } on DockTransportException catch (error) {
      await _teardown();
      _fail(error.code, error.message);
      return;
    } catch (_) {
      await _teardown();
      _fail('usb_error', 'The USB link closed while connecting.');
      return;
    }
    if (_disposed) return;

    _subscription = transport.lines.listen(
      _onLine,
      onError: (Object error) => _handleLinkLoss('The USB link reported an error.'),
      onDone: () => _handleLinkLoss('The dock was unplugged.'),
      cancelOnError: false,
    );

    _handshakeTimer?.cancel();
    _handshakeTimer = Timer(handshakeTimeout, () {
      if (_phase == ConnectionPhase.connecting) {
        unawaited(_handleLinkLoss(
          'The dock connected but never completed the handshake.',
          code: 'handshake_timeout',
        ));
      }
    });

    _watchdog ??= Timer.periodic(healthCheckInterval, (_) => _checkHealth());
    _notify();
  }

  void _onLine(String line) {
    if (_disposed) return;
    if (line.trim().isEmpty) return;

    final DockMessage message;
    try {
      message = DockProtocol.decode(line);
    } on DockProtocolException catch (error) {
      _malformedLines++;
      _lastError = DockError(
        code: error.code,
        message: 'Ignored a malformed message from the dock (${error.message}).',
      );
      _notify();
      return;
    }

    _lastSeen = DateTime.now();

    switch (message) {
      case HelloAck(:final DeviceInfo device):
        _device = device;
        _handshakeTimer?.cancel();
        _reconnectAttempt = 0;
        _setPhase(ConnectionPhase.connected);
      case TelemetryMessage(:final Telemetry telemetry):
        _telemetry = telemetry;
        if (_phase == ConnectionPhase.connecting) _setPhase(ConnectionPhase.connected);
      case HeartbeatMessage():
        _lastHeartbeatAt = _lastSeen;
        if (_phase == ConnectionPhase.degraded) _setPhase(ConnectionPhase.connected);
      case AckMessage(:final String command):
        _resolveCommand(command, true);
        if (command == 'request_calibration') _calibrating = false;
      case ErrorMessage(:final String code, :final String message):
        _lastError = DockError(code: code, message: message);
        _resolvePending(false);
        _calibrating = false;
      case UnknownMessage(:final String type):
        _lastError = DockError(
          code: 'unknown_message',
          message: 'The dock sent a message type this app does not know ($type).',
        );
    }
    _notify();
  }

  void _checkHealth() {
    if (_disposed) return;
    final DateTime? last = _lastSeen;
    if (last == null) return;
    final Duration age = DateTime.now().difference(last);

    if (_phase == ConnectionPhase.connected && age > heartbeatTimeout) {
      _setPhase(ConnectionPhase.degraded);
      _lastError = DockError(
        code: 'heartbeat_lost',
        message: 'No data from the dock for ${age.inSeconds}s.',
      );
      _notify();
    } else if (_phase == ConnectionPhase.degraded && age > dropTimeout) {
      unawaited(_handleLinkLoss('The dock stopped responding.'));
    }
  }

  Future<void> _handleLinkLoss(String reason, {String code = 'link_lost'}) async {
    if (_disposed) return;
    final bool wasLive = _phase.isLive || _phase == ConnectionPhase.connecting;
    await _teardown();
    _calibrating = false;
    _setPhase(ConnectionPhase.disconnected);
    _lastError = DockError(code: code, message: reason);
    if (wasLive && _wantsLink) {
      _scheduleReconnect();
    }
    _notify();
  }

  void _scheduleReconnect() {
    if (_disposed || !_wantsLink) return;
    _reconnectAttempt = math.min(_reconnectAttempt + 1, 8);
    final Duration delay = Duration(
      seconds: math.min(1 << (_reconnectAttempt - 1), maxReconnectDelay.inSeconds),
    );
    _nextRetryIn = delay;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      _nextRetryIn = null;
      if (_wantsLink) unawaited(_attemptConnect());
    });
  }

  void _fail(String code, String message) {
    _setPhase(ConnectionPhase.disconnected);
    _lastError = DockError(code: code, message: message);
    // A failed reconnect attempt keeps backing off; a first attempt waits for
    // the user instead of retrying against a dock that is not there.
    if (_wantsLink && _reconnectAttempt > 0) _scheduleReconnect();
    _notify();
  }

  void _setPhase(ConnectionPhase phase) {
    if (_phase == phase) return;
    _phase = phase;
  }

  Future<void> _teardown() async {
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _watchdog?.cancel();
    _watchdog = null;

    final StreamSubscription<String>? subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();

    final DockTransport? transport = _transport;
    _transport = null;
    await transport?.close();

    _resolvePending(false);
    _lastSeen = null;
    _lastHeartbeatAt = null;
  }

  /// Sends a command and resolves when the firmware acknowledges it. Returns
  /// false when the link is closed or the device does not answer in time.
  Future<bool> sendCommand(String command, {Map<String, Object?>? arguments}) async {
    final DockTransport? transport = _transport;
    if (transport == null || !isConnected) return false;

    _pendingCommands.remove(command)?.complete(false);
    final Completer<bool> completer = Completer<bool>();
    _pendingCommands[command] = completer;

    try {
      await transport.writeLine(DockProtocol.command(command, arguments));
    } catch (_) {
      _pendingCommands.remove(command);
      _fail('write_failed', 'The USB link could not carry the command.');
      return false;
    }

    return completer.future.timeout(
      commandTimeout,
      onTimeout: () {
        _pendingCommands.remove(command);
        _lastError = DockError(
          code: 'command_timeout',
          message: 'The dock did not acknowledge "$command" in time.',
        );
        _calibrating = false;
        _notify();
        return false;
      },
    );
  }

  Future<bool> ping() => sendCommand('ping');

  Future<bool> requestCalibration() async {
    if (!isConnected) return false;
    _calibrating = true;
    _notify();
    final bool acknowledged = await sendCommand('request_calibration');
    if (!acknowledged) {
      _calibrating = false;
      _notify();
    }
    return acknowledged;
  }

  Future<bool> setMode(String mode) =>
      sendCommand('set_mode', arguments: <String, Object?>{'mode': mode});

  void _resolveCommand(String command, bool value) {
    final Completer<bool>? completer = _pendingCommands.remove(command);
    if (completer != null && !completer.isCompleted) completer.complete(value);
  }

  void _resolvePending(bool value) {
    final List<Completer<bool>> pending = _pendingCommands.values.toList();
    _pendingCommands.clear();
    for (final Completer<bool> completer in pending) {
      if (!completer.isCompleted) completer.complete(value);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _wantsLink = false;
    _reconnectTimer?.cancel();
    _watchdog?.cancel();
    _handshakeTimer?.cancel();
    unawaited(_subscription?.cancel());
    unawaited(_transport?.close());
    _resolvePending(false);
    super.dispose();
  }
}
