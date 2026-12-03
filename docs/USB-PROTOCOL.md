# USB JSON-Lines Protocol v1

Transport is USB CDC serial. Each message is one UTF-8 JSON object terminated by `\n`. The device must remain usable if a line is malformed.

Handshake request: `{"type":"hello","protocol":1,"client":"esp-dock-app"}`

Handshake response: `{"type":"hello_ack","protocol":1,"device_id":"esp32c3-...","firmware":"0.1.0","sensors":{"mpu6050":false,"bmp280":false,"max30102":false}}`

Telemetry: `{"type":"telemetry","seq":12,"ts_ms":1234,"temperature":28.4,"humidity":null,"pressure":1008.2,"altitude":112.5,"heart_rate":null,"motion":{"x":0.01,"y":0.02,"z":0.98,"shake":false}}`

Commands include `set_mode`, `request_calibration` and `ping`. A successful command returns `{"type":"ack","command":"ping"}`; failures return `{"type":"error","code":"unknown_command","message":"..."}`. Heartbeats are `{"type":"heartbeat","uptime_ms":1234}`.

