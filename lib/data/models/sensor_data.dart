import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import 'water_status.dart';
export 'water_status.dart';

class SensorData {
  final String? id;
  final String nodeId;
  final double suhu;
  final double doValue;
  final double turbidity;
  final double jarak;
  final WaterStatus status;
  final String waktu;
  final String location;
  final String loraFreq;
  final int rssi;
  final String macAddress;
  final int batteryPercent;
  final double batteryVoltage;
  final String firmwareVersion;
  final String dataSource;

  const SensorData({
    this.id,
    this.nodeId = AppConstants.defaultNodeId,
    required this.suhu,
    required this.doValue,
    required this.turbidity,
    required this.jarak,
    required this.status,
    required this.waktu,
    this.location = AppConstants.deviceLocation,
    this.loraFreq = AppConstants.defaultLoraFreq,
    this.rssi = AppConstants.defaultRssi,
    this.macAddress = AppConstants.defaultMacAddress,
    this.batteryPercent = AppConstants.defaultBatteryPercent,
    this.batteryVoltage = AppConstants.defaultBatteryVoltage,
    this.firmwareVersion = AppConstants.defaultFirmwareVersion,
    this.dataSource = 'gateway',
  });

  bool get isSimulated => dataSource.toLowerCase() == 'simulator';

  /// Factory constructor to parse JSON / Map from Firebase RTDB
  factory SensorData.fromMap(Map<dynamic, dynamic> map, [String? docId]) {
    double parseDouble(dynamic val, [double fallback = 0.0]) {
      if (val == null) return fallback;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? fallback;
    }

    int parseInt(dynamic val, int fallback) {
      if (val == null) return fallback;
      if (val is int) return val;
      if (val is num) return val.round();
      return int.tryParse(val.toString()) ?? fallback;
    }

    String parseString(dynamic val, String fallback) {
      final str = val?.toString().trim();
      if (str == null || str.isEmpty) return fallback;
      return str;
    }

    final rawStatus = map['status']?.toString();
    final rawWaktu = map['waktu']?.toString() ?? '';
    final rawNodeId = parseString(map['nodeId'], AppConstants.defaultNodeId);
    final rawBattery = parseInt(
      map['battery'] ?? map['baterai'] ?? map['batteryPercent'],
      AppConstants.defaultBatteryPercent,
    ).clamp(0, 100);

    return SensorData(
      id: docId,
      nodeId: rawNodeId,
      suhu: parseDouble(map['suhu']),
      doValue: parseDouble(map['do']),
      turbidity: parseDouble(map['turbidity']),
      jarak: parseDouble(map['jarak']),
      status: WaterStatusExtension.fromString(rawStatus),
      waktu: rawWaktu,
      location: parseString(map['lokasi'] ?? map['location'], AppConstants.deviceLocation),
      loraFreq: parseString(map['loraFreq'] ?? map['frekuensi'], AppConstants.defaultLoraFreq),
      rssi: parseInt(map['rssi'], AppConstants.defaultRssi),
      macAddress: parseString(map['mac'] ?? map['macAddress'], AppConstants.defaultMacAddress),
      batteryPercent: rawBattery,
      batteryVoltage: parseDouble(
        map['voltage'] ?? map['tegangan'] ?? map['batteryVoltage'],
        AppConstants.defaultBatteryVoltage,
      ),
      firmwareVersion: parseString(
        map['firmware'] ?? map['firmwareVersion'],
        AppConstants.defaultFirmwareVersion,
      ),
      dataSource: parseString(map['source'], 'gateway'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nodeId': nodeId,
      'suhu': suhu,
      'do': doValue,
      'turbidity': turbidity,
      'jarak': jarak,
      'status': status.label,
      'waktu': waktu,
      'lokasi': location,
      'loraFreq': loraFreq,
      'rssi': rssi,
      'mac': macAddress,
      'battery': batteryPercent,
      'voltage': batteryVoltage,
      'firmware': firmwareVersion,
      'source': dataSource,
    };
  }

  /// Checks if data is fresh (within 20 minutes)
  bool get isFresh {
    final dt = DateFormatter.tryParseDateTime(waktu);
    if (dt == null || DateFormatter.isUncalibratedRTC(dt)) return false;
    final diff = DateTime.now().difference(dt);
    return !diff.isNegative && diff <= AppConstants.dataFreshnessThreshold;
  }

  SensorData copyWith({
    String? id,
    String? nodeId,
    double? suhu,
    double? doValue,
    double? turbidity,
    double? jarak,
    WaterStatus? status,
    String? waktu,
    String? location,
    String? loraFreq,
    int? rssi,
    String? macAddress,
    int? batteryPercent,
    double? batteryVoltage,
    String? firmwareVersion,
    String? dataSource,
  }) {
    return SensorData(
      id: id ?? this.id,
      nodeId: nodeId ?? this.nodeId,
      suhu: suhu ?? this.suhu,
      doValue: doValue ?? this.doValue,
      turbidity: turbidity ?? this.turbidity,
      jarak: jarak ?? this.jarak,
      status: status ?? this.status,
      waktu: waktu ?? this.waktu,
      location: location ?? this.location,
      loraFreq: loraFreq ?? this.loraFreq,
      rssi: rssi ?? this.rssi,
      macAddress: macAddress ?? this.macAddress,
      batteryPercent: batteryPercent ?? this.batteryPercent,
      batteryVoltage: batteryVoltage ?? this.batteryVoltage,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      dataSource: dataSource ?? this.dataSource,
    );
  }
}
