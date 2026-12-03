#pragma once

#include <Arduino.h>
#include <Wire.h>

/// BMP280 temperature and pressure driver (Bosch compensation, integer maths).
/// Presence is detected by chip id, never assumed from the address alone.
class Bmp280 {
 public:
  bool begin(TwoWire& wire, uint8_t address);
  bool present() const { return present_; }
  uint8_t address() const { return address_; }

  bool read(float& temperatureC, float& pressureHpa);

 private:
  bool readRegister(uint8_t reg, uint8_t* data, size_t length);
  bool writeRegister(uint8_t reg, uint8_t value);
  bool readCalibration();

  TwoWire* wire_ = nullptr;
  uint8_t address_ = 0;
  bool present_ = false;
  int32_t tFine_ = 0;

  uint16_t digT1_ = 0;
  int16_t digT2_ = 0;
  int16_t digT3_ = 0;
  uint16_t digP1_ = 0;
  int16_t digP2_ = 0;
  int16_t digP3_ = 0;
  int16_t digP4_ = 0;
  int16_t digP5_ = 0;
  int16_t digP6_ = 0;
  int16_t digP7_ = 0;
  int16_t digP8_ = 0;
  int16_t digP9_ = 0;
};

inline bool Bmp280::writeRegister(uint8_t reg, uint8_t value) {
  if (wire_ == nullptr) return false;
  wire_->beginTransmission(address_);
  wire_->write(reg);
  wire_->write(value);
  return wire_->endTransmission() == 0;
}

inline bool Bmp280::readRegister(uint8_t reg, uint8_t* data, size_t length) {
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

inline bool Bmp280::readCalibration() {
  uint8_t raw[24];
  if (!readRegister(0x88, raw, sizeof(raw))) return false;
  digT1_ = static_cast<uint16_t>(raw[0] | (raw[1] << 8));
  digT2_ = static_cast<int16_t>(raw[2] | (raw[3] << 8));
  digT3_ = static_cast<int16_t>(raw[4] | (raw[5] << 8));
  digP1_ = static_cast<uint16_t>(raw[6] | (raw[7] << 8));
  digP2_ = static_cast<int16_t>(raw[8] | (raw[9] << 8));
  digP3_ = static_cast<int16_t>(raw[10] | (raw[11] << 8));
  digP4_ = static_cast<int16_t>(raw[12] | (raw[13] << 8));
  digP5_ = static_cast<int16_t>(raw[14] | (raw[15] << 8));
  digP6_ = static_cast<int16_t>(raw[16] | (raw[17] << 8));
  digP7_ = static_cast<int16_t>(raw[18] | (raw[19] << 8));
  digP8_ = static_cast<int16_t>(raw[20] | (raw[21] << 8));
  digP9_ = static_cast<int16_t>(raw[22] | (raw[23] << 8));
  return digT1_ != 0 && digP1_ != 0;
}

inline bool Bmp280::begin(TwoWire& wire, uint8_t address) {
  wire_ = &wire;
  address_ = address;
  present_ = false;

  uint8_t chipId = 0;
  if (!readRegister(0xD0, &chipId, 1)) return false;
  // 0x58 = BMP280, 0x60 = BME280 (pressure and temperature usable here).
  if (chipId != 0x58 && chipId != 0x60) return false;

  if (!readCalibration()) return false;

  // Normal mode, temperature and pressure oversampling x2.
  if (!writeRegister(0xF4, 0x57)) return false;
  // Standby 62.5 ms, IIR filter x4.
  if (!writeRegister(0xF5, 0x10)) return false;
  delay(10);

  present_ = true;
  return true;
}

inline bool Bmp280::read(float& temperatureC, float& pressureHpa) {
  if (!present_ || wire_ == nullptr) return false;

  uint8_t raw[6];
  if (!readRegister(0xF7, raw, sizeof(raw))) return false;

  const int32_t adcP = (static_cast<int32_t>(raw[0]) << 12) |
                       (static_cast<int32_t>(raw[1]) << 4) |
                       (raw[2] >> 4);
  const int32_t adcT = (static_cast<int32_t>(raw[3]) << 12) |
                       (static_cast<int32_t>(raw[4]) << 4) |
                       (raw[5] >> 4);

  const int32_t tVar1 = ((((adcT >> 3) - (static_cast<int32_t>(digT1_) << 1))) *
                         static_cast<int32_t>(digT2_)) >>
                        11;
  const int32_t deltaT = (adcT >> 4) - static_cast<int32_t>(digT1_);
  const int32_t tVar2 = (((deltaT * deltaT) >> 12) * static_cast<int32_t>(digT3_)) >> 14;
  tFine_ = tVar1 + tVar2;
  temperatureC = static_cast<float>((tFine_ * 5 + 128) >> 8) / 100.0f;

  int64_t pVar1 = static_cast<int64_t>(tFine_) - 128000;
  int64_t pVar2 = pVar1 * pVar1 * static_cast<int64_t>(digP6_);
  pVar2 += (pVar1 * static_cast<int64_t>(digP5_)) << 17;
  pVar2 += static_cast<int64_t>(digP4_) << 35;
  pVar1 = ((pVar1 * pVar1 * static_cast<int64_t>(digP3_)) >> 8) +
          ((pVar1 * static_cast<int64_t>(digP2_)) << 12);
  pVar1 = (((static_cast<int64_t>(1) << 47) + pVar1) * static_cast<int64_t>(digP1_)) >> 33;
  if (pVar1 == 0) return false;

  int64_t pressure = 1048576 - adcP;
  pressure = (((pressure << 31) - pVar2) * 3125) / pVar1;
  pVar1 = (static_cast<int64_t>(digP9_) * (pressure >> 13) * (pressure >> 13)) >> 25;
  pVar2 = (static_cast<int64_t>(digP8_) * pressure) >> 19;
  pressure = ((pressure + pVar1 + pVar2) >> 8) + (static_cast<int64_t>(digP7_) << 4);

  pressureHpa = static_cast<float>(pressure) / 25600.0f;
  return pressureHpa > 300.0f && pressureHpa < 1300.0f;
}
