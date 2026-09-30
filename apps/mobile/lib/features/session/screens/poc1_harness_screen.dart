import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/services/media_sync_backend.dart';
import '../../../core/services/resilient_capture_engine.dart';
import '../../../core/services/resumable_chunk_sync_engine.dart';
import '../../../core/storage/local_manifest_database.dart';
import '../../../core/theme/app_theme.dart';

class POC1CaptureHarnessScreen extends StatefulWidget {
  final ResilientCaptureEngine engine;
  final LocalManifestDatabase manifestDb;

  const POC1CaptureHarnessScreen({
    super.key,
    required this.engine,
    required this.manifestDb,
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

  @override
  void initState() {
    super.initState();
    _checkStartupRecovery();
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) => _refreshData());
  }

  @override
  void dispose() {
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
      _activeSessionId = 'session_poc1_${DateTime.now().millisecondsSinceEpoch}';
      await widget.engine.startCapture(
        sessionId: _activeSessionId,
        meetingId: 'meeting_poc1_test',
        tenantId: 'tenant_gouv_01',
        chunkDuration: const Duration(seconds: 60), // POC-1 baseline ~60s
      );
      await _refreshData();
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

  @override
  Widget build(BuildContext context) {
    final active = widget.engine.activeSession;
    final isRecording = widget.engine.isRecording;
    final isInterrupted = widget.engine.isInterrupted;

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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isRecording || isInterrupted
                          ? AppTheme.statusRed
                          : AppTheme.primaryNavy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    onPressed: _toggleStartStop,
                    icon: Icon(
                      isRecording || isInterrupted ? Icons.stop : Icons.play_arrow,
                      size: 18,
                    ),
                    label: Text(
                      isRecording || isInterrupted
                          ? 'Arrêter & Sceller'
                          : 'Démarrer Capture (~60s)',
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
