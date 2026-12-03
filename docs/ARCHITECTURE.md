# Architecture

The system is split into three layers: firmware sensing, USB transport and Flutter presentation.

Firmware uses sensor adapters behind a common interface, a sampling loop, a rolling filter and a protocol encoder. USB CDC carries newline-delimited UTF-8 JSON. The app has a transport interface, USB implementation, protocol decoder, connection state machine and presentation model. This keeps future Wi-Fi/Bluetooth transports replaceable.

The connection state machine is `disconnected -> connecting -> connected -> degraded -> disconnected`. Heartbeats are sent by the device and monitored by the app. Reconnect uses bounded exponential backoff and never blocks the UI isolate.

