#pragma once

#include <Arduino.h>

/// Board and protocol constants for the ESP Dock firmware.
///
/// The I2C pins are provisional. Verify the exact ESP32-C3 SuperMini revision,
/// USB pins, boot strap pins and 3.3V tolerance before wiring anything.
namespace dock {

constexpr uint8_t kSdaPin = 6;
constexpr uint8_t kSclPin = 7;
constexpr uint32_t kI2cClockHz = 100000;

constexpr uint32_t kSerialBaud = 115200;
constexpr uint8_t kProtocolVersion = 1;
constexpr const char* kFirmwareVersion = "0.2.0";

constexpr uint32_t kTelemetryIntervalMs = 1000;
constexpr uint32_t kHeartbeatIntervalMs = 5000;
constexpr size_t kMaxCommandLine = 512;

// Candidate module addresses; every one is probed at runtime rather than assumed.
constexpr uint8_t kAddressBmp280Primary = 0x76;
constexpr uint8_t kAddressBmp280Secondary = 0x77;
constexpr uint8_t kAddressMpu6050 = 0x68;
constexpr uint8_t kAddressMpu6050Secondary = 0x69;
constexpr uint8_t kAddressMax30102 = 0x57;

constexpr float kShakeThresholdG = 0.45f;  // deviation from 1g at rest
constexpr uint32_t kShakeHoldMs = 700;
constexpr float kDefaultSeaLevelHpa = 1013.25f;

}  // namespace dock
