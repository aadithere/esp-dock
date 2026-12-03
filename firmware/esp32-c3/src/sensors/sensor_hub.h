#pragma once

#include <Arduino.h>
#include <Preferences.h>
#include <Wire.h>
#include <math.h>

#include "../protocol.h"
#include "../../device_config.h"
#include "bmp280.h"
#include "max30102.h"
#include "mpu6050.h"

namespace dock {

/// Owns the I2C bus, detects which candidate modules are actually wired, and
/// turns raw samples into one telemetry frame. Missing modules stay unavailable
/// instead of reporting fabricated numbers.
class SensorHub {
 public:
  void begin() {
    Wire.begin(kSdaPin, kSclPin);
    Wire.setClock(kI2cClockHz);
    delay(20);

    if (!bmp280_.begin(Wire, kAddressBmp280Primary)) {
      bmp280_.begin(Wire, kAddressBmp280Secondary);
    }
    if (!mpu6050_.begin(Wire, kAddressMpu6050)) {
      mpu6050_.begin(Wire, kAddressMpu6050Secondary);
    }
    max30102_.begin(Wire, kAddressMax30102);

    loadBaseline();
  }

  void update(uint32_t nowMs) {
    if (bmp280_.present() && nowMs - lastEnvironmentMs_ >= 500) {
      lastEnvironmentMs_ = nowMs;
      float temperature = 0;
      float pressure = 0;
      if (bmp280_.read(temperature, pressure)) {
        temperatureC_ = temperature;
        pressureHpa_ = pressure;
        hasTemperature_ = true;
        hasPressure_ = true;
        hasAltitude_ = baselineValid_;
      }
    }

    if (mpu6050_.present() && nowMs - lastMotionMs_ >= 50) {
      lastMotionMs_ = nowMs;
      float ax = 0;
      float ay = 0;
      float az = 0;
      if (mpu6050_.read(ax, ay, az)) {
        accelX_ = ax;
        accelY_ = ay;
        accelZ_ = az;
        hasMotion_ = true;

        const float magnitude = sqrtf(ax * ax + ay * ay + az * az);
        if (fabsf(magnitude - 1.0f) > kShakeThresholdG) {
          shakeUntil_ = nowMs + kShakeHoldMs;
        }
        shake_ = nowMs < shakeUntil_;
      }
    }

    max30102_.poll(nowMs);
  }

  protocol::TelemetryFrame frame(uint32_t seq) const {
    protocol::TelemetryFrame frame;
    frame.seq = seq;
    frame.uptimeMs = millis();

    frame.hasTemperature = hasTemperature_;
    frame.temperatureC = temperatureC_;
    // BMP280 has no humidity channel; the app shows the field as unavailable.
    frame.hasHumidity = false;
    frame.hasPressure = hasPressure_;
    frame.pressureHpa = pressureHpa_;

    if (hasPressure_ && baselineValid_ && baselineHpa_ > 0) {
      frame.hasAltitude = true;
      frame.altitudeM =
          44330.0f * (1.0f - powf(pressureHpa_ / baselineHpa_, 1.0f / 5.255f));
    }

    frame.hasMotion = hasMotion_;
    frame.accelX = accelX_;
    frame.accelY = accelY_;
    frame.accelZ = accelZ_;
    frame.shake = shake_;

    frame.hasHeartRate = max30102_.present() && max30102_.hasContact() &&
                         max30102_.hasHeartRate();
    frame.heartRateBpm = max30102_.heartRateBpm();
    return frame;
  }

  /// Snaps the pressure baseline used for relative elevation and clears the
  /// motion envelope. Returns false when no barometer can provide a baseline.
  bool calibrate() {
    shakeUntil_ = 0;
    shake_ = false;
    if (!hasPressure_) return false;
    baselineHpa_ = pressureHpa_;
    baselineValid_ = true;
    hasAltitude_ = true;
    saveBaseline();
    return true;
  }

  bool calibrated() const { return baselineValid_; }
  float baselineHpa() const { return baselineHpa_; }
  bool hasBmp280() const { return bmp280_.present(); }
  bool hasMpu6050() const { return mpu6050_.present(); }
  bool hasMax30102() const { return max30102_.present(); }
  void setMode(const String& mode) { mode_ = mode; }
  const String& mode() const { return mode_; }

 private:
  void loadBaseline() {
    Preferences preferences;
    if (!preferences.begin("espdock", true)) return;
    const float stored = preferences.getFloat("baseline", 0.0f);
    preferences.end();
    if (stored > 300.0f && stored < 1300.0f) {
      baselineHpa_ = stored;
      baselineValid_ = true;
    }
  }

  void saveBaseline() {
    Preferences preferences;
    if (!preferences.begin("espdock", false)) return;
    preferences.putFloat("baseline", baselineHpa_);
    preferences.end();
  }

  Bmp280 bmp280_;
  Mpu6050 mpu6050_;
  Max30102 max30102_;

  String mode_ = "idle";

  bool hasTemperature_ = false;
  float temperatureC_ = 0;
  bool hasPressure_ = false;
  float pressureHpa_ = 0;
  bool hasAltitude_ = false;

  bool hasMotion_ = false;
  float accelX_ = 0;
  float accelY_ = 0;
  float accelZ_ = 0;
  bool shake_ = false;
  uint32_t shakeUntil_ = 0;

  float baselineHpa_ = 0;
  bool baselineValid_ = false;

  uint32_t lastEnvironmentMs_ = 0;
  uint32_t lastMotionMs_ = 0;
};

}  // namespace dock
