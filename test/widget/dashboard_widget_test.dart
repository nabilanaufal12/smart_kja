import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_kja/core/constants/app_colors.dart';
import 'package:smart_kja/core/constants/app_constants.dart';
import 'package:smart_kja/core/theme/app_theme.dart';
import 'package:smart_kja/data/models/sensor_data.dart';
import 'package:smart_kja/data/repositories/sensor_repository.dart';
import 'package:smart_kja/data/services/local_storage_service.dart';
import 'package:smart_kja/viewmodels/chart_viewmodel.dart';
import 'package:smart_kja/viewmodels/dashboard_viewmodel.dart';
import 'package:smart_kja/viewmodels/history_viewmodel.dart';
import 'package:smart_kja/viewmodels/settings_viewmodel.dart';
import 'package:smart_kja/views/chart/chart_screen.dart';
import 'package:smart_kja/views/dashboard/dashboard_screen.dart';
import 'package:smart_kja/views/dashboard/widgets/sensor_card.dart';
import 'package:smart_kja/views/dashboard/widgets/status_banner_card.dart';
import 'package:smart_kja/views/history/history_screen.dart';
import 'package:smart_kja/views/profile/profile_screen.dart';

class _WidgetFakeSensorRepository implements SensorRepository {
  final StreamController<SensorData?> controller =
      StreamController<SensorData?>.broadcast();
  SensorData? latest;
  List<SensorData> history = [];

  @override
  Stream<SensorData?> getMonitoringStream() => controller.stream;

  @override
  Future<SensorData?> getLatestMonitoringData() async => latest;

  @override
  Future<List<SensorData>> getHistory({int limit = 50}) async => history;

  @override
  SensorData? getCachedSensorData() => latest;

  @override
  Future<void> cacheSensorData(SensorData data) async {
    latest = data;
  }

  void dispose() => controller.close();
}

String _nowFormatted([Duration subtract = Duration.zero]) {
  final dt = DateTime.now().subtract(subtract);
  String p(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${p(dt.month)}-${p(dt.day)} ${p(dt.hour)}:${p(dt.minute)}:${p(dt.second)}';
}

void main() {
  setUpAll(() {
    // Prevent HTTP font lookup errors inside offline flutter_test runner
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Core Widget Tests', () {
    testWidgets('StatusBannerCard renders AMAN, WASPADA, BAHAYA, UNKNOWN states', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  StatusBannerCard(status: WaterStatus.aman, onTap: () => tapped = true),
                  const StatusBannerCard(status: WaterStatus.waspada),
                  const StatusBannerCard(status: WaterStatus.bahaya),
                  const StatusBannerCard(status: WaterStatus.unknown),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Kondisi Air Aman'), findsOneWidget);
      expect(find.text('Perlu Perhatian'), findsOneWidget);
      expect(find.text('Kualitas Air Kritis!'), findsOneWidget);
      expect(find.text('Status Tidak Valid'), findsOneWidget);

      await tester.tap(find.text('Kondisi Air Aman'));
      expect(tapped, isTrue);
    });

    testWidgets('SensorCard renders metric and handles single-point sparkline', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SensorCard(
              label: 'Suhu Air',
              safeRange: 'Optimal: 27.0 – 32.0 °C',
              value: 29.5,
              unit: '°C',
              icon: Icons.device_thermostat_rounded,
              accentColor: AppColors.suhuAccent,
              iconContainerColor: AppColors.errorContainer,
              statusChip: 'Optimal',
              statusColor: AppColors.statusSafe,
              sparklineData: [29.5],
              trendSubtitle: 'Menunggu tren',
            ),
          ),
        ),
      );

      expect(find.text('Suhu Air'), findsOneWidget);
      expect(find.text('29,5'), findsOneWidget);
      expect(find.text('Optimal'), findsOneWidget);
    });
  });

  group('Screen Integration Widget Tests', () {
    late _WidgetFakeSensorRepository repo;
    late LocalStorageService storage;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = await LocalStorageService.init();
      repo = _WidgetFakeSensorRepository();
      final sample = SensorData(
        suhu: 29.4,
        doValue: 6.45,
        turbidity: 14.0,
        jarak: 11.8,
        status: WaterStatus.aman,
        waktu: _nowFormatted(),
      );
      repo.latest = sample;
      repo.history = [
        sample,
        sample.copyWith(
          suhu: 29.0,
          waktu: _nowFormatted(const Duration(minutes: 5)),
        ),
      ];
    });

    tearDown(() {
      repo.dispose();
    });

    Widget wrapWithProviders(Widget child) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsViewModel(storage)),
          ChangeNotifierProvider(create: (_) => DashboardViewModel(repo)),
          ChangeNotifierProvider(create: (_) => HistoryViewModel(repo)),
          ChangeNotifierProvider(create: (_) => ChartViewModel(repo)),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
        ),
      );
    }

    testWidgets('DashboardScreen renders Kampung Madong, sensor cards, and records feeding', (tester) async {
      bool openedHistory = false;
      await tester.pumpWidget(
        wrapWithProviders(
          DashboardScreen(onOpenHistory: () => openedHistory = true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('${AppConstants.deviceName} • ${AppConstants.deviceLocationShort}'), findsWidgets);
      expect(find.text('Suhu Air'), findsOneWidget);
      expect(find.text('Oksigen Terlarut (DO)'), findsOneWidget);
      expect(find.text('Kekeruhan Air (Turbidity)'), findsOneWidget);
      expect(find.text('Pembaruan Data'), findsOneWidget);
      expect(find.text('Jadwal Tebar Pakan Aman'), findsOneWidget);

      // Tap "Semua Data"
      await tester.tap(find.text('Semua Data'));
      expect(openedHistory, isTrue);

      // Scroll to bottom and tap "Catat"
      await tester.scrollUntilVisible(
        find.text('Catat'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();
      expect(find.text('Pemberian pakan berhasil dicatat!'), findsOneWidget);
    });

    testWidgets('ProfileScreen shows live device telemetry and location without user account or logout', (tester) async {
      repo.latest = repo.latest!.copyWith(
        rssi: -84,
        batteryPercent: 62,
        batteryVoltage: 3.89,
        firmwareVersion: 'v2.5.0',
      );
      await tester.pumpWidget(wrapWithProviders(const ProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Status Alat & Lokasi'), findsOneWidget);
      expect(find.text(AppConstants.deviceName), findsOneWidget);
      expect(find.text(AppConstants.deviceLocation), findsOneWidget);
      expect(find.text('-84 dBm (Sedang)'), findsOneWidget);
      expect(find.text('62%'), findsOneWidget);
      expect(find.text('v2.5.0'), findsOneWidget);
      expect(find.text('Keluar dari Akun (Logout)'), findsNothing);
    });

    testWidgets('HistoryScreen displays telemetry rows and CSV export dialog', (tester) async {
      await tester.pumpWidget(wrapWithProviders(const HistoryScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Monitoring'), findsOneWidget);
      expect(find.text('Ekspor CSV'), findsOneWidget);

      await tester.tap(find.text('Ekspor CSV'));
      await tester.pumpAndSettle();
      expect(find.text('Ekspor Data CSV'), findsOneWidget);
      expect(find.text('Salin CSV'), findsOneWidget);
      expect(find.text('Simpan .CSV'), findsOneWidget);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') return null;
        return null;
      });
      await tester.tap(find.text('Salin CSV'));
      await tester.pumpAndSettle();
      expect(find.text('Data CSV berhasil disalin ke clipboard!'), findsOneWidget);
    });

    testWidgets('DashboardScreen displays SIMULASI badge for simulator payload & ChartScreen opens threshold rules', (tester) async {
      repo.latest = repo.latest!.copyWith(dataSource: 'simulator');
      await tester.pumpWidget(
        wrapWithProviders(
          DashboardScreen(onOpenHistory: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SIMULASI'), findsOneWidget);
      expect(
        find.text('Sumber Data: Web Simulator IoT (perangkat lapangan sedang nonaktif).'),
        findsOneWidget,
      );

      // Verify ChartScreen in dark theme and functional threshold rules button
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SettingsViewModel(storage)),
            ChangeNotifierProvider(create: (_) => DashboardViewModel(repo)),
            ChangeNotifierProvider(create: (_) => HistoryViewModel(repo)),
            ChangeNotifierProvider(create: (_) => ChartViewModel(repo)),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ChartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Aturan Ambang Batas Air'), findsOneWidget);
      await tester.tap(find.byTooltip('Aturan Ambang Batas Air'));
      await tester.pumpAndSettle();
      expect(find.text('Aturan Ambang Batas'), findsOneWidget);
    });
  });
}
