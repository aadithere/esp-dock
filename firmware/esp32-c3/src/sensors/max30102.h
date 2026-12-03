#pragma once

#include <Arduino.h>
#include <Wire.h>

/// Optional MAX30102 optical sensor. This driver is deliberately conservative:
/// it only publishes a heart rate after several clean, evenly spaced beats and
/// reports a contact quality estimate. It is wellness data, not a medical
/// measurement.
class Max30102 {
 public:
  bool begin(TwoWire& wire, uint8_t address);
  bool present() const { return present_; }
  uint8_t address() const { return address_; }

  /// Drains the FIFO and updates the beat detector. Call often.
  void poll(uint32_t nowMs);

  bool hasHeartRate() const { return heartRateBpm_ >= 40 && heartRateBpm_ <= 190; }
  uint8_t heartRateBpm() const { return heartRateBpm_; }
  /// 0-100; below 35 means the reading should be treated as no contact.
  uint8_t contactQuality() const { return contactQuality_; }
  bool hasContact() const { return contactQuality_ >= 35; }

 private:
  bool writeRegister(uint8_t reg, uint8_t value);
  bool readRegister(uint8_t reg, uint8_t* data, size_t length);
  void processSample(uint32_t ir, uint32_t nowMs);
  void resetDetection();

  TwoWire* wire_ = nullptr;
  uint8_t address_ = 0;
  bool present_ = false;

  uint32_t dcLevel_ = 0;
  bool dcInitialised_ = false;
  uint32_t peakLevel_ = 0;
  uint32_t lastBeatMs_ = 0;
  uint32_t intervals_[4] = {0, 0, 0, 0};
  uint8_t intervalCount_ = 0;
  uint8_t heartRateBpm_ = 0;
  uint8_t contactQuality_ = 0;
  bool aboveThreshold_ = false;
};

inline bool Max30102::writeRegister(uint8_t reg, uint8_t value) {
  if (wire_ == nullptr) return false;
  wire_->beginTransmission(address_);
  wire_->write(reg);
  wire_->write(value);
  return wire_->endTransmission() == 0;
}

inline bool Max30102::readRegister(uint8_t reg, uint8_t* data, size_t length) {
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

inline bool Max30102::begin(TwoWire& wire, uint8_t address) {
  wire_ = &wire;
  address_ = address;
  present_ = false;

  uint8_t partId = 0;
  if (!readRegister(0xFF, &partId, 1)) return false;
  if (partId != 0x15) return false;

  writeRegister(0x09, 0x40);  // soft reset
  delay(60);
  writeRegister(0x09, 0x03);        // SpO2 mode (red + IR)
  writeRegister(0x0A, 0x27);        // 100 Hz, 411 µs, 4096 nA range
  writeRegister(0x08, 0x4F);        // sample average 4, rollover, almost full
  writeRegister(0x0C, 0x24);        // red LED ~7 mA
  writeRegister(0x0D, 0x24);        // IR LED ~7 mA
  writeRegister(0x04, 0x00);        // FIFO write pointer
  writeRegister(0x05, 0x00);        // overflow counter
  writeRegister(0x06, 0x00);        // FIFO read pointer
  delay(10);

  resetDetection();
  present_ = true;
  return true;
}

inline void Max30102::resetDetection() {
  dcLevel_ = 0;
  dcInitialised_ = false;
  peakLevel_ = 0;
  lastBeatMs_ = 0;
  intervalCount_ = 0;
  heartRateBpm_ = 0;
  contactQuality_ = 0;
  aboveThreshold_ = false;
}

inline void Max30102::processSample(uint32_t ir, uint32_t nowMs) {
  if (!dcInitialised_) {
    dcLevel_ = ir;
    dcInitialised_ = true;
    return;
  }
  dcLevel_ = (dcLevel_ * 63 + ir) / 64;

  // Ambient light or no finger: the reflected DC component collapses.
  uint8_t baselineQuality = 0;
  if (dcLevel_ > 20000) {
    const uint32_t scaled = dcLevel_ / 1500;
    baselineQuality = static_cast<uint8_t>(scaled > 100 ? 100 : scaled);
  }
  contactQuality_ = baselineQuality;
  if (baselineQuality < 35) {
    // No finger (or too much ambient light): forget any previous estimate.
    heartRateBpm_ = 0;
    intervalCount_ = 0;
    lastBeatMs_ = 0;
    aboveThreshold_ = false;
    return;
  }

  const int32_t signal = static_cast<int32_t>(ir) - static_cast<int32_t>(dcLevel_);
  if (signal > static_cast<int32_t>(peakLevel_)) peakLevel_ = static_cast<uint32_t>(signal);
  // Decay the envelope so the detector follows a changing contact.
  peakLevel_ = (peakLevel_ * 255) / 256;

  const int32_t threshold = static_cast<int32_t>(peakLevel_) * 3 / 5;
  if (!aboveThreshold_ && signal > threshold && signal > 0) {
    aboveThreshold_ = true;
    if (lastBeatMs_ != 0) {
      const uint32_t interval = nowMs - lastBeatMs_;
      if (interval > 300 && interval < 1800) {
        intervals_[intervalCount_ % 4] = interval;
        if (intervalCount_ < 4) intervalCount_++;
        if (intervalCount_ == 4) {
          uint32_t total = 0;
          uint32_t shortest = intervals_[0];
          uint32_t longest = intervals_[0];
          for (uint8_t i = 0; i < 4; i++) {
            total += intervals_[i];
            if (intervals_[i] < shortest) shortest = intervals_[i];
            if (intervals_[i] > longest) longest = intervals_[i];
          }
          const uint32_t average = total / 4;
          // Reject erratic intervals: they usually mean motion, not a pulse.
          if (average > 0 && (longest - shortest) < average / 5) {
            const uint8_t bpm = static_cast<uint8_t>(60000UL / average);
            if (bpm >= 40 && bpm <= 190) heartRateBpm_ = bpm;
          }
          // Slide the window to the last three intervals.
          intervals_[0] = intervals_[1];
          intervals_[1] = intervals_[2];
          intervals_[2] = intervals_[3];
          intervalCount_ = 3;
        }
      }
    }
    lastBeatMs_ = nowMs;
  } else if (aboveThreshold_ && signal < 0) {
    aboveThreshold_ = false;
  }
}

inline void Max30102::poll(uint32_t nowMs) {
  if (!present_ || wire_ == nullptr) return;

  uint8_t writePointer = 0;
  uint8_t readPointer = 0;
  if (!readRegister(0x04, &writePointer, 1)) return;
  if (!readRegister(0x06, &readPointer, 1)) return;

  int available = static_cast<int>(writePointer) - static_cast<int>(readPointer);
  if (available < 0) available += 32;
  if (available == 0) return;
  if (available > 12) available = 12;  // stay bounded per poll

  for (int i = 0; i < available; i++) {
    uint8_t sample[6];
    if (!readRegister(0x07, sample, sizeof(sample))) return;
    const uint32_t red = ((static_cast<uint32_t>(sample[0]) << 16) |
                          (static_cast<uint32_t>(sample[1]) << 8) |
                          sample[2]) &
                         0x3FFFF;
    const uint32_t ir = ((static_cast<uint32_t>(sample[3]) << 16) |
                         (static_cast<uint32_t>(sample[4]) << 8) |
                         sample[5]) &
                        0x3FFFF;
    (void)red;
    processSample(ir, nowMs);
  }
}
