# Hardware Notes

Target: ESP32-C3 SuperMini, Arduino framework initially. Candidate sensors: MPU6050, BMP280, MAX30102, MLX sensor and digital thermometer.

GPIO6 SDA and GPIO7 SCL are provisional only. Verify the exact board revision, USB pins, boot strap pins, 3.3V tolerance, pull-ups, sensor addresses and current budget before wiring. Typical I2C addresses must be detected at runtime rather than assumed. Do not connect 5V logic to ESP32-C3 GPIO.

The firmware intentionally reports sensor availability instead of claiming every candidate module exists. Physical validation and calibration are prerequisites for enabling a sensor card.

