# ESP Dock Product Requirements Document

## Vision

ESP Dock is a calm, intelligent desk companion: a small ESP32-C3 device senses the room and the phone turns that information into an expressive, useful control surface. It should feel dependable before it feels clever.

## Objectives

1. Deliver trustworthy room telemetry over USB.
2. Make environmental state understandable at a glance.
3. Provide a playful animated companion without hiding data or inventing readings.
4. Establish a safe base for future wireless and smart-home integrations.

## MVP (implemented source foundation)

- USB-connected Android Flutter shell.
- JSON-lines handshake, telemetry, heartbeat, command and error messages.
- Connection state UI with reconnect behavior.
- Firmware identity, protocol version and sensor availability reporting.
- Provisional interfaces for temperature, humidity, pressure, altitude, motion and heart-rate fields.

## Planned features

- MPU6050 movement, tilt and shake detection.
- BMP280 temperature / pressure and relative elevation.
- Optional MAX30102 contact heart-rate measurement with quality status.
- Animated AI-style desk companion with idle, awake, sleepy and reactive states.
- Apple-inspired Home dashboard, lock/StandBy view, environment, body and settings views.
- Comfort recommendations and optional IR blaster for AC control.
- Wi-Fi/Bluetooth transports, phone charging dock revision and smart-home integrations.

## Requirements

### Functional

- The app must show connection status, device identity and last-seen time.
- The app must never display fabricated sensor readings; unavailable values remain null or are labelled unavailable.
- Telemetry must include protocol version, sequence number and timestamp.
- Commands must receive an acknowledgement or structured error.
- The firmware must continue sampling safely when the app disconnects.
- Calibration and sensor availability must be visible before enabling dependent UI.

### Non-functional

- Offline operation for all local sensing and USB control.
- Reconnect after cable or permission interruption.
- Bounded memory use on the ESP32-C3.
- Accessible contrast, large touch targets and reduced-motion support.
- No medical claims from optional heart-rate data.

## Acceptance criteria

- A connected prototype completes handshake and reports heartbeat.
- App shows a clear connected/degraded/disconnected state.
- Telemetry can be inspected as JSON lines and decoded into typed app state.
- Invalid JSON and unknown commands produce structured errors without crashing.
- Firmware compiles against the selected ESP32-C3 board package once installed.
- Android UI remains usable on a small phone and landscape orientation.

## Milestones

1. USB foundation: app shell, firmware shell, bidirectional protocol.
2. Sensors: MPU6050, BMP280, optional MAX30102 with filtering.
3. Interface: Lock Screen, Bot, Home, Environment, Settings.
4. Smart environment: comfort engine and optional IR.
5. Physical product: enclosure, power and charging dock revision.

## Safety, privacy and limitations

The device is not a medical instrument. Heart-rate output is optional wellness information and requires contact quality indicators. USB is local by default; future wireless features must add explicit pairing and authentication. Sensor values depend on placement, calibration and hardware quality. AC control must fail safe and expose a manual override.

