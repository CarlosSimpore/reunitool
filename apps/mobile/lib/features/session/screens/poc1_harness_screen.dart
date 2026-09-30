import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/fake_meeting_repository.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/services/device_health_service.dart';
import '../../../core/services/device_matrix_service.dart';
import '../../../core/services/fake_device_health_service.dart';
import '../../../core/services/media_sync_backend.dart';
import '../../../core/services/resilient_capture_engine.dart';
import '../../../core/services/resumable_chunk_sync_engine.dart';
import '../../../core/storage/local_manifest_database.dart';
import '../../../core/theme/app_theme.dart';
import '../widgets/assisted_marker_drawer.dart';

class POC1CaptureHarnessScreen extends StatefulWidget {
  final ResilientCaptureEngine engine;
  final LocalManifestDatabase manifestDb;
  final DeviceHealthService? deviceHealthService;
  final MeetingRepository? repository;
  final bool autoRefresh;

  const POC1CaptureHarnessScreen({
    super.key,
    required this.engine,
    required this.manifestDb,
    this.deviceHealthService,
    this.repository,
    this.autoRefresh = true,
  });

  @override
  State<POC1CaptureHarnessScreen> createState() => _POC1CaptureHarnessScreenState();
}

class _POC1CaptureHarnessScreenState extends State<POC1CaptureHarnessScreen> {
  Timer? _refreshTimer;
  List<RecordingChunk> _chunks = [];
  List<LocalChunkRecord> _chunkRecords = [];
  List<TimelineGap> _gaps = [];
  CaptureSessionMetrics? _metrics;
  SessionSyncProgress? _syncProgress;
  String _activeSessionId = 'session_poc1_live';
  bool _isAirplaneModeSimulated = false;
  bool _isSyncing = false;

  // Ticket 4.5: Device Health & Safeguard state
  late final DeviceHealthService _deviceHealthService;
  StreamSubscription<DeviceHealthSnapshot>? _healthSub;
  StreamSubscription<HardwareSafeguardStatus>? _safeguardSub;
  DeviceHealthSnapshot? _healthSnapshot;
  HardwareSafeguardStatus _safeguardStatus = HardwareSafeguardStatus.nominal;

  // Ticket 4.6: Assisted Markers (SCR-M03)
  late final MeetingRepository _repository;
  bool _isAssistedConsoleOpen = false;

  // Ticket 4.7: Device Matrix & Support Profiles
  late final DeviceMatrixService _deviceMatrixService;
  late DeviceProfile _currentDeviceProfile;
  DeviceMatrixEvaluation? _matrixEvaluation;
  StreamSubscription<DeviceMatrixEvaluation>? _matrixSub;

  @override
  void initState() {
    super.initState();
    _deviceHealthService = widget.deviceHealthService ??
        widget.engine.deviceHealthService ??
        FakeDeviceHealthService();
    _repository = widget.repository ??
        FakeMeetingRepository(
          manifestDb: widget.manifestDb,
          deviceHealthService: _deviceHealthService,
        );
    _deviceMatrixService = widget.repository?.deviceMatrixService ??
        widget.engine.deviceMatrixService ??
        DefaultDeviceMatrixService();
    _currentDeviceProfile = widget.repository?.deviceProfile ??
        widget.engine.deviceProfile ??
        _deviceMatrixService.currentProfile;

    _healthSnapshot = _deviceHealthService.currentSnapshot;
    _safeguardStatus = _deviceHealthService.currentSafeguardStatus;
    _matrixEvaluation = _deviceMatrixService.evaluateDevice(
      _currentDeviceProfile,
      healthSnapshot: _healthSnapshot,
    );

    _healthSub = _deviceHealthService.onHealthChanged.listen((snap) {
      if (mounted) {
        setState(() {
          _healthSnapshot = snap;
          _matrixEvaluation = _deviceMatrixService.evaluateDevice(
            _currentDeviceProfile,
            healthSnapshot: snap,
          );
        });
      }
    });
    _safeguardSub = _deviceHealthService.onSafeguardStatusChanged.listen((status) {
      if (mounted) setState(() => _safeguardStatus = status);
    });
    _matrixSub = _deviceMatrixService.onEvaluationChanged.listen((eval) {
      if (mounted) setState(() => _matrixEvaluation = eval);
    });

    _checkStartupRecovery();
    if (widget.autoRefresh) {
      _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshData());
    }
  }

  @override
  void dispose() {
    _healthSub?.cancel();
    _safeguardSub?.cancel();
    _matrixSub?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkStartupRecovery() async {
    final result = await widget.engine.recoverUnsealedSessionOnStartup();
    if (result.sessionRecovered && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message ?? 'Session précédente récupérée avec succès.',
            style: const TextStyle(fontSize: 12),
          ),
          backgroundColor: AppTheme.primaryNavy,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      );
    }
    await _refreshData();
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    final active = widget.engine.activeSession;
    final currentSessionId = active?.sessionId ?? _activeSessionId;

    final chunks = await widget.manifestDb.getChunksForSession(currentSessionId);
    final chunkRecords = await widget.manifestDb.getChunkRecordsForSession(currentSessionId);
    final gaps = await widget.manifestDb.getGapsForSession(currentSessionId);
    SessionSyncProgress? syncProgress;
    try {
      syncProgress = await widget.manifestDb.getSessionSyncProgress(currentSessionId);
    } catch (_) {}

    CaptureSessionMetrics? metrics;
    if (chunks.isNotEmpty || gaps.isNotEmpty) {
      metrics = await widget.engine.getMetrics(currentSessionId);
    }

    if (mounted) {
      setState(() {
        _chunks = chunks;
        _chunkRecords = chunkRecords;
        _gaps = gaps;
        _metrics = metrics;
        _syncProgress = syncProgress;
      });
    }
  }

  Future<void> _triggerChunkSync() async {
    final active = widget.engine.activeSession;
    final currentSessionId = active?.sessionId ?? _activeSessionId;
    setState(() => _isSyncing = true);
    try {
      final syncEngine = ResumableChunkSyncEngine(
        manifestDb: widget.manifestDb,
        backend: FakeMediaSyncBackend(),
      );
      await syncEngine.syncSessionChunks(currentSessionId);
      await _refreshData();
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _purgeVerifiedChunks() async {
    final active = widget.engine.activeSession;
    final currentSessionId = active?.sessionId ?? _activeSessionId;
    await widget.manifestDb.purgeVerifiedChunksForSession(currentSessionId);
    await _refreshData();
  }

  Future<void> _toggleStartStop() async {
    if (widget.engine.isRecording || widget.engine.isInterrupted) {
      await widget.engine.stopCapture();
      await _refreshData();
    } else {
      if (_safeguardStatus == HardwareSafeguardStatus.blocked) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Démarrage refusé : sécurité matérielle critique (${_healthSnapshot?.activeIssues.join(" ; ") ?? "Seuils franchis"}).',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              backgroundColor: AppTheme.statusRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
          );
        }
        return;
      }

      _activeSessionId = 'session_poc1_${DateTime.now().millisecondsSinceEpoch}';
      try {
        await widget.engine.startCapture(
          sessionId: _activeSessionId,
          meetingId: 'meeting_poc1_test',
          tenantId: 'tenant_gouv_01',
          chunkDuration: const Duration(seconds: 60), // POC-1 baseline ~60s
        );
        await _refreshData();
      } on DeviceHealthBlockedException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.message,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
              ),
              backgroundColor: AppTheme.statusRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur démarrage : $e', style: const TextStyle(fontSize: 12)),
              backgroundColor: AppTheme.statusRed,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            ),
          );
        }
      }
    }
  }

  Future<void> _simulateCallInterruption() async {
    if (widget.engine.isRecording) {
      await widget.engine.handleInterruptionStart(GapReason.callIncoming);
      await _refreshData();
    }
  }

  Future<void> _resumeFromCallInterruption() async {
    if (widget.engine.isInterrupted) {
      await widget.engine.handleInterruptionResume();
      await _refreshData();
    }
  }

  void _toggleAirplaneMode() {
    setState(() {
      _isAirplaneModeSimulated = !_isAirplaneModeSimulated;
    });
  }

  Widget _buildHarnessDeviceHealthCard() {
    final snap = _healthSnapshot ?? _deviceHealthService.currentSnapshot;
    final status = _safeguardStatus;

    Color statusColor;
    IconData statusIcon;
    String statusLabel;

    switch (status) {
      case HardwareSafeguardStatus.blocked:
        statusColor = AppTheme.statusRed;
        statusIcon = Icons.gpp_bad_outlined;
        statusLabel = 'BLOQUÉ (CRITIQUE)';
        break;
      case HardwareSafeguardStatus.warning:
        statusColor = AppTheme.statusAmber;
        statusIcon = Icons.warning_amber_rounded;
        statusLabel = 'AVERTISSEMENT';
        break;
      case HardwareSafeguardStatus.recovered:
        statusColor = AppTheme.statusGreen;
        statusIcon = Icons.check_circle_outline;
        statusLabel = 'RÉTABLI';
        break;
      case HardwareSafeguardStatus.nominal:
        statusColor = AppTheme.statusGreen;
        statusIcon = Icons.verified_user_outlined;
        statusLabel = 'NOMINAL';
        break;
    }

    final storageColor = snap.isStorageCritical
        ? AppTheme.statusRed
        : (snap.isStorageWarning ? AppTheme.statusAmber : AppTheme.statusGreen);

    final batteryColor = snap.isBatteryCritical
        ? AppTheme.statusRed
        : (snap.isBatteryWarning ? AppTheme.statusAmber : AppTheme.statusGreen);

    return Card(
      key: const Key('card_harness_device_health'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: statusColor.withValues(alpha: 0.35)),
      ),
      color: statusColor.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 16),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'SANTÉ MATÉRIELLE (TICKET 4.5)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Container(
                  key: const Key('badge_harness_safeguard_status'),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Storage Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Stockage libre : ${snap.freeStorageMb < 1024 ? "${snap.freeStorageMb.toStringAsFixed(1)} Mo" : "${snap.freeStorageGb.toStringAsFixed(1)} Go"}',
                  style: TextStyle(fontSize: 11, color: storageColor, fontWeight: FontWeight.w600),
                ),
                Text(
                  snap.isStorageCritical
                      ? '< 150 Mo (Critique)'
                      : (snap.isStorageWarning ? '< 500 Mo (Alerte)' : 'OK'),
                  style: TextStyle(fontSize: 10, color: storageColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                key: const Key('gauge_harness_storage'),
                value: snap.freeStorageBytes <= 0
                    ? 0.0
                    : (snap.freeStorageBytes / (snap.totalStorageBytes > 0 ? snap.totalStorageBytes : 1)).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: AppTheme.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(storageColor),
              ),
            ),
            const SizedBox(height: 8),

            // Battery Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Batterie : ${snap.batteryPercentage}% ${snap.isCharging ? "(Secteur)" : "(Sur batterie)"}',
                  style: TextStyle(fontSize: 11, color: batteryColor, fontWeight: FontWeight.w600),
                ),
                Text(
                  snap.isBatteryCritical
                      ? '≤ 5% (Critique)'
                      : (snap.isBatteryWarning ? '≤ 15% (Alerte)' : 'OK'),
                  style: TextStyle(fontSize: 10, color: batteryColor),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                key: const Key('gauge_harness_battery'),
                value: snap.batteryLevel.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: AppTheme.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
              ),
            ),

            if (status == HardwareSafeguardStatus.blocked) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('banner_harness_safeguard_blocked'),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.statusRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusRed.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.block, size: 14, color: AppTheme.statusRed),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'CAPTATION BLOQUÉE : ${snap.activeIssues.join(" ; ")}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.statusRed),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (status == HardwareSafeguardStatus.warning) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('banner_harness_safeguard_warning'),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.statusAmber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusAmber.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, size: 14, color: AppTheme.statusAmber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'AVERTISSEMENT RESSOURCES : ${snap.activeIssues.join(" ; ")}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.statusAmber),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (status == HardwareSafeguardStatus.recovered) ...[
              const SizedBox(height: 8),
              Container(
                key: const Key('banner_harness_safeguard_recovered'),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.statusGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 14, color: AppTheme.statusGreen),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'CONDITIONS RÉTABLIES : Ressources revenues au niveau nominal.',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.statusGreen),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_deviceHealthService is FakeDeviceHealthService) ...[
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 6),
              const Text(
                'INJECTION CONTRÔLÉE (SIMULATEUR)',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  OutlinedButton(
                    key: const Key('btn_sim_low_storage_warning'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      _deviceHealthService.simulateStoragePressure(400 * 1024 * 1024); // 400 Mo (< 500 Mo)
                    },
                    child: const Text('Stockage 400Mo', style: TextStyle(fontSize: 10)),
                  ),
                  OutlinedButton(
                    key: const Key('btn_sim_low_storage_blocked'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      _deviceHealthService.simulateStoragePressure(100 * 1024 * 1024); // 100 Mo (< 150 Mo)
                    },
                    child: const Text('Stockage 100Mo', style: TextStyle(fontSize: 10)),
                  ),
                  OutlinedButton(
                    key: const Key('btn_sim_low_battery_warning'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      _deviceHealthService.simulateBatteryPressure(0.12, isCharging: false); // 12%
                    },
                    child: const Text('Batterie 12%', style: TextStyle(fontSize: 10)),
                  ),
                  OutlinedButton(
                    key: const Key('btn_sim_low_battery_blocked'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      _deviceHealthService.simulateBatteryPressure(0.04, isCharging: false); // 4%
                    },
                    child: const Text('Batterie 4%', style: TextStyle(fontSize: 10)),
                  ),
                  OutlinedButton(
                    key: const Key('btn_sim_plug_charger'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      final current = _deviceHealthService.currentSnapshot;
                      _deviceHealthService.updateHealth(isCharging: !current.isCharging);
                    },
                    child: Text(
                      snap.isCharging ? 'Débrancher' : 'Brancher Secteur',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                  OutlinedButton(
                    key: const Key('btn_sim_restore_nominal'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      _deviceHealthService.simulateNominalConditions();
                    },
                    child: const Text('Rétablir Nominal', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceMatrixCard() {
    final eval = _matrixEvaluation ??
        _deviceMatrixService.evaluateDevice(
          _currentDeviceProfile,
          healthSnapshot: _healthSnapshot,
        );
    final profile = _currentDeviceProfile;

    Color tierColor;
    IconData tierIcon;
    String tierLabel;

    switch (eval.tier) {
      case DeviceSupportTier.tier1Supported:
        tierColor = AppTheme.statusGreen;
        tierIcon = Icons.verified_outlined;
        tierLabel = 'TIER 1 - PLEINEMENT SUPPORTÉ';
        break;
      case DeviceSupportTier.tier2CompatibleDegraded:
        tierColor = AppTheme.statusAmber;
        tierIcon = Icons.warning_amber_rounded;
        tierLabel = 'TIER 2 - COMPATIBLE DÉGRADÉ';
        break;
      case DeviceSupportTier.unsupported:
        tierColor = AppTheme.statusRed;
        tierIcon = Icons.block_outlined;
        tierLabel = 'NON SUPPORTÉ';
        break;
    }

    return Card(
      key: const Key('card_harness_device_matrix'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: tierColor.withValues(alpha: 0.4)),
      ),
      color: tierColor.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(tierIcon, color: tierColor, size: 16),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'MATRICE APPAREILS & OS (TICKET 4.7 / POC-1)',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                Container(
                  key: const Key('badge_device_matrix_tier'),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: tierColor.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    tierLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: tierColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${profile.deviceModel} • ${profile.platform.toContractString()} ${profile.osVersion}${profile.apiLevel != null ? " (API ${profile.apiLevel})" : ""}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Profil Audio : ${profile.audioProfile.codec} @ ${profile.audioProfile.bitRate ~/ 1000} kbps • '
              'Garantie 2h continue : ${eval.canRecordTwoHoursOffline ? "CONFORME" : "NON GARANTIE"}',
              style: TextStyle(
                fontSize: 11,
                color: eval.canRecordTwoHoursOffline ? AppTheme.textSecondary : AppTheme.statusAmber,
                fontWeight: FontWeight.w500,
              ),
            ),

            if (eval.activeLimitations.isNotEmpty || eval.warnings.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...eval.activeLimitations.map(
                (lim) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 12, color: AppTheme.statusAmber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          lim,
                          style: const TextStyle(fontSize: 10, color: AppTheme.statusAmber, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ...eval.warnings.map(
                (w) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_outlined, size: 12, color: AppTheme.statusAmber),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          w,
                          style: const TextStyle(fontSize: 10, color: AppTheme.statusAmber, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (eval.blockingErrors.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...eval.blockingErrors.map(
                (err) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.cancel_outlined, size: 12, color: AppTheme.statusRed),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          err,
                          style: const TextStyle(fontSize: 10, color: AppTheme.statusRed, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 6),
            const Divider(),
            const SizedBox(height: 4),
            Text(
              eval.recoveryLimitsDescription,
              style: const TextStyle(
                fontSize: 9,
                color: AppTheme.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),

            const SizedBox(height: 8),
            const Text(
              'INJECTION PROFIL MATÉRIEL (SIMULATEUR MATRICE)',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                OutlinedButton(
                  key: const Key('btn_matrix_profile_pixel8_tier1'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentDeviceProfile = DeviceProfile.androidPixel8Tier1();
                      _matrixEvaluation = _deviceMatrixService.evaluateDevice(
                        _currentDeviceProfile,
                        healthSnapshot: _healthSnapshot,
                      );
                    });
                  },
                  child: const Text('Pixel 8 (Tier 1)', style: TextStyle(fontSize: 10)),
                ),
                OutlinedButton(
                  key: const Key('btn_matrix_profile_galaxy_tier2'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentDeviceProfile = DeviceProfile.androidGalaxyS21Tier2();
                      _matrixEvaluation = _deviceMatrixService.evaluateDevice(
                        _currentDeviceProfile,
                        healthSnapshot: _healthSnapshot,
                      );
                    });
                  },
                  child: const Text('Galaxy S21 (Tier 2)', style: TextStyle(fontSize: 10)),
                ),
                OutlinedButton(
                  key: const Key('btn_matrix_profile_iphone15_tier1'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentDeviceProfile = DeviceProfile.iosIphone15Tier1();
                      _matrixEvaluation = _deviceMatrixService.evaluateDevice(
                        _currentDeviceProfile,
                        healthSnapshot: _healthSnapshot,
                      );
                    });
                  },
                  child: const Text('iPhone 15 (Tier 1)', style: TextStyle(fontSize: 10)),
                ),
                OutlinedButton(
                  key: const Key('btn_matrix_profile_legacy_unsupported'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentDeviceProfile = DeviceProfile.androidLegacyApi29Unsupported();
                      _matrixEvaluation = _deviceMatrixService.evaluateDevice(
                        _currentDeviceProfile,
                        healthSnapshot: _healthSnapshot,
                      );
                    });
                  },
                  child: const Text('Legacy API 29 (Non Supporté)', style: TextStyle(fontSize: 10)),
                ),
                OutlinedButton(
                  key: const Key('btn_matrix_profile_no_mic_unsupported'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentDeviceProfile = DeviceProfile.missingMicrophoneUnsupported();
                      _matrixEvaluation = _deviceMatrixService.evaluateDevice(
                        _currentDeviceProfile,
                        healthSnapshot: _healthSnapshot,
                      );
                    });
                  },
                  child: const Text('Sans Micro (Non Supporté)', style: TextStyle(fontSize: 10)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.engine.activeSession;
    final isRecording = widget.engine.isRecording;
    final isInterrupted = widget.engine.isInterrupted;
    final isBlocked = !isRecording && !isInterrupted && _safeguardStatus == HardwareSafeguardStatus.blocked;

    return Scaffold(
      appBar: AppBar(
        title: const Text('POC-1 : Capture Résiliente'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isInterrupted
                    ? AppTheme.statusAmber.withValues(alpha: 0.1)
                    : isRecording
                        ? AppTheme.statusGreen.withValues(alpha: 0.1)
                        : AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isInterrupted
                      ? AppTheme.statusAmber
                      : isRecording
                          ? AppTheme.statusGreen
                          : AppTheme.borderNeutral,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isInterrupted
                        ? Icons.phone_in_talk_outlined
                        : isRecording
                            ? Icons.fiber_manual_record
                            : Icons.stop_circle_outlined,
                    color: isInterrupted
                        ? AppTheme.statusAmber
                        : isRecording
                            ? AppTheme.statusRed
                            : AppTheme.textMuted,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isInterrupted
                          ? 'INTERRUPTION ACTIVE (Appel/Alarme) - Chunk scellé'
                          : isRecording
                              ? 'CAPTURE EN COURS - Chunk #${active?.currentChunkIndex ?? 0}'
                              : 'CAPTURE ARRÊTÉE - Moteur en veille',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isInterrupted
                            ? AppTheme.statusAmber
                            : isRecording
                                ? AppTheme.primaryNavy
                                : AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Card Santé Matérielle et Garde-fous (Ticket 4.5)
            _buildHarnessDeviceHealthCard(),
            const SizedBox(height: 16),

            // Card Matrice Appareils & OS (Ticket 4.7)
            _buildDeviceMatrixCard(),
            const SizedBox(height: 16),

            // Control Buttons Panel
            const Text(
              'COMMANDES DE TEST POC-1',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('btn_harness_toggle_capture'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording || isInterrupted
                          ? AppTheme.statusRed
                          : (isBlocked ? AppTheme.surfaceSubtle : AppTheme.primaryNavy),
                      foregroundColor: isBlocked ? AppTheme.textMuted : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: isBlocked ? null : _toggleStartStop,
                    icon: Icon(
                      isRecording || isInterrupted ? Icons.stop : (isBlocked ? Icons.block : Icons.play_arrow),
                      size: 18,
                    ),
                    label: Text(
                      isRecording || isInterrupted
                          ? 'Arrêter & Sceller'
                          : (isBlocked ? 'Captation Bloquée (Sûreté)' : 'Démarrer Capture (~60s)'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.borderNeutral),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: isRecording ? _simulateCallInterruption : null,
                    icon: const Icon(Icons.phone_paused_outlined, size: 16),
                    label: const Text(
                      'Simuler Appel',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.borderNeutral),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: isInterrupted ? _resumeFromCallInterruption : null,
                    icon: const Icon(Icons.phone_forwarded_outlined, size: 16),
                    label: const Text(
                      'Reprendre Séance',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _isAirplaneModeSimulated
                          ? AppTheme.primaryNavy.withValues(alpha: 0.1)
                          : null,
                      foregroundColor: AppTheme.textPrimary,
                      side: const BorderSide(color: AppTheme.borderNeutral),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: _toggleAirplaneMode,
                    icon: Icon(
                      _isAirplaneModeSimulated ? Icons.airplanemode_active : Icons.airplanemode_inactive,
                      size: 16,
                    ),
                    label: Text(
                      _isAirplaneModeSimulated ? 'Avion Actif' : 'Mode Avion',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Bouton d'accès au mode Assisted (SCR-M03 / EXPERIENCE.md 4.1)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('btn_open_assisted_console'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: _isAssistedConsoleOpen ? AppTheme.surfaceSubtle : null,
                      foregroundColor: AppTheme.primaryNavy,
                      side: const BorderSide(color: AppTheme.primaryNavy),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      setState(() {
                        _isAssistedConsoleOpen = !_isAssistedConsoleOpen;
                      });
                    },
                    icon: Icon(
                      _isAssistedConsoleOpen ? Icons.keyboard_arrow_up : Icons.tune_outlined,
                      size: 16,
                      color: AppTheme.primaryNavy,
                    ),
                    label: Text(
                      _isAssistedConsoleOpen
                          ? 'Masquer la console d\'assistance (Assisted)'
                          : 'Afficher la console d\'assistance (Assisted)',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            if (_isAssistedConsoleOpen) ...[
              const SizedBox(height: 12),
              AssistedMarkerDrawer(
                sessionId: active?.sessionId ?? _activeSessionId,
                meetingId: active?.meetingId ?? 'meeting_poc1_test',
                tenantId: active?.tenantId ?? 'tenant_gouv_01',
                repository: _repository,
                getCurrentTimestampMs: () => widget.engine.currentSessionElapsedMs,
                agendaPoints: const [
                  'Point 1 : Approbation du PV',
                  'Point 2 : Gouvernance et conformité OHADA',
                  'Point 3 : Examen des résolutions d\'investissement Q3',
                  'Point 4 : Questions diverses et clôture',
                ],
                participants: const [
                  'Jean Dupont (Président)',
                  'Mariam Ouedraogo (Secrétaire)',
                  'Paul Martin (Commissaire aux comptes)',
                ],
                onMarkerAdded: _refreshData,
                isRecording: widget.engine.isRecording,
                isInterrupted: widget.engine.isInterrupted,
              ),
            ],
            const SizedBox(height: 20),

            // Metrics Summary
            if (_metrics != null) ...[
              const Text(
                'MÉTRIQUES DE RÉSILIENCE OBSERVÉES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: const BorderSide(color: AppTheme.borderNeutral),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      _buildMetricRow('Chunks scellés (SHA-256)', '${_metrics!.totalChunksSealed}'),
                      _buildMetricRow('Durée audio capturée', '${(_metrics!.totalRecordedDurationMs / 1000).toStringAsFixed(1)} s'),
                      _buildMetricRow('Volume disque local', '${(_metrics!.totalBytes / 1024).toStringAsFixed(1)} KB'),
                      _buildMetricRow('Trous de timeline (Interruptions)', '${_metrics!.gapsCount}'),
                      _buildMetricRow('Durée totale des coupures', '${(_metrics!.totalGapDurationMs / 1000).toStringAsFixed(1)} s'),
                      _buildMetricRow('Perte locale non bornée', '${_metrics!.unrecoverableLossMs} ms (Zéro perte)', isHighlight: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Chunks List
            Text(
              'MANIFEST LOCAL SQLITE (${_chunks.length} CHUNKS SCELLÉS)',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (_chunks.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.borderNeutral),
                ),
                child: const Text(
                  'Aucun chunk scellé pour le moment.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              )
            else ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: _isSyncing ? null : _triggerChunkSync,
                      icon: _isSyncing
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.cloud_upload_outlined, size: 16),
                      label: Text(
                        _isSyncing ? 'Sync...' : 'Synchroniser Chunks (${_syncProgress?.verifiedChunks ?? 0}/${_chunks.length})',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: _purgeVerifiedChunks,
                      icon: const Icon(Icons.cleaning_services_outlined, size: 16),
                      label: const Text('Purger Vérifiés', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _chunks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final chunk = _chunks[index];
                  final record = _chunkRecords.cast<LocalChunkRecord?>().firstWhere(
                        (r) => r?.chunk.chunkIndex == chunk.chunkIndex,
                        orElse: () => null,
                      );
                  final syncStatus = record?.syncStatus ?? 'RECORDED';
                  final isVerified = record?.isVerifiedServer ?? false;
                  final shortHash = chunk.sha256.length > 16
                      ? '${chunk.sha256.substring(0, 8)}...${chunk.sha256.substring(chunk.sha256.length - 8)}'
                      : chunk.sha256;
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                      side: BorderSide(
                        color: isVerified ? AppTheme.statusGreen : AppTheme.borderNeutral,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isVerified
                                  ? AppTheme.statusGreen.withValues(alpha: 0.1)
                                  : AppTheme.primaryNavy.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '#${chunk.chunkIndex}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isVerified ? AppTheme.statusGreen : AppTheme.primaryNavy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'SHA-256: $shortHash',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: isVerified
                                            ? AppTheme.statusGreen.withValues(alpha: 0.12)
                                            : AppTheme.surfaceSubtle,
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: Text(
                                        syncStatus,
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: isVerified ? AppTheme.statusGreen : AppTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Durée: ${(chunk.durationMs / 1000).toStringAsFixed(1)}s • ${chunk.byteLength} octets',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isVerified ? Icons.cloud_done : Icons.verified_outlined,
                            size: 16,
                            color: isVerified ? AppTheme.statusGreen : AppTheme.textMuted,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],

            // Timeline Gaps Section
            if (_gaps.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'INTERRUPTIONS NOTÉES (${_gaps.length})',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _gaps.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final gap = _gaps[index];
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                      side: const BorderSide(color: AppTheme.statusAmber),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.pause_circle_outline, size: 16, color: AppTheme.statusAmber),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Coupure: ${gap.reason.toContractString()}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  'De ${gap.startMs}ms à ${gap.endMs}ms (durée: ${gap.endMs - gap.startMs}ms)',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, {bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isHighlight ? AppTheme.statusGreen : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
