import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_kja/core/constants/app_constants.dart';
import 'package:smart_kja/core/utils/date_formatter.dart';
import 'package:smart_kja/data/models/sensor_data.dart';
import 'package:smart_kja/data/repositories/sensor_repository.dart';
import 'package:smart_kja/data/services/local_storage_service.dart';
import 'package:smart_kja/viewmodels/chart_viewmodel.dart';
import 'package:smart_kja/viewmodels/dashboard_viewmodel.dart';
import 'package:smart_kja/viewmodels/history_viewmodel.dart';
import 'package:smart_kja/viewmodels/settings_viewmodel.dart';

class FakeSensorRepository implements SensorRepository {
  final StreamController<SensorData?> streamController =
      StreamController<SensorData?>.broadcast();

  SensorData? cachedData;
  SensorData? latestData;
  List<SensorData> historyItems = [];

  @override
  Stream<SensorData?> getMonitoringStream() => streamController.stream;

  @override
  Future<SensorData?> getLatestMonitoringData() async => latestData;

  @override
  Future<List<SensorData>> getHistory({int limit = 50}) async =>
      historyItems.take(limit).toList();

  @override
  SensorData? getCachedSensorData() => cachedData;

  @override
  Future<void> cacheSensorData(SensorData data) async {
    cachedData = data;
  }

  void dispose() {
    streamController.close();
  }
}

String _formatTs(DateTime dt) {
  String p(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${p(dt.month)}-${p(dt.day)} ${p(dt.hour)}:${p(dt.minute)}:${p(dt.second)}';
}

void main() {
  group('SensorData & Threshold Invariants', () {
    test('isFresh returns true for recent data and false for stale data', () {
      final now = DateTime.now();
      final fresh = SensorData(
        suhu: 29.0,
        doValue: 6.2,
        turbidity: 14.0,
        jarak: 11.5,
        status: WaterStatus.aman,
        waktu: _formatTs(now.subtract(const Duration(minutes: 3))),
      );
      final stale = fresh.copyWith(
        waktu: _formatTs(now.subtract(const Duration(minutes: 45))),
      );

      expect(fresh.isFresh, isTrue);
      expect(stale.isFresh, isFalse);
    });

    test('AppConstants thresholds maintain logical ordering', () {
      expect(AppConstants.tempDangerLow, lessThan(AppConstants.tempSafeMin));
      expect(AppConstants.tempSafeMin, lessThan(AppConstants.tempSafeMax));
      expect(AppConstants.tempSafeMax, lessThan(AppConstants.tempDangerHigh));
      expect(AppConstants.doDangerLow, lessThan(AppConstants.doSafeMin));
      expect(AppConstants.turbidityMaxSafe, lessThan(AppConstants.turbidityMaxWarning));
    });

    test('DateFormatter.formatFreshness formats relative ages properly', () {
      final now = DateTime.now();
      expect(
        DateFormatter.formatFreshness(_formatTs(now.subtract(const Duration(seconds: 20)))),
        'Baru saja',
      );
      expect(
        DateFormatter.formatFreshness(_formatTs(now.subtract(const Duration(minutes: 7)))),
        '7 menit lalu',
      );
    });
  });

  group('DashboardViewModel Tests', () {
    late FakeSensorRepository repo;

    setUp(() {
      repo = FakeSensorRepository();
    });

    tearDown(() {
      repo.dispose();
    });

    test('loads cached snapshot, seeds sparklines, and reacts to BAHAYA stream event', () async {
      final now = DateTime.now();
      repo.cachedData = SensorData(
        suhu: 29.0,
        doValue: 6.5,
        turbidity: 12.0,
        jarak: 11.0,
        status: WaterStatus.aman,
        waktu: _formatTs(now.subtract(const Duration(minutes: 5))),
      );
      repo.historyItems = [
        repo.cachedData!,
        SensorData(
          suhu: 28.5,
          doValue: 6.2,
          turbidity: 14.0,
          jarak: 11.2,
          status: WaterStatus.aman,
          waktu: _formatTs(now.subtract(const Duration(minutes: 10))),
        ),
      ];
      repo.latestData = repo.cachedData;

      final vm = DashboardViewModel(repo);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(vm.sensorData, isNotNull);
      expect(vm.isLoading, isFalse);
      expect(vm.tempSparkline.length, 2);
      expect(vm.hazardTriggerCount, 0);

      // Push a BAHAYA reading over stream
      final dangerSample = SensorData(
        suhu: 36.2,
        doValue: 1.8,
        turbidity: 78.0,
        jarak: 14.2,
        status: WaterStatus.bahaya,
        waktu: _formatTs(now),
      );
      repo.streamController.add(dangerSample);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(vm.sensorData?.status, WaterStatus.bahaya);
      expect(vm.hazardTriggerCount, 1);
      expect(vm.tempSparkline.last, 36.2);
      expect(vm.formatTrendDelta(vm.tempDelta, '°C'), contains('+7,2 °C'));

      vm.dispose();
    });

    test('sets offline mode when stream emits error', () async {
      repo.cachedData = const SensorData(
        suhu: 29.5,
        doValue: 6.0,
        turbidity: 15.0,
        jarak: 12.0,
        status: WaterStatus.aman,
        waktu: '2026-12-10 10:00:00',
      );
      final vm = DashboardViewModel(repo);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      repo.streamController.addError(Exception('Network timeout'));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(vm.isOffline, isTrue);
      expect(vm.errorMessage, isNotNull);
      expect(vm.sensorData, isNotNull);

      vm.dispose();
    });
  });

  group('HistoryViewModel & ChartViewModel Tests', () {
    late FakeSensorRepository repo;

    setUp(() {
      repo = FakeSensorRepository();
      final now = DateTime.now();
      repo.historyItems = [
        SensorData(
          suhu: 30.0,
          doValue: 5.5,
          turbidity: 18.0,
          jarak: 11.0,
          status: WaterStatus.aman,
          waktu: _formatTs(now.subtract(const Duration(hours: 1))),
        ),
        SensorData(
          suhu: 33.5,
          doValue: 3.8,
          turbidity: 35.0,
          jarak: 12.0,
          status: WaterStatus.waspada,
          waktu: _formatTs(now.subtract(const Duration(days: 3))),
        ),
      ];
    });

    tearDown(() {
      repo.dispose();
    });

    test('HistoryViewModel filters by date range and exports CSV', () async {
      final vm = HistoryViewModel(repo);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(vm.historyList.length, 2);

      final today = DateTime.now();
      vm.setFilter(start: today, end: today);
      expect(vm.isFiltered, isTrue);
      expect(vm.historyList.length, 1);
      expect(vm.historyList.first.suhu, 30.0);

      vm.resetFilter();
      expect(vm.isFiltered, isFalse);
      expect(vm.historyList.length, 2);

      final csv = vm.generateCsvContent();
      expect(csv, contains('Tanggal,Jam,Suhu,DO,Turbidity,Status'));
      expect(csv, contains('30.0,5.5,18.0,AMAN'));
    });

    test('ChartViewModel computes min, avg, max and switches parameter', () async {
      final vm = ChartViewModel(repo);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      vm.setPeriod(ChartPeriod.days7);
      expect(vm.spots.length, 2);
      expect(vm.minValue, 30.0);
      expect(vm.maxValue, 33.5);
      expect(vm.avgValue, closeTo(31.75, 0.01));

      vm.setParameter(SensorParameter.doVal);
      expect(vm.minValue, 3.8);
      expect(vm.maxValue, 5.5);
    });
  });

  group('SettingsViewModel Persistence Tests', () {
    test('persists theme mode, alarm toggle, and last feeding time', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await LocalStorageService.init();
      final vm = SettingsViewModel(storage);

      expect(vm.themeMode, ThemeMode.system);
      expect(vm.notificationEnabled, isTrue);
      expect(vm.lastFeedingTime, isNull);

      await vm.setThemeMode(ThemeMode.dark);
      await vm.setNotificationEnabled(false);
      await vm.recordFeeding();

      expect(vm.themeMode, ThemeMode.dark);
      expect(vm.notificationEnabled, isFalse);
      expect(vm.lastFeedingTime, isNotNull);
      expect(storage.getThemeMode(), 'dark');
      expect(storage.isNotificationEnabled(), isFalse);
      expect(storage.getLastFeedingTime(), vm.lastFeedingTime);
    });
  });
}
