# ESP Dock V1

ESP Dock is an offline-first desk companion built around an ESP32-C3 and an Android-first Flutter companion app. The phone is the primary display; USB is the first transport.

## Status

Implemented in this repository:

- Flutter app with the phone-first dark/glass visual system: semantic colour and type tokens, one floating glass control layer, reduced-motion support.
- Lock/StandBy entry state, then five destinations: Home, Bot, Environment, Body, Settings.
- Comfort engine (score, band, recommended AC target) that only scores real temperature and humidity readings.
- Animated vector companion with sleepy, idle, awake and shake-reactive states; gaze follows device tilt.
- USB connection manager using newline-delimited JSON: handshake, heartbeat watchdog, degraded state, bounded reconnect backoff, command acknowledgements and typed errors.
- Protocol decoder/serialiser with malformed-line tolerance and unavailable readings kept as `null`.
- ESP32-C3 firmware with runtime sensor detection, BMP280 temperature/pressure, MPU6050 motion and shake detection, optional MAX30102 pulse sensing, persisted calibration baseline, and the v1 protocol encoder.
- Unit and widget tests for the protocol, comfort engine, connection state machine and shell navigation.
- Product, UX, hardware, architecture and protocol documentation.

Planned / hardware-dependent:

- Physical sensor validation, board-specific GPIO verification and flashing.
- Optional IR AC control, Wi-Fi/Bluetooth transport and charging dock hardware.

## Tooling note

`flutter` and `arduino-cli` are not installed on this host by default, so the source is validated with static analysis and the Flutter test suite where a SDK is available. Install Flutter and an ESP32 Arduino toolchain to run the device build and flash tests.

## Layout

See [PRD.md](PRD.md), [DESIGN.md](DESIGN.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/HARDWARE.md](docs/HARDWARE.md), and [docs/USB-PROTOCOL.md](docs/USB-PROTOCOL.md).

App source:

- `lib/main.dart` – app entry, injected connection/settings, theme.
- `lib/models`, `lib/protocol`, `lib/transport` – typed telemetry, JSON-lines protocol, transport abstraction and USB implementation.
- `lib/services` – connection state machine, comfort engine, settings.
- `lib/ui` – shell, navigation, screens, widgets, companion face.

Firmware source:

- `firmware/esp32-c3/esp32-c3.ino` – main loop, command handling, scheduling.
- `firmware/esp32-c3/device_config.h` – pins, intervals, addresses.
- `firmware/esp32-c3/src/protocol.h` – bounded JSON writer and command field reader.
- `firmware/esp32-c3/src/sensors` – sensor hub plus BMP280, MPU6050 and MAX30102 drivers.

## First run

1. Install Flutter and run `flutter pub get` from `app/flutter`.
2. Connect an ESP32-C3 over USB and grant Android USB host access.
3. Run `flutter run` on an Android device.
4. Build firmware from `firmware/esp32-c3` with Arduino IDE or Arduino CLI after selecting the exact ESP32-C3 board variant.

## Tests

From `app/flutter`:

```
flutter analyze
flutter test
```
