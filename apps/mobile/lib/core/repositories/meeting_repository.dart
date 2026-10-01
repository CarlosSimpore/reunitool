import '../models/models.dart';
import '../services/audio_capture_device.dart';
import '../services/device_health_service.dart';
import '../services/device_matrix_service.dart';
import '../services/feature_flag_service.dart';
import '../services/resilient_capture_engine.dart';
import '../storage/local_manifest_database.dart';

abstract class MeetingRepository {
  Future<List<Organization>> getOrganizations();
  Future<Organization?> getActiveOrganization();
  Future<List<Meeting>> getMeetings(String organizationId);
  Future<Meeting?> getTodayMeeting(String organizationId);
  Future<List<ActionItem>> getMyActions({String? tenantId});
  Future<ActionItem> updateActionStatus(UpdateActionStatusCommand command);
  Future<ActionItem> updateActionProgressNote(UpdateActionProgressNoteCommand command);
  Future<List<ActionMutationAudit>> getActionAuditHistory(String actionId);

  // Ticket 3.2 & 3.7: Start Meeting Now & Real Capture Handoff
  Future<MeetingSession> startMeetingNow(StartMeetingCommand command);
  Future<MeetingSession?> getActiveSession(String meetingId);
  Future<MeetingSession> concludeSession(String sessionId);

  // Ticket 3.7 & Epic 4: Resilient Capture Engine & Local Manifest access
  ResilientCaptureEngine? get captureEngine;
  LocalManifestDatabase? get manifestDb;
  AudioCaptureDevice? get audioCaptureDevice;

  // Ticket 4.1: Local Capture Manifest & Offline Recording
  Future<List<RecordingChunk>> getSessionChunks(String sessionId);
  Future<List<TimelineGap>> getSessionGaps(String sessionId);
  Future<CaptureSessionMetrics?> getCaptureMetrics(String sessionId);
  Future<RecoveryResult> recoverUnsealedSession();

  // Ticket 4.2: Background and interruption gaps
  bool get isCaptureInterrupted;
  GapReason? get currentInterruptionReason;
  Stream<bool>? get onInterruptionChanged;
  Future<RecordingChunk?> simulateInterruption(GapReason reason);
  Future<TimelineGap?> resumeAfterInterruption();

  // Ticket 4.3: Crash Recovery & Operational Reconciliation
  Future<ActiveCaptureSession?> checkPendingCrashRecovery();
  Future<RecoveryResult> recoverAndResumeSession(String sessionId);
  Future<RecoveryResult> recoverAndConcludeSession(String sessionId);

  // Ticket 4.4: Resumable Chunk Sync
  Future<SessionSyncManifest> syncSessionChunks(String sessionId, {String? tenantId});
  Future<SessionSyncProgress> getSessionSyncProgress(String sessionId);
  Stream<SessionSyncProgress>? get onSyncProgressChanged;
  Future<int> purgeVerifiedChunks(String sessionId);
  Future<bool> purgeChunkLocalFile(String sessionId, int chunkIndex);
  Future<List<LocalChunkRecord>> getSessionChunkRecords(String sessionId);

  // Ticket 13.3: Local purge eligibility & certified retention (Epic 13)
  Future<LocalPurgeEligibility> evaluateLocalPurgeEligibility(String sessionId, {String? tenantId, bool simulateLegalHold = false});
  Future<LocalPurgeResult> executeVerifiedLocalPurge(ExecuteLocalPurgeCommand command);
  Future<List<LocalPurgeAuditRecord>> getPurgeAudits(String sessionId);

  // Ticket 4.5: Low storage & battery safeguard states
  DeviceHealthService get deviceHealthService;

  // Ticket 4.6: Assisted markers (SCR-M03)
  FeatureFlagService get featureFlags;
  Future<AssistedMarker> addAssistedMarker(CreateMarkerCommand command);
  Future<List<AssistedMarker>> getAssistedMarkers(String sessionId);
  Future<MarkerSyncResult> syncAssistedMarkers(String sessionId, {String? tenantId});

  // Ticket 4.7: Refactor device matrix
  DeviceMatrixService get deviceMatrixService;
  DeviceProfile get deviceProfile;
  DeviceMatrixEvaluation get deviceMatrixEvaluation;

  // Ticket 14.2: In-App Inbox & Notification Intents (Epic 14)
  Future<List<InboxNotificationItem>> getInboxNotifications({String? tenantId, String? userId});
  Future<int> getUnreadNotificationsCount({String? tenantId, String? userId});
  Future<InboxNotificationItem> markNotificationRead(MarkNotificationReadCommand command);
  Future<int> markAllNotificationsRead(MarkAllNotificationsReadCommand command);
  Stream<int>? get onUnreadNotificationsCountChanged;
  Future<NotificationIntent> emitNotificationIntent(NotificationIntent intent);

  Future<void> dispose();
}

