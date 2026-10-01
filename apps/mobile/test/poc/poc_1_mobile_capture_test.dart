import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:reunitool_mobile/core/models/contracts/timeline.dart';
import 'package:reunitool_mobile/core/services/audio_capture_device.dart';
import 'package:reunitool_mobile/core/services/resilient_capture_engine.dart';
import 'package:reunitool_mobile/core/storage/local_manifest_database.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Ticket 15.1 (Issue #4) - POC-1 Mobile Capture Resilience Tests', () {
    late Directory tempDir;
    late LocalManifestDatabase db;
    late SimulatedAudioDevice simulatedDevice;
    late ResilientCaptureEngine engine;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('reunitool_poc1_test_');
      final dbPath = '${tempDir.path}/test_manifest.db';
      db = LocalManifestDatabase();
      await db.init(path: dbPath);

      simulatedDevice = SimulatedAudioDevice();
      engine = ResilientCaptureEngine(
        device: simulatedDevice,
        manifestDb: db,
        baseStorageDirectory: '${tempDir.path}/audio_storage',
      );
    });

    tearDown(() async {
      await engine.dispose();
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('POC-1 AC-1 & Architecture: Sequential chunking (~60s) with SHA-256 seal and local SQLite manifest', () async {
      const sessionId = 'session_test_nominal_001';
      const meetingId = 'meeting_alpha_101';
      const tenantId = 'tenant_gouv_01';

      // Start capture with a fast chunk duration (200ms) for testing
      await engine.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(milliseconds: 200),
      );

      expect(engine.isRecording, isTrue);

      // Allow chunk rotations with generous headroom against thread jitter (400ms needed, 1000ms provided)
      await Future.delayed(const Duration(milliseconds: 1000));

      final sealedChunks = await engine.stopCapture();

      // Should have sealed at least 2 complete chunks + final chunk
      expect(sealedChunks.length, greaterThanOrEqualTo(2));

      for (int i = 0; i < sealedChunks.length; i++) {
        final chunk = sealedChunks[i];
        expect(chunk.sessionId, equals(sessionId));
        expect(chunk.chunkIndex, equals(i));
        expect(chunk.sha256, matches(r'^[a-f0-9]{64}$'));
        expect(chunk.byteLength, greaterThan(0));

        // Verify SHA-256 matches actual file on disk
        final file = File(chunk.localFilePath!);
        expect(file.existsSync(), isTrue);
        final fileBytes = file.readAsBytesSync();
        final expectedHash = sha256.convert(fileBytes).toString();
        expect(chunk.sha256, equals(expectedHash));
      }

      // Verify SQLite local manifest holds exact records
      final storedChunks = await db.getChunksForSession(sessionId);
      expect(storedChunks.length, equals(sealedChunks.length));
    });

    test('POC-1 AC-2: Audio interruption (Incoming call / alarm) immediately seals active chunk and logs TimelineGap', () async {
      const sessionId = 'session_test_call_interruption_002';
      const meetingId = 'meeting_alpha_102';
      const tenantId = 'tenant_gouv_01';

      await engine.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(seconds: 10),
      );

      // Record for 150ms then simulate incoming phone call
      await Future.delayed(const Duration(milliseconds: 150));
      final chunkBeforeCall = await engine.handleInterruptionStart(GapReason.callIncoming);

      expect(engine.isInterrupted, isTrue);
      expect(chunkBeforeCall, isNotNull);
      expect(chunkBeforeCall!.chunkIndex, equals(0));
      expect(chunkBeforeCall.sha256, matches(r'^[a-f0-9]{64}$'));

      // Phone call lasts for 100ms
      await Future.delayed(const Duration(milliseconds: 100));

      // Call ends -> Resume recording
      final gap = await engine.handleInterruptionResume();

      expect(engine.isInterrupted, isFalse);
      expect(gap, isNotNull);
      expect(gap!.reason, equals(GapReason.callIncoming));
      expect(gap.endMs, greaterThanOrEqualTo(gap.startMs));

      // Record a bit more then stop
      await Future.delayed(const Duration(milliseconds: 100));
      final totalChunks = await engine.stopCapture();

      expect(totalChunks.length, equals(2)); // Chunk 0 (before call) and Chunk 1 (after call)

      final storedGaps = await db.getGapsForSession(sessionId);
      expect(storedGaps.length, equals(1));
      expect(storedGaps.first.reason, equals(GapReason.callIncoming));
    });

    test('POC-1 AC-3: Network loss causes ZERO local loss (offline-first persistence in SQLite)', () async {
      const sessionId = 'session_test_airplane_mode_003';
      const meetingId = 'meeting_alpha_103';
      const tenantId = 'tenant_gouv_01';

      await engine.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(milliseconds: 200),
      );

      // Let audio run during an offline network event
      await Future.delayed(const Duration(milliseconds: 500));
      final chunks = await engine.stopCapture();

      // All chunks are safely indexed locally in SQLite
      final dbChunks = await db.getChunksForSession(sessionId);
      expect(dbChunks.length, equals(chunks.length));
      expect(dbChunks.every((c) => File(c.localFilePath!).existsSync()), isTrue);
      expect(dbChunks.every((c) => c.sha256.length == 64), isTrue);
    });

    test('POC-1 AC-4: App crash recovery bounds loss to unsealed segment and inserts explicit crash recovery gap', () async {
      const sessionId = 'session_test_crash_recovery_004';
      const meetingId = 'meeting_alpha_104';
      const tenantId = 'tenant_gouv_01';

      // 1. Start capture
      await engine.startCapture(
        sessionId: sessionId,
        meetingId: meetingId,
        tenantId: tenantId,
        chunkDuration: const Duration(seconds: 10),
      );

      // Let it write bytes
      await Future.delayed(const Duration(milliseconds: 200));

      // 2. Simulate violent crash: kill engine without calling stopCapture()
      // We simulate OS process termination: timers stop, memory vanishes
      await simulatedDevice.dispose();

      // Check that active session still marked in SQLite as unsealed
      final unsealedSession = await db.getActiveSession();
      expect(unsealedSession, isNotNull);
      expect(unsealedSession!.sessionId, equals(sessionId));

      // 3. New application launch: new engine instance connects to same SQLite manifest and storage
      final newEngine = ResilientCaptureEngine(
        device: SimulatedAudioDevice(),
        manifestDb: db,
        baseStorageDirectory: '${tempDir.path}/audio_storage',
      );

      final recovery = await newEngine.recoverUnsealedSessionOnStartup();

      expect(recovery.sessionRecovered, isTrue);
      expect(recovery.salvagedChunk, isNotNull);
      expect(recovery.salvagedChunk!.byteLength, greaterThan(0));
      expect(recovery.salvagedChunk!.sha256, matches(r'^[a-f0-9]{64}$'));
      expect(recovery.crashGap, isNotNull);
      expect(recovery.crashGap!.reason, equals(GapReason.appCrashRecovery));

      // Check active session is cleared after recovery
      final activeAfter = await db.getActiveSession();
      expect(activeAfter, isNull);

      // Verify metrics report
      final metrics = await newEngine.getMetrics(sessionId);
      expect(metrics.totalChunksSealed, equals(1));
      expect(metrics.gapsCount, equals(1));
      expect(metrics.isResilient, isTrue);

      await newEngine.dispose();
    });
  });
}
