/// Which sensor modules the firmware detected at boot.
class SensorAvailability {
  const SensorAvailability({
    this.mpu6050 = false,
    this.bmp280 = false,
    this.max30102 = false,
  });

  final bool mpu6050;
  final bool bmp280;
  final bool max30102;

  bool get hasAny => mpu6050 || bmp280 || max30102;

  static const SensorAvailability none = SensorAvailability();

  List<String> get detectedLabels => <String>[
        if (mpu6050) 'MPU6050',
        if (bmp280) 'BMP280',
        if (max30102) 'MAX30102',
      ];

  factory SensorAvailability.fromJson(Object? value) {
    if (value is! Map) return none;
    return SensorAvailability(
      mpu6050: value['mpu6050'] == true,
      bmp280: value['bmp280'] == true,
      max30102: value['max30102'] == true,
    );
  }
}

/// Identity reported in the handshake acknowledgement.
class DeviceInfo {
  const DeviceInfo({
    required this.deviceId,
    required this.firmware,
    required this.protocolVersion,
    required this.sensors,
  });

  final String deviceId;
  final String firmware;
  final int protocolVersion;
  final SensorAvailability sensors;
}
