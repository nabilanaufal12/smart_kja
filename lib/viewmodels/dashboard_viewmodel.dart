import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/utils/date_formatter.dart';
import '../data/models/sensor_data.dart';
import '../data/repositories/sensor_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  final SensorRepository _sensorRepository;
  StreamSubscription<SensorData?>? _streamSubscription;

  SensorData? _sensorData;
  bool _isLoading = true;
  bool _isOffline = false;
  String? _errorMessage;

  // Mini sparklines data (up to 6 chronological points)
  List<double> _tempSparkline = [];
  List<double> _doSparkline = [];
  List<double> _turbiditySparkline = [];
  String? _lastSparklineTimestamp;

  // Hazard notification trigger tracking
  WaterStatus? _previousStatus;
  String? _lastHazardTimestamp;
  int _hazardTriggerCount = 0;

  DashboardViewModel(this._sensorRepository) {
    _initData();
  }

  SensorData? get sensorData => _sensorData;
  bool get isLoading => _isLoading;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;
  int get hazardTriggerCount => _hazardTriggerCount;

  List<double> get tempSparkline => _tempSparkline;
  List<double> get doSparkline => _doSparkline;
  List<double> get turbiditySparkline => _turbiditySparkline;

  double get tempDelta => _calcDelta(_tempSparkline);
  double get doDelta => _calcDelta(_doSparkline);
  double get turbidityDelta => _calcDelta(_turbiditySparkline);

  double _calcDelta(List<double> series) {
    if (series.length < 2) return 0.0;
    return series.last - series[series.length - 2];
  }

  String formatTrendDelta(double delta, String unit, {int fractionDigits = 1}) {
    if (_tempSparkline.length < 2 && _doSparkline.length < 2) {
      return 'Menunggu tren';
    }
    final threshold = fractionDigits >= 2 ? 0.01 : 0.05;
    if (delta.abs() < threshold) {
      return 'Stabil (±0 $unit)';
    }
    final sign = delta > 0 ? '+' : '-';
    final formatted = DateFormatter.formatDecimal(delta.abs(), fractionDigits: fractionDigits);
    return '$sign$formatted $unit dr sblmnya';
  }

  Future<void> _initData() async {
    // 1. Load cached snapshot first for instant display
    final cached = _sensorRepository.getCachedSensorData();
    if (cached != null) {
      _applyIncomingData(cached, fromStream: false);
    }

    // 2. Seed sparklines from recent /history entries
    await _seedSparklinesFromHistory();

    // 3. Fetch latest /monitoring snapshot directly
    try {
      final latest = await _sensorRepository.getLatestMonitoringData();
      if (latest != null) {
        _isOffline = false;
        _errorMessage = null;
        _applyIncomingData(latest, fromStream: false);
      }
    } catch (e) {
      debugPrint('Init monitoring fetch error: $e');
    }

    // 4. Ensure loading stops even if RTDB is temporarily empty
    if (_isLoading) {
      _isLoading = false;
      notifyListeners();
    }

    // 5. Subscribe to real-time stream
    _subscribeToStream();
  }

  Future<void> _seedSparklinesFromHistory() async {
    try {
      final history = await _sensorRepository.getHistory(limit: 6);
      if (history.isEmpty) return;

      // Chronological order (oldest -> newest)
      final ordered = List<SensorData>.from(history)
        ..sort((a, b) => a.waktu.compareTo(b.waktu));

      _tempSparkline = ordered.map((e) => e.suhu).toList();
      _doSparkline = ordered.map((e) => e.doValue).toList();
      _turbiditySparkline = ordered.map((e) => e.turbidity).toList();
      _lastSparklineTimestamp = ordered.last.waktu;
      notifyListeners();
    } catch (e) {
      debugPrint('Seed sparklines error: $e');
    }
  }

  void _subscribeToStream() {
    _streamSubscription?.cancel();
    _streamSubscription = _sensorRepository.getMonitoringStream().listen(
      (data) {
        if (data != null) {
          _isOffline = false;
          _errorMessage = null;
          _applyIncomingData(data, fromStream: true);
        }
      },
      onError: (error) {
        _isOffline = true;
        _errorMessage = 'Gagal menyambung ke server. Menampilkan data tersimpan.';
        _sensorData ??= _sensorRepository.getCachedSensorData();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void _applyIncomingData(SensorData data, {required bool fromStream}) {
    _sensorData = data;
    _isLoading = false;

    // Append to sparkline only if timestamp is new
    if (_lastSparklineTimestamp != data.waktu) {
      _tempSparkline = _appendPoint(_tempSparkline, data.suhu);
      _doSparkline = _appendPoint(_doSparkline, data.doValue);
      _turbiditySparkline = _appendPoint(_turbiditySparkline, data.turbidity);
      _lastSparklineTimestamp = data.waktu;
    }

    // Trigger hazard counter on live stream transition or new BAHAYA reading
    if (fromStream && data.status == WaterStatus.bahaya) {
      final isNewEvent = _previousStatus != WaterStatus.bahaya ||
          _lastHazardTimestamp != data.waktu;
      if (isNewEvent) {
        _hazardTriggerCount += 1;
        _lastHazardTimestamp = data.waktu;
      }
    }
    _previousStatus = data.status;

    notifyListeners();
  }

  List<double> _appendPoint(List<double> list, double nextVal) {
    final updated = [...list, nextVal];
    if (updated.length > 6) {
      return updated.sublist(updated.length - 6);
    }
    return updated;
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _seedSparklinesFromHistory();
      final latest = await _sensorRepository.getLatestMonitoringData();
      if (latest != null) {
        _isOffline = false;
        _applyIncomingData(latest, fromStream: false);
      }
      _subscribeToStream();
    } catch (e) {
      _errorMessage = 'Gagal memperbarui data';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _streamSubscription?.cancel();
    super.dispose();
  }
}
