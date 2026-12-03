#pragma once

#include <Arduino.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

#include "../device_config.h"

/// Newline-delimited JSON encoder and minimal command field reader for
/// protocol v1. Encoding is bounded: a frame that cannot fit is dropped rather
/// than truncated into invalid JSON.
namespace dock {
namespace protocol {

class JsonWriter {
 public:
  JsonWriter(char* buffer, size_t capacity) : buffer_(buffer), capacity_(capacity) {
    if (capacity_ > 0) buffer_[0] = '\0';
  }

  bool ok() const { return ok_; }

  void raw(const char* text) {
    if (!ok_ || capacity_ == 0) return;
    const size_t used = strlen(buffer_);
    if (used >= capacity_) {
      ok_ = false;
      return;
    }
    const int written = snprintf(buffer_ + used, capacity_ - used, "%s", text);
    if (written < 0 || static_cast<size_t>(written) >= capacity_ - used) ok_ = false;
  }

  void formatted(const char* format, ...) {
    if (!ok_ || capacity_ == 0) return;
    const size_t used = strlen(buffer_);
    if (used >= capacity_) {
      ok_ = false;
      return;
    }
    va_list args;
    va_start(args, format);
    const int written = vsnprintf(buffer_ + used, capacity_ - used, format, args);
    va_end(args);
    if (written < 0 || static_cast<size_t>(written) >= capacity_ - used) ok_ = false;
  }

  /// Writes `"key":value` where an unavailable reading becomes JSON null.
  void reading(const char* key, bool present, float value, uint8_t decimals = 1) {
    formatted("\"%s\":", key);
    if (!present) {
      raw("null");
    } else if (decimals == 0) {
      formatted("%.0f", value);
    } else if (decimals == 2) {
      formatted("%.2f", value);
    } else {
      formatted("%.1f", value);
    }
  }

 private:
  char* buffer_;
  size_t capacity_;
  bool ok_ = true;
};

inline const char* jsonBool(bool value) { return value ? "true" : "false"; }

struct TelemetryFrame {
  uint32_t seq = 0;
  uint32_t uptimeMs = 0;

  bool hasTemperature = false;
  float temperatureC = 0;
  bool hasHumidity = false;
  float humidityPct = 0;
  bool hasPressure = false;
  float pressureHpa = 0;
  bool hasAltitude = false;
  float altitudeM = 0;
  bool hasHeartRate = false;
  uint8_t heartRateBpm = 0;

  bool hasMotion = false;
  float accelX = 0;
  float accelY = 0;
  float accelZ = 0;
  bool shake = false;
};

inline void writeHelloAck(JsonWriter& writer,
                          const char* deviceId,
                          bool mpu6050,
                          bool bmp280,
                          bool max30102) {
  writer.formatted(
      "{\"type\":\"hello_ack\",\"protocol\":%u,\"device_id\":\"%s\",\"firmware\":\"%s\","
      "\"sensors\":{\"mpu6050\":%s,\"bmp280\":%s,\"max30102\":%s}}\n",
      static_cast<unsigned>(kProtocolVersion),
      deviceId,
      kFirmwareVersion,
      jsonBool(mpu6050),
      jsonBool(bmp280),
      jsonBool(max30102));
}

inline void writeTelemetry(JsonWriter& writer, const TelemetryFrame& frame) {
  writer.formatted(
      "{\"type\":\"telemetry\",\"seq\":%lu,\"ts_ms\":%lu,",
      static_cast<unsigned long>(frame.seq),
      static_cast<unsigned long>(frame.uptimeMs));
  writer.reading("temperature", frame.hasTemperature, frame.temperatureC, 1);
  writer.raw(",");
  writer.reading("humidity", frame.hasHumidity, frame.humidityPct, 1);
  writer.raw(",");
  writer.reading("pressure", frame.hasPressure, frame.pressureHpa, 1);
  writer.raw(",");
  writer.reading("altitude", frame.hasAltitude, frame.altitudeM, 1);
  writer.raw(",");
  writer.reading("heart_rate",
                 frame.hasHeartRate,
                 static_cast<float>(frame.heartRateBpm),
                 0);
  writer.raw(",\"motion\":");
  if (!frame.hasMotion) {
    writer.raw("null");
  } else {
    writer.formatted("{\"x\":%.2f,\"y\":%.2f,\"z\":%.2f,\"shake\":%s}",
                     frame.accelX,
                     frame.accelY,
                     frame.accelZ,
                     jsonBool(frame.shake));
  }
  writer.raw("}\n");
}

inline void writeHeartbeat(JsonWriter& writer, uint32_t uptimeMs) {
  writer.formatted("{\"type\":\"heartbeat\",\"uptime_ms\":%lu}\n",
                   static_cast<unsigned long>(uptimeMs));
}

inline void writeAck(JsonWriter& writer, const char* command) {
  writer.formatted("{\"type\":\"ack\",\"command\":\"%s\"}\n", command);
}

inline void writeError(JsonWriter& writer, const char* code, const char* message) {
  writer.formatted("{\"type\":\"error\",\"code\":\"%s\",\"message\":\"%s\"}\n", code, message);
}

/// Minimal reader for a top-level string field. The protocol is intentionally
/// small, so a full JSON parser would cost more RAM than it is worth.
inline bool readStringField(const String& line, const char* key, String& out) {
  const String needle = String("\"") + key + "\"";
  int cursor = line.indexOf(needle);
  if (cursor < 0) return false;
  cursor = line.indexOf(':', cursor + needle.length());
  if (cursor < 0) return false;
  cursor = line.indexOf('"', cursor + 1);
  if (cursor < 0) return false;
  const int end = line.indexOf('"', cursor + 1);
  if (end < 0) return false;
  out = line.substring(cursor + 1, end);
  return true;
}

inline bool isHello(const String& line) {
  String type;
  return readStringField(line, "type", type) && type == "hello";
}

}  // namespace protocol
}  // namespace dock
