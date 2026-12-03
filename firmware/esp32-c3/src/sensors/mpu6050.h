#pragma once

#include <Arduino.h>
#include <Wire.h>

/// MPU6050 accelerometer driver: presence detection, wake and a ±2g sample.
class Mpu6050 {
 public:
  bool begin(TwoWire& wire, uint8_t address);
  bool present() const { return present_; }
  uint8_t address() const { return address_; }

  bool read(float& ax, float& ay, float& az);

 private:
  bool readRegister(uint8_t reg, uint8_t* data, size_t length);
  bool writeRegister(uint8_t reg, uint8_t value);

  TwoWire* wire_ = nullptr;
  uint8_t address_ = 0;
  bool present_ = false;
};

inline bool Mpu6050::writeRegister(uint8_t reg, uint8_t value) {
  if (wire_ == nullptr) return false;
  wire_->beginTransmission(address_);
  wire_->write(reg);
  wire_->write(value);
  return wire_->endTransmission() == 0;
}

inline bool Mpu6050::readRegister(uint8_t reg, uint8_t* data, size_t length) {
  if (wire_ == nullptr) return false;
  wire_->beginTransmission(address_);
  wire_->write(reg);
  if (wire_->endTransmission(false) != 0) return false;
  const size_t received = wire_->requestFrom(static_cast<int>(address_), length);
  if (received != length) return false;
  for (size_t i = 0; i < length; i++) {
    if (!wire_->available()) return false;
    data[i] = static_cast<uint8_t>(wire_->read());
  }
  return true;
}

inline bool Mpu6050::begin(TwoWire& wire, uint8_t address) {
  wire_ = &wire;
  address_ = address;
  present_ = false;

  uint8_t whoAmI = 0;
  if (!readRegister(0x75, &whoAmI, 1)) return false;
  if (whoAmI != 0x68 && whoAmI != 0x70 && whoAmI != 0x98) return false;

  // Wake from sleep; use the internal oscillator.
  if (!writeRegister(0x6B, 0x00)) return false;
  // 1 kHz sample rate, DLPF 44 Hz, ±2g full scale.
  writeRegister(0x19, 0x07);
  writeRegister(0x1A, 0x03);
  writeRegister(0x1C, 0x00);
  delay(10);

  present_ = true;
  return true;
}

inline bool Mpu6050::read(float& ax, float& ay, float& az) {
  if (!present_ || wire_ == nullptr) return false;
  uint8_t raw[6];
  if (!readRegister(0x3B, raw, sizeof(raw))) return false;

  const int16_t rawX = static_cast<int16_t>((raw[0] << 8) | raw[1]);
  const int16_t rawY = static_cast<int16_t>((raw[2] << 8) | raw[3]);
  const int16_t rawZ = static_cast<int16_t>((raw[4] << 8) | raw[5]);

  // ±2g sensitivity is 16384 LSB/g.
  ax = static_cast<float>(rawX) / 16384.0f;
  ay = static_cast<float>(rawY) / 16384.0f;
  az = static_cast<float>(rawZ) / 16384.0f;
  return true;
}
