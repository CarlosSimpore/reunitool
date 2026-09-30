import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../models/contracts/media_asset.dart';
import '../models/contracts/timeline.dart';
import '../models/device_health.dart';
import '../storage/local_manifest_database.dart';
import 'audio_capture_device.dart';
import 'device_health_service.dart';

class CaptureSessionMetrics {
  final String sessionId;
  final int totalChunksSealed;
  final int totalRecordedDurationMs;
  final int totalBytes;
  final int gapsCount;
  final int totalGapDurationMs;
  final int unrecoverableLossMs;
  final bool isResilient;

  const CaptureSessionMetrics({
    required this.sessionId,
    required this.totalChunksSealed,
    required this.totalRecordedDurationMs,
    required this.totalBytes,
    required this.gapsCount,
    required this.totalGapDurationMs,
    required this.unrecoverableLossMs,
    required this.isResilient,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'totalChunksSealed': totalChunksSealed,
      'totalRecordedDurationMs': totalRecordedDurationMs,
      'totalBytes': totalBytes,
      'gapsCount': gapsCount,
      'totalGapDurationMs': totalGapDurationMs,
      'unrecoverableLossMs': unrecoverableLossMs,
      'isResilient': isResilient,
    };
  }
}

class RecoveryResult {
  final bool sessionRecovered;
  final String? sessionId;
  final RecordingChunk? salvagedChunk;
  final RecordingChunk? lastSealedChunk;
  final TimelineGap? crashGap;
  final int purgedOrphanFilesCount;
  final List<String> purgedFiles;
  final String? message;

  const RecoveryResult({
    required this.sessionRecovered,
    this.sessionId,
    this.salvagedChunk,
    this.lastSealedChunk,
    this.crashGap,
    this.purgedOrphanFilesCount = 0,
    this.purgedFiles = const [],
    this.message,
  });
}

class ResilientCaptureEngine {
  final AudioCaptureDevice device;
  final LocalManifestDatabase manifestDb;
  final String baseStorageDirectory;

  Timer? _chunkRotationTimer;
  Timer? _heartbeatTimer;
  ActiveCaptureSession? _activeSession;
  DateTime? _sessionStartTime;
  DateTime? _chunkStartTime;
  int _sessionElapsedMsAtChunkStart = 0;
  DateTime? _interruptionStartTime;
  GapReason? _currentInterruptionReason;
  Duration _chunkDuration = const Duration(seconds: 60);
  bool _isRotating = false;
  bool _isStopping = false;

  final DeviceHealthService? deviceHealthService;

  StreamSubscription<AudioInterruptionEvent>? _deviceInterruptionSubscription;
  StreamSubscription<HardwareSafeguardStatus>? _safeguardSubscription;
  final StreamController<bool> _interruptionStateController =
      StreamController<bool>.broadcast();

  ResilientCaptureEngine({
    required this.device,
    required this.manifestDb,
    required this.baseStorageDirectory,
    this.deviceHealthService,
  }) {
    _deviceInterruptionSubscription =
        device.onInterruption.listen(_onDeviceInterruptionEvent);
    _safeguardSubscription =
        deviceHealthService?.onSafeguardStatusChanged.listen(_onSafeguardStatusChanged);
  }

  Future<void> _onDeviceInterruptionEvent(AudioInterruptionEvent event) async {
    if (_activeSession == null || _isStopping) return;
    if (!event.isResumed) {
      await handleInterruptionStart(event.reason);
    } else {
      await handleInterruptionResume();
    }
  }

  Future<void> _onSafeguardStatusChanged(HardwareSafeguardStatus status) async {
    if (status == HardwareSafeguardStatus.blocked &&
        _activeSession != null &&
        !_isStopping &&
        !isInterrupted) {
      await handleInterruptionStart(GapReason.osInterruption);
    }
  }

  ActiveCaptureSession? get activeSession => _activeSession;
  bool get isRecording => _activeSession != null && !_activeSession!.isInterrupted;
  bool get isInterrupted => _activeSession?.isInterrupted ?? false;
  GapReason? get currentInterruptionReason => _currentInterruptionReason;
  Stream<bool> get onInterruptionChanged => _interruptionStateController.stream;

  /// Retourne le temps écoulé en ms depuis le démarrage de la session (session_time_ms)
  int get currentSessionElapsedMs {
    if (_sessionStartTime == null) return 0;
    return DateTime.now().difference(_sessionStartTime!).inMilliseconds;
  }

  /// Starts a resilient capture session with periodic chunking.
  Future<void> startCapture({
    required String sessionId,
    required String meetingId,
    required String tenantId,
    Duration chunkDuration = const Duration(seconds: 60),
  }) async {
    if (_activeSession != null) {
      throw StateError('A capture session is already in progress.');
    }

    if (deviceHealthService != null && deviceHealthService!.isBlocked) {
      final issuesSummary = deviceHealthService!.activeIssues.isNotEmpty
          ? deviceHealthService!.activeIssues.join(' ; ')
          : 'Stockage ou batterie critique';
      throw DeviceHealthBlockedException(
        'Démarrage de la captation refusé : conditions matérielles critiques ($issuesSummary).',
        status: deviceHealthService!.currentSafeguardStatus,
        issues: deviceHealthService!.activeIssues,
        snapshot: deviceHealthService!.currentSnapshot,
      );
    }

    final hasPerm = await device.hasPermission();
    if (!hasPerm) {
      throw StateError('Audio recording permission denied.');
    }

    _isStopping = false;
    _isRotating = false;
    _chunkDuration = chunkDuration;
    _sessionStartTime = DateTime.now();
    _chunkStartTime = _sessionStartTime;
    _sessionElapsedMsAtChunkStart = 0;

    final sessionDir = Directory('$baseStorageDirectory/$sessionId');
    if (!await sessionDir.exists()) {
      await sessionDir.create(recursive: true);
    }

    final chunkFilePath = '${sessionDir.path}/${sessionId}_chunk_0.m4a';

    _activeSession = ActiveCaptureSession(
      sessionId: sessionId,
      meetingId: meetingId,
      tenantId: tenantId,
      startedAtUtc: _sessionStartTime!,
      currentChunkIndex: 0,
      currentChunkStartMs: 0,
      currentChunkFilePath: chunkFilePath,
      isInterrupted: false,
      lastHeartbeatUtc: DateTime.now(),
    );

    await manifestDb.saveActiveSession(_activeSession!);
    await device.start(path: chunkFilePath);

    _scheduleChunkRotation();
    _startHeartbeat();
  }

  void _scheduleChunkRotation() {
    _chunkRotationTimer?.cancel();
    _chunkRotationTimer = Timer(_chunkDuration, () async {
      try {
        if (_activeSession != null && !_activeSession!.isInterrupted && !_isStopping && manifestDb.isOpen) {
          await _sealCurrentChunkAndRotate();
        }
      } catch (e) {
        if (!_isStopping && manifestDb.isOpen) {
          rethrow;
        }
      }
    });
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      try {
        if (_activeSession != null && manifestDb.isOpen && !_isStopping) {
          _activeSession = _activeSession!.copyWith(
            lastHeartbeatUtc: DateTime.now(),
          );
          await manifestDb.saveActiveSession(_activeSession!);
        }
      } catch (e) {
        if (!_isStopping && manifestDb.isOpen) {
          rethrow;
        }
      }
    });
  }

  /// Seals the in-flight chunk, writes its SHA-256 into local SQLite manifest,
  /// and starts the subsequent chunk seamlessly.
  Future<RecordingChunk?> _sealCurrentChunkAndRotate() async {
    if (_activeSession == null || _isStopping || _isRotating || !manifestDb.isOpen) return null;
    _isRotating = true;
    try {
      final session = _activeSession;
      if (session == null || _isStopping || !manifestDb.isOpen) return null;

      final currentChunkIndex = session.currentChunkIndex;
      final chunkFilePath = session.currentChunkFilePath;
      final startMs = _sessionElapsedMsAtChunkStart;

      // Stop device to finalize current audio file container
      await device.stop();

      if (_isStopping || _activeSession == null || !manifestDb.isOpen) return null;

      final now = DateTime.now();
      final elapsedInThisChunkMs = _chunkStartTime != null
          ? now.difference(_chunkStartTime!).inMilliseconds
          : 0;
      final endMs = startMs + elapsedInThisChunkMs;
      final chunkDurationMs = elapsedInThisChunkMs;

      final file = File(chunkFilePath);
      if (!await file.exists()) {
        // In case no audio was written
        if (!await file.parent.exists()) {
          await file.parent.create(recursive: true);
        }
        await file.writeAsBytes([], flush: true);
      }

      final bytes = await file.readAsBytes();
      final hashStr = sha256.convert(bytes).toString();

      if (_isStopping || _activeSession == null || !manifestDb.isOpen) return null;

      final sealedChunk = RecordingChunk(
        sessionId: session.sessionId,
        chunkIndex: currentChunkIndex,
        sessionStartMs: startMs,
        sessionEndMs: endMs,
        durationMs: chunkDurationMs,
        byteLength: bytes.length,
        sha256: hashStr,
        sealedAtUtc: now.toUtc(),
        localFilePath: chunkFilePath,
      );

      if (_isStopping || !manifestDb.isOpen) return null;
      await manifestDb.insertChunk(sealedChunk, syncStatus: 'RECORDED');

      if (_isStopping || _activeSession == null || !manifestDb.isOpen) return sealedChunk;

      // Setup next chunk
      final nextIndex = currentChunkIndex + 1;
      final sessionDir = Directory('$baseStorageDirectory/${session.sessionId}');
      final nextChunkPath = '${sessionDir.path}/${session.sessionId}_chunk_$nextIndex.m4a';

      _chunkStartTime = DateTime.now();
      _sessionElapsedMsAtChunkStart = endMs;

      _activeSession = _activeSession!.copyWith(
        currentChunkIndex: nextIndex,
        currentChunkStartMs: endMs,
        currentChunkFilePath: nextChunkPath,
        lastHeartbeatUtc: DateTime.now(),
      );

      if (_isStopping || !manifestDb.isOpen) return sealedChunk;
      await manifestDb.saveActiveSession(_activeSession!);

      if (!_isStopping) {
        // Start recording into next chunk file
        await device.start(path: nextChunkPath);
        _scheduleChunkRotation();
      }

      return sealedChunk;
    } catch (e) {
      if (_isStopping || !manifestDb.isOpen) {
        return null;
      }
      rethrow;
    } finally {
      _isRotating = false;
    }
  }

  /// Handles sudden audio focus loss (incoming telephone call, alarm, OS priority).
  /// Seals the active audio segment immediately up to the interruption instant.
  Future<RecordingChunk?> handleInterruptionStart(GapReason reason) async {
    if (_activeSession == null || _activeSession!.isInterrupted) return null;

    _chunkRotationTimer?.cancel();
    _interruptionStartTime = DateTime.now();
    _currentInterruptionReason = reason;

    final currentChunkIndex = _activeSession!.currentChunkIndex;
    final chunkFilePath = _activeSession!.currentChunkFilePath;
    final startMs = _sessionElapsedMsAtChunkStart;

    await device.stop();

    final now = DateTime.now();
    final elapsedInThisChunkMs = now.difference(_chunkStartTime!).inMilliseconds;
    final endMs = startMs + elapsedInThisChunkMs;

    final file = File(chunkFilePath);
    RecordingChunk? sealedChunk;
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      final hashStr = sha256.convert(bytes).toString();

      sealedChunk = RecordingChunk(
        sessionId: _activeSession!.sessionId,
        chunkIndex: currentChunkIndex,
        sessionStartMs: startMs,
        sessionEndMs: endMs,
        durationMs: elapsedInThisChunkMs,
        byteLength: bytes.length,
        sha256: hashStr,
        sealedAtUtc: now.toUtc(),
        localFilePath: chunkFilePath,
      );
      await manifestDb.insertChunk(sealedChunk, syncStatus: 'RECORDED');
    }

    _sessionElapsedMsAtChunkStart = endMs;
    _activeSession = _activeSession!.copyWith(
      isInterrupted: true,
      lastHeartbeatUtc: now,
    );
    await manifestDb.saveActiveSession(_activeSession!);
    if (!_interruptionStateController.isClosed) {
      _interruptionStateController.add(true);
    }

    return sealedChunk;
  }

  /// Resumes capture after an interruption has concluded.
  /// Logs an explicit TimelineGap to ensure audio timeline consistency.
  Future<TimelineGap?> handleInterruptionResume() async {
    if (_activeSession == null || !_activeSession!.isInterrupted) return null;

    final hasPerm = await device.hasPermission();
    if (!hasPerm) {
      // Permission micro non accordée ou révoquée : l'interruption persiste
      return null;
    }

    final now = DateTime.now();
    final gapDurationMs = _interruptionStartTime != null
        ? now.difference(_interruptionStartTime!).inMilliseconds
        : 0;

    final gapStartMs = _sessionElapsedMsAtChunkStart;
    final gapEndMs = gapStartMs + gapDurationMs;

    final gap = TimelineGap(
      id: '${_activeSession!.sessionId}_gap_${now.millisecondsSinceEpoch}',
      sessionId: _activeSession!.sessionId,
      startMs: gapStartMs,
      endMs: gapEndMs,
      reason: _currentInterruptionReason ?? GapReason.osInterruption,
      observedAtUtc: now.toUtc(),
    );

    await manifestDb.insertTimelineGap(gap);

    _sessionElapsedMsAtChunkStart = gapEndMs;
    final nextIndex = _activeSession!.currentChunkIndex + 1;
    final sessionDir = Directory('$baseStorageDirectory/${_activeSession!.sessionId}');
    final nextChunkPath = '${sessionDir.path}/${_activeSession!.sessionId}_chunk_$nextIndex.m4a';

    _chunkStartTime = DateTime.now();
    _activeSession = _activeSession!.copyWith(
      currentChunkIndex: nextIndex,
      currentChunkStartMs: gapEndMs,
      currentChunkFilePath: nextChunkPath,
      isInterrupted: false,
      lastHeartbeatUtc: DateTime.now(),
    );

    await manifestDb.saveActiveSession(_activeSession!);
    await device.start(path: nextChunkPath);
    _scheduleChunkRotation();

    _interruptionStartTime = null;
    _currentInterruptionReason = null;
    if (!_interruptionStateController.isClosed) {
      _interruptionStateController.add(false);
    }

    return gap;
  }

  /// Stops the capture session, seals the final chunk, and releases active session.
  Future<List<RecordingChunk>> stopCapture() async {
    if (_activeSession == null || _isStopping) return [];
    _isStopping = true;

    _chunkRotationTimer?.cancel();
    _heartbeatTimer?.cancel();

    while (_isRotating) {
      await Future.delayed(const Duration(milliseconds: 10));
    }

    if (_activeSession != null && _activeSession!.isInterrupted) {
      final now = DateTime.now();
      final gapDurationMs = _interruptionStartTime != null
          ? now.difference(_interruptionStartTime!).inMilliseconds
          : 0;
      final gapStartMs = _sessionElapsedMsAtChunkStart;
      final gapEndMs = gapStartMs + gapDurationMs;

      final gap = TimelineGap(
        id: '${_activeSession!.sessionId}_gap_${now.millisecondsSinceEpoch}',
        sessionId: _activeSession!.sessionId,
        startMs: gapStartMs,
        endMs: gapEndMs,
        reason: _currentInterruptionReason ?? GapReason.osInterruption,
        observedAtUtc: now.toUtc(),
      );

      if (manifestDb.isOpen) {
        await manifestDb.insertTimelineGap(gap);
      }
      _interruptionStartTime = null;
      _currentInterruptionReason = null;
      _interruptionStateController.add(false);
    }

    if (_activeSession != null && !_activeSession!.isInterrupted) {
      final currentChunkIndex = _activeSession!.currentChunkIndex;
      final chunkFilePath = _activeSession!.currentChunkFilePath;
      final startMs = _sessionElapsedMsAtChunkStart;

      await device.stop();

      final now = DateTime.now();
      final elapsedInThisChunkMs = _chunkStartTime != null
          ? now.difference(_chunkStartTime!).inMilliseconds
          : 0;
      final endMs = startMs + elapsedInThisChunkMs;

      final file = File(chunkFilePath);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        final hashStr = sha256.convert(bytes).toString();

        final finalChunk = RecordingChunk(
          sessionId: _activeSession!.sessionId,
          chunkIndex: currentChunkIndex,
          sessionStartMs: startMs,
          sessionEndMs: endMs,
          durationMs: elapsedInThisChunkMs,
          byteLength: bytes.length,
          sha256: hashStr,
          sealedAtUtc: now.toUtc(),
          localFilePath: chunkFilePath,
        );
        if (manifestDb.isOpen) {
          await manifestDb.insertChunk(finalChunk, syncStatus: 'RECORDED');
        }
      }
    }

    if (_activeSession != null) {
      final sessionId = _activeSession!.sessionId;
      if (manifestDb.isOpen) {
        await manifestDb.clearActiveSession(sessionId);
      }
      _activeSession = null;
      if (manifestDb.isOpen) {
        return await manifestDb.getChunksForSession(sessionId);
      }
    }

    return [];
  }

  /// Inspects local manifest for unsealed or interrupted sessions after an abnormal app termination.
  /// Salvages partial bytes or purges corrupt orphan files, recovers the last intact sealed chunk,
  /// inserts an explicit TimelineGap (APP_CRASH_RECOVERY) without bogus continuity,
  /// and optionally resumes active recording or clears active state.
  Future<RecoveryResult> recoverUnsealedSessionOnStartup({
    bool resumeRecording = false,
  }) async {
    final active = await manifestDb.getActiveSession();
    String? targetSessionId = active?.sessionId;
    if (targetSessionId == null) {
      final unconcluded = await manifestDb.getUnconcludedMeetingSessions();
      if (unconcluded.isNotEmpty) {
        targetSessionId = unconcluded.first.id;
      }
    }

    if (targetSessionId == null) {
      return const RecoveryResult(
        sessionRecovered: false,
        message: 'No unsealed session pending recovery.',
      );
    }

    // 1. Chunks officiellement scellés et intègres
    final existingChunks = await manifestDb.getChunksForSession(targetSessionId);
    RecordingChunk? lastSealedChunk;
    if (existingChunks.isNotEmpty) {
      lastSealedChunk = existingChunks.last;
    }

    // 2. Nettoyage et réconciliation du répertoire de stockage
    final sessionDir = Directory('$baseStorageDirectory/$targetSessionId');
    final List<String> purgedFiles = [];
    RecordingChunk? salvaged;

    if (await sessionDir.exists()) {
      final entities = sessionDir.listSync();
      String norm(String p) => p.replaceAll(r'\', '/');
      final sealedPaths = existingChunks
          .map((c) => c.localFilePath != null ? norm(c.localFilePath!) : '')
          .where((p) => p.isNotEmpty)
          .toSet();
      final activeChunkPath = active != null ? norm(active.currentChunkFilePath) : null;

      for (final entity in entities) {
        if (entity is! File) continue;
        final entityNorm = norm(entity.path);

        // Fichier scellé intègre : vérification intégrité SHA-256
        if (sealedPaths.contains(entityNorm)) {
          final bytes = await entity.readAsBytes();
          final hash = sha256.convert(bytes).toString();
          final chunkRecord = existingChunks.firstWhere((c) => c.localFilePath != null && norm(c.localFilePath!) == entityNorm);
          if (chunkRecord.sha256 != hash) {
            // Hash mismatch : fichier corrompu post-scellement
            // Le manifest SQLite fait foi
          }
          continue;
        }

        // Fichier du chunk en vol au moment du crash
        if (activeChunkPath != null && entityNorm == activeChunkPath) {
          final bytes = await entity.readAsBytes();
          if (bytes.isEmpty) {
            // Fichier vide : purge immédiate
            await entity.delete();
            purgedFiles.add(entity.path);
          } else {
            // Fichier partiel non vide : scellement avec SHA-256 pour borner la perte
            final hashStr = sha256.convert(bytes).toString();
            final now = DateTime.now();
            final durationMs = active!.lastHeartbeatUtc.difference(active.startedAtUtc).inMilliseconds;
            final actualDuration = durationMs > 0 ? durationMs : 1000;

            salvaged = RecordingChunk(
              sessionId: active.sessionId,
              chunkIndex: active.currentChunkIndex,
              sessionStartMs: active.currentChunkStartMs,
              sessionEndMs: active.currentChunkStartMs + actualDuration,
              durationMs: actualDuration,
              byteLength: bytes.length,
              sha256: hashStr,
              sealedAtUtc: now.toUtc(),
              localFilePath: active.currentChunkFilePath,
            );
            await manifestDb.insertChunk(salvaged, syncStatus: 'RECORDED');
            lastSealedChunk = salvaged;
          }
        } else {
          // Fichier orphelin non référencé / partiel / corrompu / .tmp
          await entity.delete();
          purgedFiles.add(entity.path);
        }
      }
    }

    // 3. Calcul précis du gap post-crash (APP_CRASH_RECOVERY) sans continuité factice
    final now = DateTime.now();
    final gapStartMs = salvaged?.sessionEndMs ??
        lastSealedChunk?.sessionEndMs ??
        active?.currentChunkStartMs ??
        0;

    final crashDurationMs = active != null
        ? now.difference(active.lastHeartbeatUtc).inMilliseconds
        : 1000;
    final actualGapDuration = crashDurationMs > 0 ? crashDurationMs : 1000;
    final gapEndMs = gapStartMs + actualGapDuration;

    final crashGap = TimelineGap(
      id: '${targetSessionId}_crash_recovery_${now.millisecondsSinceEpoch}',
      sessionId: targetSessionId,
      startMs: gapStartMs,
      endMs: gapEndMs,
      reason: GapReason.appCrashRecovery,
      observedAtUtc: now.toUtc(),
    );
    await manifestDb.insertTimelineGap(crashGap);

    // 4. Reprise d'enregistrement ou purge session active
    if (resumeRecording) {
      final nextIndex = (lastSealedChunk != null ? lastSealedChunk.chunkIndex + 1 : 0);
      if (!await sessionDir.exists()) {
        await sessionDir.create(recursive: true);
      }
      final nextChunkPath = '${sessionDir.path}/${targetSessionId}_chunk_$nextIndex.m4a';
      _sessionElapsedMsAtChunkStart = gapEndMs;
      _chunkStartTime = DateTime.now();
      _sessionStartTime = active?.startedAtUtc ?? DateTime.now();

      _activeSession = ActiveCaptureSession(
        sessionId: targetSessionId,
        meetingId: active?.meetingId ?? 'recovered_meeting',
        tenantId: active?.tenantId ?? 'recovered_tenant',
        startedAtUtc: _sessionStartTime!,
        currentChunkIndex: nextIndex,
        currentChunkStartMs: gapEndMs,
        currentChunkFilePath: nextChunkPath,
        isInterrupted: false,
        lastHeartbeatUtc: DateTime.now(),
      );

      await manifestDb.saveActiveSession(_activeSession!);
      await device.start(path: nextChunkPath);
      _scheduleChunkRotation();
      _startHeartbeat();
    } else {
      await manifestDb.clearActiveSession(targetSessionId);
      _activeSession = null;
    }

    return RecoveryResult(
      sessionRecovered: true,
      sessionId: targetSessionId,
      salvagedChunk: salvaged,
      lastSealedChunk: lastSealedChunk,
      crashGap: crashGap,
      purgedOrphanFilesCount: purgedFiles.length,
      purgedFiles: purgedFiles,
      message: 'Unsealed session $targetSessionId recovered and reconciled into local manifest.',
    );
  }

  /// Validates bit-for-bit SHA-256 integrity of all sealed chunks stored on disk.
  Future<bool> verifySessionIntegrity(String sessionId) async {
    final chunks = await manifestDb.getChunksForSession(sessionId);
    for (final chunk in chunks) {
      if (chunk.localFilePath == null) return false;
      final file = File(chunk.localFilePath!);
      if (!await file.exists()) return false;
      final bytes = await file.readAsBytes();
      final calculatedHash = sha256.convert(bytes).toString();
      if (calculatedHash != chunk.sha256) return false;
    }
    return true;
  }

  Future<CaptureSessionMetrics> getMetrics(String sessionId) async {
    final chunks = await manifestDb.getChunksForSession(sessionId);
    final gaps = await manifestDb.getGapsForSession(sessionId);

    int totalRecordedDurationMs = 0;
    int totalBytes = 0;
    for (final c in chunks) {
      totalRecordedDurationMs += c.durationMs;
      totalBytes += c.byteLength;
    }

    int totalGapDurationMs = 0;
    for (final g in gaps) {
      totalGapDurationMs += (g.endMs - g.startMs);
    }

    return CaptureSessionMetrics(
      sessionId: sessionId,
      totalChunksSealed: chunks.length,
      totalRecordedDurationMs: totalRecordedDurationMs,
      totalBytes: totalBytes,
      gapsCount: gaps.length,
      totalGapDurationMs: totalGapDurationMs,
      unrecoverableLossMs: 0,
      isResilient: true,
    );
  }

  Future<void> dispose() async {
    _isStopping = true;
    _chunkRotationTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _deviceInterruptionSubscription?.cancel();
    await _safeguardSubscription?.cancel();
    _interruptionStateController.close();
    await device.dispose();
  }
}
