// ESP Dock firmware: ESP32-C3 sensing node over USB CDC JSON lines.
//
// Protocol v1 (docs/USB-PROTOCOL.md): one UTF-8 JSON object per line. Readings
// stay null until a detected and (for elevation) calibrated sensor supplies a
// value. A malformed line never takes the link down.

#include <Arduino.h>
#include <Esp.h>

#include "device_config.h"
#include "src/protocol.h"
#include "src/sensors/sensor_hub.h"

namespace {

using dock::JsonWriter;
using dock::protocol::TelemetryFrame;

char gDeviceId[24] = "esp32c3-usb";
dock::SensorHub hub;
String line;
uint32_t sequence = 0;
uint32_t lastTelemetryMs = 0;
uint32_t lastHeartbeatMs = 0;
char outBuffer[640];

void transmit(const JsonWriter& writer) {
  if (writer.ok()) {
    Serial.print(outBuffer);
  }
}

void sendHelloAck() {
  JsonWriter writer(outBuffer, sizeof(outBuffer));
  dock::protocol::writeHelloAck(
      writer, gDeviceId, hub.hasMpu6050(), hub.hasBmp280(), hub.hasMax30102());
  transmit(writer);
}

void sendError(const char* code, const char* message) {
  JsonWriter writer(outBuffer, sizeof(outBuffer));
  dock::protocol::writeError(writer, code, message);
  transmit(writer);
}

void sendAck(const char* command) {
  JsonWriter writer(outBuffer, sizeof(outBuffer));
  dock::protocol::writeAck(writer, command);
  transmit(writer);
}

void handleCommand(const String& input) {
  String command;
  if (!dock::protocol::readStringField(input, "command", command)) {
    sendError("malformed_message", "Expected a command field");
    return;
  }

  if (command == "ping") {
    sendAck("ping");
    return;
  }

  if (command == "request_calibration") {
    if (hub.calibrate()) {
      sendAck("request_calibration");
    } else {
      // No barometer yet: report the reason instead of faking a baseline.
      sendError("calibration_unavailable", "No pressure sensor to calibrate against");
    }
    return;
  }

  if (command == "set_mode") {
    String mode;
    if (!dock::protocol::readStringField(input, "mode", mode) || mode.length() == 0) {
      sendError("bad_arguments", "set_mode requires a mode");
      return;
    }
    hub.setMode(mode);
    sendAck("set_mode");
    return;
  }

  sendError("unknown_command", "Unsupported request");
}

void handleLine(const String& input) {
  if (input.length() == 0) return;

  if (dock::protocol::isHello(input)) {
    sendHelloAck();
    return;
  }

  String type;
  if (!dock::protocol::readStringField(input, "type", type)) {
    sendError("malformed_message", "Expected a JSON object with a type field");
    return;
  }

  if (type == "command") {
    handleCommand(input);
    return;
  }

  sendError("unknown_message", "Unsupported message type");
}

void sendTelemetry() {
  const TelemetryFrame frame = hub.frame(sequence);
  JsonWriter writer(outBuffer, sizeof(outBuffer));
  dock::protocol::writeTelemetry(writer, frame);
  if (!writer.ok()) {
    sendError("frame_too_large", "Telemetry frame exceeded the output buffer");
    return;
  }
  transmit(writer);
  sequence++;
}

}  // namespace

void setup() {
  Serial.begin(dock::kSerialBaud);

  // A stable, non-secret identity derived from the efuse MAC.
  snprintf(gDeviceId,
           sizeof(gDeviceId),
           "esp32c3-%06lx",
           static_cast<unsigned long>(ESP.getEfuseMac() & 0xFFFFFF));

  hub.begin();
  delay(50);
  sendHelloAck();
  lastTelemetryMs = millis();
  lastHeartbeatMs = millis();
}

void loop() {
  while (Serial.available() > 0) {
    const char incoming = static_cast<char>(Serial.read());
    if (incoming == '\r') continue;
    if (incoming == '\n') {
      handleLine(line);
      line = "";
    } else if (line.length() < dock::kMaxCommandLine) {
      line += incoming;
    } else {
      line = "";
      sendError("line_too_long", "Command line exceeded the supported length");
    }
  }

  const uint32_t now = millis();
  hub.update(now);

  if (now - lastTelemetryMs >= dock::kTelemetryIntervalMs) {
    lastTelemetryMs = now;
    sendTelemetry();
  }

  if (now - lastHeartbeatMs >= dock::kHeartbeatIntervalMs) {
    lastHeartbeatMs = now;
    JsonWriter writer(outBuffer, sizeof(outBuffer));
    dock::protocol::writeHeartbeat(writer, now);
    transmit(writer);
  }
}
