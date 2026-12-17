import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/sensor_helpers.dart';
import '../../data/models/water_status.dart';
import '../../viewmodels/dashboard_viewmodel.dart';
import '../../viewmodels/settings_viewmodel.dart';
import '../profile/water_status_rules_screen.dart';
import 'widgets/status_banner_card.dart';
import 'widgets/sensor_card.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenHistory;

  const DashboardScreen({
    super.key,
    this.onOpenHistory,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _handledHazardCount = 0;

  void _checkAndTriggerHazardAlert(
    BuildContext context,
    DashboardViewModel vm,
    SettingsViewModel settingsVm,
  ) {
    if (vm.hazardTriggerCount <= _handledHazardCount) return;
    _handledHazardCount = vm.hazardTriggerCount;

    if (!settingsVm.notificationEnabled) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.statusDanger,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.white),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'PERINGATAN BAHAYA! Kualitas air kritis, segera periksa keramba & aerator.',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final settingsVm = context.watch<SettingsViewModel>();
    _checkAndTriggerHazardAlert(context, vm, settingsVm);

    final data = vm.sensorData;
    final isLive = !vm.isOffline && (data?.isFresh ?? false);
    final liveChipLabel = vm.isOffline
        ? 'OFFLINE'
        : (isLive ? 'LIVE' : 'STANDBY');
    final liveChipColor = vm.isOffline
        ? AppColors.statusDanger
        : (isLive ? AppColors.statusSafe : AppColors.statusWarning);

    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: AppBar(
          backgroundColor: AppColors.surfaceOf(context).withValues(alpha: 0.95),
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          AppConstants.appName,
                          style: AppTextStyles.titleMd(color: AppColors.primary).copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: liveChipColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            liveChipLabel,
                            style: AppTextStyles.labelCaps(color: liveChipColor).copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (data?.isSimulated == true) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'SIMULASI',
                              style: AppTextStyles.labelCaps(color: AppColors.primary).copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${AppConstants.deviceName} • ${AppConstants.deviceLocationShort}',
                      style: AppTextStyles.bodySm(color: AppColors.mutedTextOf(context)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                tooltip: 'Aturan Ambang Batas Air',
                icon: Stack(
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 24, color: AppColors.onSurfaceVariant),
                    if (data != null && data.status != WaterStatus.aman)
                      Positioned(
                        right: 1,
                        top: 1,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.statusDanger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WaterStatusRulesScreen()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => vm.refresh(),
        color: AppColors.primary,
        child: _buildBody(context, vm, settingsVm),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    DashboardViewModel vm,
    SettingsViewModel settingsVm,
  ) {
    if (vm.isLoading && vm.sensorData == null) {
      return _buildLoadingSkeleton();
    }

    if (vm.sensorData == null) {
      return _buildErrorState(context, vm);
    }

    final data = vm.sensorData!;
    final isFresh = data.isFresh;
    final isLive = !vm.isOffline && isFresh;

    // 3-tier Temperature status matching AppConstants
    final bool tempOptimal =
        data.suhu >= AppConstants.tempSafeMin && data.suhu <= AppConstants.tempSafeMax;
    final bool tempWarning = !tempOptimal &&
        data.suhu >= AppConstants.tempDangerLow &&
        data.suhu <= AppConstants.tempDangerHigh;
    final String tempChip = tempOptimal
        ? 'Optimal'
        : (tempWarning ? 'Waspada' : 'Bahaya');
    final Color tempColor = tempOptimal
        ? AppColors.statusSafe
        : (tempWarning ? AppColors.statusWarning : AppColors.statusDanger);

    // 3-tier DO status matching AppConstants
    final String doChip = data.doValue >= AppConstants.doSafeMin
        ? 'Normal'
        : (data.doValue >= AppConstants.doDangerLow ? 'Waspada' : 'Kritis');
    final Color doColor = data.doValue >= AppConstants.doSafeMin
        ? AppColors.statusSafe
        : (data.doValue >= AppConstants.doDangerLow
            ? AppColors.statusWarning
            : AppColors.statusDanger);

    // 3-tier Turbidity status matching AppConstants
    final String turbChip = data.turbidity <= AppConstants.turbidityMaxSafe
        ? 'Jernih'
        : (data.turbidity <= AppConstants.turbidityMaxWarning ? 'Agak Keruh' : 'Keruh Kritis');
    final Color turbColor = data.turbidity <= AppConstants.turbidityMaxSafe
        ? AppColors.statusSafe
        : (data.turbidity <= AppConstants.turbidityMaxWarning
            ? AppColors.statusWarning
            : AppColors.statusDanger);

    final String lastFeedDisplay = settingsVm.lastFeedingTime != null
        ? 'Terakhir dicatat: ${DateFormatter.formatFreshness(settingsVm.lastFeedingTime)}'
        : 'Belum dicatat hari ini';

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // 1. Dynamic Blue Header Context (Stitch Lake Context Banner)
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Location Pill & Live/Standby/Offline Chip
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.cardOf(context),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${AppConstants.deviceName} • ${AppConstants.deviceLocationShort}',
                              style: AppTextStyles.bodyMd().copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textOf(context),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          vm.isOffline
                              ? Icons.cloud_off_rounded
                              : (isFresh ? Icons.sensors_rounded : Icons.schedule_rounded),
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          vm.isOffline ? 'OFFLINE' : (isFresh ? 'LIVE' : 'DATA LAMA'),
                          style: AppTextStyles.labelCaps(color: Colors.white).copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Freshness subtitle
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    color: Colors.white.withValues(alpha: 0.85),
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Pembaruan: ${DateFormatter.formatFull(data.waktu)} (${DateFormatter.formatFreshness(data.waktu)})',
                      style: AppTextStyles.bodySm(color: Colors.white.withValues(alpha: 0.85)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. Overlapping Section (Soft Overlap Card)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Transform.translate(
            offset: const Offset(0, -14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status Banner Card
                StatusBannerCard(
                  status: data.status,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WaterStatusRulesScreen()),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Offline or Stale Data Notice
                if (vm.isOffline)
                  _buildNoticeBanner(
                    icon: Icons.cloud_off_rounded,
                    text: 'Anda sedang offline. Menampilkan data tersimpan terakhir.',
                    color: AppColors.statusWarning,
                  )
                else if (!isFresh)
                  _buildNoticeBanner(
                    icon: Icons.schedule_rounded,
                    text: 'Data belum diperbarui lebih dari 20 menit (${DateFormatter.formatFreshness(data.waktu)}).',
                    color: AppColors.statusWarning,
                  ),
                if (data.isSimulated)
                  _buildNoticeBanner(
                    icon: Icons.science_rounded,
                    text: 'Sumber Data: Web Simulator IoT (perangkat lapangan sedang nonaktif).',
                    color: AppColors.primary,
                  ),

                const SizedBox(height: 4),

                // Section Header: Parameter Kualitas Air
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Parameter Kualitas Air',
                          style: AppTextStyles.titleMd().copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textOf(context),
                          ),
                        ),
                      ],
                    ),
                    InkWell(
                      onTap: widget.onOpenHistory,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Semua Data',
                              style: AppTextStyles.bodySm(color: AppColors.primary).copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 3. Telemetry Sensor Cards Stack
                // Sensor 1: Suhu Air
                SensorCard(
                  label: 'Suhu Air',
                  safeRange: 'Optimal: 27.0 – 32.0 °C',
                  value: data.suhu,
                  unit: '°C',
                  icon: Icons.device_thermostat_rounded,
                  accentColor: AppColors.suhuAccent,
                  iconContainerColor: AppColors.errorContainer.withValues(alpha: 0.7),
                  statusChip: tempChip,
                  statusColor: tempColor,
                  sparklineData: vm.tempSparkline,
                  trendSubtitle: vm.formatTrendDelta(vm.tempDelta, '°C', fractionDigits: 1),
                  fractionDigits: 1,
                ),
                const SizedBox(height: 12),

                // Sensor 2: Oksigen Terlarut (DO)
                SensorCard(
                  label: 'Oksigen Terlarut (DO)',
                  safeRange: 'Batas aman: ≥ 5.0 mg/L',
                  value: data.doValue,
                  unit: 'mg/L',
                  icon: Icons.water_drop_rounded,
                  accentColor: AppColors.doAccent,
                  iconContainerColor: AppColors.primaryFixed,
                  statusChip: doChip,
                  statusColor: doColor,
                  sparklineData: vm.doSparkline,
                  trendSubtitle: vm.formatTrendDelta(vm.doDelta, 'mg/L', fractionDigits: 2),
                  fractionDigits: 2,
                ),
                const SizedBox(height: 12),

                // Sensor 3: Kekeruhan Air (Turbidity)
                SensorCard(
                  label: 'Kekeruhan Air (Turbidity)',
                  safeRange: 'Batas jernih: 0.0 – 25.0 NTU',
                  value: data.turbidity,
                  unit: 'NTU',
                  icon: Icons.blur_on_rounded,
                  accentColor: AppColors.turbidityAccent,
                  iconContainerColor: AppColors.tertiaryFixed,
                  statusChip: turbChip,
                  statusColor: turbColor,
                  sparklineData: vm.turbiditySparkline,
                  trendSubtitle: vm.formatTrendDelta(vm.turbidityDelta, 'NTU', fractionDigits: 1),
                  fractionDigits: 1,
                ),
                const SizedBox(height: 16),

                // 4. IoT Node Telemetry & Freshness Grid (2 Columns)
                Row(
                  children: [
                    // Jarak Node
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cardOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.outlineOf(context).withValues(alpha: 0.4)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.radar_rounded, size: 18, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Jarak Node',
                                    style: AppTextStyles.bodySm().copyWith(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${DateFormatter.formatDecimal(data.jarak, fractionDigits: 1)} m',
                              style: AppTextStyles.titleMd().copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pos Pantau ${AppConstants.deviceLocationShort}',
                              style: AppTextStyles.labelSm(color: AppColors.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Kesegaran Data Live
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cardOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.outlineOf(context).withValues(alpha: 0.4)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.sync_rounded,
                                  size: 18,
                                  color: isLive ? AppColors.statusSafe : AppColors.statusWarning,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Pembaruan Data',
                                    style: AppTextStyles.bodySm().copyWith(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              DateFormatter.formatFreshness(data.waktu),
                              style: AppTextStyles.titleMd().copyWith(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              vm.isOffline
                                  ? 'Mode Cache Lokal'
                                  : (isLive ? 'Aliran Real-time Aktif' : 'Data > 20 Menit'),
                              style: AppTextStyles.labelSm(
                                color: isLive ? AppColors.statusSafe : AppColors.statusWarning,
                              ).copyWith(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 5. Alert Status & Fish Welfare Quick Notification
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WaterStatusRulesScreen()),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: data.status == WaterStatus.aman
                          ? AppColors.primaryFixed.withValues(alpha: 0.4)
                          : SensorHelpers.getStatusColor(data.status).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Icon(
                            SensorHelpers.getStatusIcon(data.status),
                            color: data.status == WaterStatus.aman
                                ? AppColors.primary
                                : SensorHelpers.getStatusColor(data.status),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                switch (data.status) {
                                  WaterStatus.aman => 'Tidak Ada Peringatan Bahaya',
                                  WaterStatus.waspada => 'Peringatan Kualitas Air (Waspada)',
                                  WaterStatus.bahaya => 'BAHAYA! Kondisi Perairan Kritis',
                                  WaterStatus.unknown => 'Status Data Tidak Valid',
                                },
                                style: AppTextStyles.bodyMd().copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textOf(context),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                switch (data.status) {
                                  WaterStatus.aman => 'Kualitas air stabil – jadwal tebar pakan aman dilakukan.',
                                  WaterStatus.waspada => 'Kurangi porsi pakan sementara dan pantau aerasi.',
                                  WaterStatus.bahaya => 'Hentikan pakan & segera nyalakan kincir/aerator tambak!',
                                  WaterStatus.unknown => 'Payload status tidak dikenali — periksa node sensor/simulator.',
                                },
                                style: AppTextStyles.bodySm(color: AppColors.mutedTextOf(context)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.onSurfaceVariant,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 6. Adaptive Feeding Recommendation Card
                _buildFeedingCard(context, data.status, lastFeedDisplay, settingsVm),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoticeBanner({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySm(
                color: color == AppColors.primary
                    ? (AppColors.isDark(context) ? AppColors.primaryDark : AppColors.primary)
                    : (AppColors.isDark(context) ? AppColors.statusWarningDark : const Color(0xFFB45309)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedingCard(
    BuildContext context,
    WaterStatus status,
    String lastFeedDisplay,
    SettingsViewModel settingsVm,
  ) {
    final bool isDanger = status == WaterStatus.bahaya;
    final bool isWarning = status == WaterStatus.waspada;
    final bool isUnknown = status == WaterStatus.unknown;
    final bool blockFeeding = isDanger || isUnknown;

    final Color iconBg = isDanger
        ? AppColors.statusDanger.withValues(alpha: 0.12)
        : (isWarning
            ? AppColors.statusWarning.withValues(alpha: 0.12)
            : (isUnknown
                ? AppColors.statusUnknown.withValues(alpha: 0.12)
                : AppColors.primaryFixed));
    final Color iconColor = isDanger
        ? AppColors.statusDanger
        : (isWarning
            ? AppColors.statusWarning
            : (isUnknown ? AppColors.statusUnknown : AppColors.primary));

    final String title = switch (status) {
      WaterStatus.bahaya => 'Tunda Pemberian Pakan',
      WaterStatus.waspada => 'Kurangi Porsi Pakan (50%)',
      WaterStatus.unknown => 'Verifikasi Status Air Dahulu',
      WaterStatus.aman => 'Jadwal Tebar Pakan Aman',
    };
    final String subtitle = switch (status) {
      WaterStatus.bahaya => 'Air kritis — fokus aerasi dahulu • $lastFeedDisplay',
      WaterStatus.waspada => 'Pemberian terbatas sesuai kondisi • $lastFeedDisplay',
      WaterStatus.unknown => 'Status sensor belum valid • $lastFeedDisplay',
      WaterStatus.aman => 'Porsi optimal 100% • $lastFeedDisplay',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDanger
              ? AppColors.statusDanger.withValues(alpha: 0.35)
              : (isUnknown
                  ? AppColors.statusUnknown.withValues(alpha: 0.35)
                  : AppColors.outlineOf(context).withValues(alpha: 0.4)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDanger
                  ? Icons.no_meals_rounded
                  : (isUnknown ? Icons.help_outline_rounded : Icons.set_meal_rounded),
              color: iconColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMd().copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySm(color: AppColors.mutedTextOf(context)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: blockFeeding
                ? null
                : () async {
                    await settingsVm.recordFeeding();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pemberian pakan berhasil dicatat!')),
                      );
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: isWarning ? AppColors.statusWarning : AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(84, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              isDanger ? 'Tunda' : (isUnknown ? 'Tunggu' : 'Catat'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3.5,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Menghubungkan Sensor KJA...',
              style: AppTextStyles.titleMd().copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Mengambil data telemetri realtime ${AppConstants.deviceLocationShort}',
              style: AppTextStyles.bodyMd(color: AppColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, DashboardViewModel vm) {
    final bool isEmptyState = vm.errorMessage == null;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isEmptyState
                        ? Icons.sensors_off_rounded
                        : Icons.signal_wifi_connected_no_internet_4_rounded,
                    size: 64,
                    color: AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isEmptyState ? 'Menunggu Data Sensor' : 'Terjadi Kesalahan',
                    style: AppTextStyles.titleLg(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.errorMessage ??
                        'Belum ada data masuk dari ${AppConstants.deviceName}. Kirim data dari alat atau Web Simulator lalu tekan Muat Ulang.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMd(color: AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => vm.refresh(),
                    child: Text(isEmptyState ? 'Muat Ulang' : 'Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
