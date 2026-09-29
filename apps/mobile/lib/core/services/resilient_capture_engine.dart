import 'dart:async';
import 'dart:io';
import 'package:crypto/crypto.dart';
import '../models/contracts/media_asset.dart';
import '../models/contracts/timeline.dart';
import '../storage/local_manifest_database.dart';
import 'audio_capture_device.dart';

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
  final RecordingChunk? salvagedChunk;
  final TimelineGap? crashGap;
  final String? message;

  const RecoveryResult({
    required this.sessionRecovered,
    this.salvagedChunk,
    this.crashGap,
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

  StreamSubscription<AudioInterruptionEvent>? _deviceInterruptionSubscription;
  final StreamController<bool> _interruptionStateController =
      StreamController<bool>.broadcast();

  ResilientCaptureEngine({
    required this.device,
    required this.manifestDb,
    required this.baseStorageDirectory,
  }) {
    _deviceInterruptionSubscription =
        device.onInterruption.listen(_onDeviceInterruptionEvent);
  }

  Future<void> _onDeviceInterruptionEvent(AudioInterruptionEvent event) async {
    if (_activeSession == null || _isStopping) return;
    if (!event.isResumed) {
      await handleInterruptionStart(event.reason);
    } else {
      await handleInterruptionResume();
    }
  }

  ActiveCaptureSession? get activeSession => _activeSession;
  bool get isRecording => _activeSession != null && !_activeSession!.isInterrupted;
  bool get isInterrupted => _activeSession?.isInterrupted ?? false;
  GapReason? get currentInterruptionReason => _currentInterruptionReason;
  Stream<bool> get onInterruptionChanged => _interruptionStateController.stream;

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
      if (_activeSession != null && !_activeSession!.isInterrupted && !_isStopping) {
        await _sealCurrentChunkAndRotate();
      }
    });
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (_activeSession != null && manifestDb.isOpen && !_isStopping) {
        _activeSession = _activeSession!.copyWith(
          lastHeartbeatUtc: DateTime.now(),
        );
        await manifestDb.saveActiveSession(_activeSession!);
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
        await file.writeAsBytes([], flush: true);
      }

      final bytes = await file.readAsBytes();
      final hashStr = sha256.convert(bytes).toString();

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

      await manifestDb.saveActiveSession(_activeSession!);

      if (!_isStopping) {
        // Start recording into next chunk file
        await device.start(path: nextChunkPath);
        _scheduleChunkRotation();
      }

      return sealedChunk;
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
    _interruptionStateController.add(true);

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
    _interruptionStateController.add(false);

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
  /// Salvages partial bytes and logs an explicit crash gap in the timeline.
  Future<RecoveryResult> recoverUnsealedSessionOnStartup() async {
    final active = await manifestDb.getActiveSession();
    if (active == null) {
      return const RecoveryResult(
        sessionRecovered: false,
        message: 'No unsealed session pending recovery.',
      );
    }

    RecordingChunk? salvaged;
    final file = File(active.currentChunkFilePath);
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) {
        final hashStr = sha256.convert(bytes).toString();
        final now = DateTime.now();
        // Estimated duration based on heartbeat or file size
        final durationMs = active.lastHeartbeatUtc.difference(active.startedAtUtc).inMilliseconds;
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
      }
    }

    // Record the gap between crash and recovery
    final now = DateTime.now();
    final crashGap = TimelineGap(
      id: '${active.sessionId}_crash_recovery_${now.millisecondsSinceEpoch}',
      sessionId: active.sessionId,
      startMs: active.currentChunkStartMs + (salvaged?.durationMs ?? 0),
      endMs: active.currentChunkStartMs + (salvaged?.durationMs ?? 0) + now.difference(active.lastHeartbeatUtc).inMilliseconds,
      reason: GapReason.appCrashRecovery,
      observedAtUtc: now.toUtc(),
    );
    await manifestDb.insertTimelineGap(crashGap);

    await manifestDb.clearActiveSession(active.sessionId);

    return RecoveryResult(
      sessionRecovered: true,
      salvagedChunk: salvaged,
      crashGap: crashGap,
      message: 'Unsealed session ${active.sessionId} recovered and sealed into local manifest.',
    );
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
    await _interruptionStateController.close();
    await device.dispose();
  }
}
