import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:usb_serial/usb_serial.dart';

import 'dock_transport.dart';

/// USB CDC transport: newline-delimited UTF-8 JSON over the first attached
/// USB serial device. Android grants access through the USB host permission
/// dialog, so open() may surface a permission failure as a typed exception.
class UsbDockTransport implements DockTransport {
  UsbDockTransport._(this._device);

  static const int baudRate = 115200;

  final UsbDevice _device;
  UsbPort? _port;

  static Future<DockTransport> create() async {
    final List<UsbDevice> devices;
    try {
      devices = await UsbSerial.listDevices();
    } catch (_) {
      throw const DockTransportException(
        'USB host support is unavailable on this device.',
        code: 'usb_unavailable',
      );
    }
    if (devices.isEmpty) {
      throw const DockTransportException(
        'No USB device found. Connect the dock and try again.',
        code: 'no_device',
      );
    }
    return UsbDockTransport._(devices.first);
  }

  @override
  String get description {
    final String? product = _device.productName;
    final int? vendorId = _device.vid;
    final int? productId = _device.pid;
    final String id = vendorId == null || productId == null
        ? 'USB CDC'
        : 'USB ${vendorId.toRadixString(16)}:${productId.toRadixString(16)}';
    return product == null || product.isEmpty ? id : '$product · $id';
  }

  @override
  Stream<String> get lines => _lines ?? const Stream<String>.empty();

  Stream<String>? _lines;

  @override
  Future<void> open() async {
    final UsbPort? port = await _device.create();
    if (port == null) {
      throw const DockTransportException(
        'Could not open the USB interface. Check the cable and permission prompt.',
        code: 'usb_open_failed',
      );
    }
    final bool opened = await port.open();
    if (!opened) {
      throw const DockTransportException(
        'The device refused the USB connection. Reconnect the dock.',
        code: 'usb_open_failed',
      );
    }
    await port.setDTR(true);
    await port.setRTS(true);
    // 8 data bits, 1 stop bit, no parity.
    await port.setPortParameters(baudRate, 8, 1, 0);
    _port = port;
    _lines = port.inputStream!
        .map<List<int>>((Uint8List chunk) => chunk)
        .transform(utf8.decoder)
        .transform(const LineSplitter());
  }

  @override
  Future<void> writeLine(String line) async {
    final UsbPort? port = _port;
    if (port == null) {
      throw const DockTransportException('USB link is not open', code: 'not_open');
    }
    await port.write(Uint8List.fromList(utf8.encode(line)));
  }

  @override
  Future<void> close() async {
    final UsbPort? port = _port;
    _port = null;
    _lines = null;
    if (port == null) return;
    try {
      await port.close();
    } catch (_) {
      // A cable that was already pulled cannot be closed; nothing to recover.
    }
  }
}
