import 'dart:async';
import '../models/models.dart';
import '../services/audio_capture_device.dart';
import '../services/device_health_service.dart';
import '../services/device_matrix_service.dart';
import '../services/fake_device_health_service.dart';
import '../services/feature_flag_service.dart';
import '../services/media_sync_backend.dart';
import '../services/resilient_capture_engine.dart';
import '../services/resumable_chunk_sync_engine.dart';
import '../storage/local_manifest_database.dart';
import 'meeting_repository.dart';

class FakeMeetingRepository implements MeetingRepository {
  final bool simulateEmpty;
  final bool simulateOfflineManifest;
  final bool simulatePendingCrash;
  @override
  final LocalManifestDatabase? manifestDb;
  @override
  final AudioCaptureDevice? audioCaptureDevice;
  final String? baseStorageDirectory;
  final Duration chunkDuration;
  final MediaSyncBackend? mediaSyncBackend;

  ResilientCaptureEngine? _captureEngine;
  ResumableChunkSyncEngine? _syncEngine;
  bool _mockIsInterrupted = false;
  GapReason? _mockInterruptionReason;
  ActiveCaptureSession? _mockPendingCrashSession;
  final List<TimelineGap> _mockGaps = [];
  final StreamController<bool> _mockInterruptionController = StreamController<bool>.broadcast();
  SessionSyncProgress? _mockSyncProgress;
  final StreamController<SessionSyncProgress> _mockSyncProgressController =
      StreamController<SessionSyncProgress>.broadcast();

  final bool simulateChunkSync;
  final DeviceHealthService _deviceHealthService;
  final FeatureFlagService _featureFlags;
  final DeviceMatrixService _deviceMatrixService;
  final DeviceProfile _deviceProfile;
  final List<AssistedMarker> _inMemoryMarkers = [];
  late final List<ActionItem> _inMemoryActions = _buildInitialActions();
  final List<ActionMutationAudit> _actionAudits = [];
  final List<LocalPurgeAuditRecord> _purgeAudits = [];
  late final List<InboxNotificationItem> _inMemoryNotifications = _buildInitialNotifications();
  final List<NotificationIntent> _emittedIntents = [];
  final StreamController<int> _unreadNotificationsController = StreamController<int>.broadcast();

  @override
  Stream<int>? get onUnreadNotificationsCountChanged => _unreadNotificationsController.stream;

  @override
  DeviceHealthService get deviceHealthService => _deviceHealthService;

  @override
  FeatureFlagService get featureFlags => _featureFlags;

  @override
  DeviceMatrixService get deviceMatrixService => _deviceMatrixService;

  @override
  DeviceProfile get deviceProfile => _deviceProfile;

  @override
  DeviceMatrixEvaluation get deviceMatrixEvaluation => _deviceMatrixService.evaluateDevice(
        _deviceProfile,
        healthSnapshot: _deviceHealthService.currentSnapshot,
      );

  ResumableChunkSyncEngine? get syncEngine => _syncEngine;
  MediaSyncBackend? get syncBackend => mediaSyncBackend;

  @override
  ResilientCaptureEngine? get captureEngine => _captureEngine;

  FakeMeetingRepository({
    this.simulateEmpty = false,
    this.simulateOfflineManifest = false,
    this.simulatePendingCrash = false,
    this.simulateChunkSync = false,
    this.manifestDb,
    this.audioCaptureDevice,
    this.baseStorageDirectory,
    this.chunkDuration = const Duration(seconds: 60),
    this.mediaSyncBackend,
    ActiveCaptureSession? initialCrashSession,
    DeviceHealthService? deviceHealthService,
    FeatureFlagService? featureFlags,
    DeviceMatrixService? deviceMatrixService,
    DeviceProfile? deviceProfile,
  })  : _deviceHealthService = deviceHealthService ?? FakeDeviceHealthService(),
        _featureFlags = featureFlags ?? FeatureFlagService(),
        _deviceProfile = deviceProfile ?? DeviceProfile.androidPixel8Tier1(),
        _deviceMatrixService = deviceMatrixService ??
            DefaultDeviceMatrixService(
              initialProfile: deviceProfile ?? DeviceProfile.androidPixel8Tier1(),
            ) {
    if (simulateChunkSync) {
      _mockSyncProgress = SessionSyncProgress(
        sessionId: 'sess-mock-sync-001',
        totalChunks: 2,
        verifiedChunks: 0,
        uploadedChunks: 0,
        uploadingChunks: 0,
        recordedChunks: 2,
        failedChunks: 0,
        corruptChunks: 0,
        totalBytes: 2500,
        uploadedBytes: 0,
        progressRatio: 0.0,
        overallSyncState: SyncState.recordingLocal,
      );
    }
    if (initialCrashSession != null) {
      _mockPendingCrashSession = initialCrashSession;
    } else if (simulatePendingCrash) {
      _mockPendingCrashSession = ActiveCaptureSession(
        sessionId: 'sess-crash-simulated-001',
        meetingId: 'mtg-101',
        tenantId: 'org-001',
        startedAtUtc: DateTime.now().subtract(const Duration(minutes: 5)),
        currentChunkIndex: 2,
        currentChunkStartMs: 120000,
        currentChunkFilePath: 'build/local_audio_storage/sess-crash-simulated-001/sess-crash-simulated-001_chunk_2.m4a',
        isInterrupted: false,
        lastHeartbeatUtc: DateTime.now().subtract(const Duration(minutes: 1)),
      );
    }

    if (manifestDb != null && audioCaptureDevice != null) {
      _captureEngine = ResilientCaptureEngine(
        device: audioCaptureDevice!,
        manifestDb: manifestDb!,
        baseStorageDirectory: baseStorageDirectory ?? 'build/local_audio_storage',
        deviceHealthService: _deviceHealthService,
        deviceMatrixService: _deviceMatrixService,
        deviceProfile: _deviceProfile,
      );
    }

    if (manifestDb != null) {
      _syncEngine = ResumableChunkSyncEngine(
        manifestDb: manifestDb!,
        backend: mediaSyncBackend ?? FakeMediaSyncBackend(),
      );
    }
  }

  static const List<Organization> _sampleOrgs = [
    Organization(
      id: 'org-001',
      name: 'Direction Générale Reunitool',
      code: 'DGR',
    ),
    Organization(
      id: 'org-002',
      name: 'Conseil d\'Administration OHADA',
      code: 'CAO',
    ),
  ];

  late final Map<String, List<Meeting>> _meetingsByOrg = {
    'org-001': [
      Meeting(
        id: 'mtg-101',
        organizationId: 'org-001',
        title: 'Séance Ordinaire du Conseil de Direction',
        scheduledAt: DateTime.now().add(const Duration(hours: 1)),
        location: 'Salle plénière A & Visioconférence',
        attendeesCount: 8,
        status: MeetingStatus.preparation,
        agendaPoints: const [
          'Approbation du procès-verbal de la session précédente',
          'Point sur la gouvernance et conformité OHADA',
          'Examen des résolutions d\'investissement Q3',
          'Questions diverses et clôture',
        ],
      ),
      Meeting(
        id: 'mtg-102',
        organizationId: 'org-001',
        title: 'Comité de Suivi Opérationnel',
        scheduledAt: DateTime.now().subtract(const Duration(days: 2)),
        location: 'Salle B',
        attendeesCount: 5,
        status: MeetingStatus.concluded,
        agendaPoints: const [
          'Revue des jalons techniques',
          'Budget et calendrier prévisionnel',
        ],
      ),
    ],
    'org-002': [
      Meeting(
        id: 'mtg-201',
        organizationId: 'org-002',
        title: 'Session Statutaire Ordinaire OHADA',
        scheduledAt: DateTime.now().add(const Duration(hours: 2)),
        location: 'Siège OHADA - Salle des Actes',
        attendeesCount: 12,
        status: MeetingStatus.preparation,
        agendaPoints: const [
          'Vérification du quorum et des pouvoirs',
          'Rapport de gestion et certification des comptes',
          'Approbation des résolutions',
        ],
      ),
    ],
  };

  final Map<String, MeetingSession> _sessionsById = {};
  final Map<String, String> _idempotencyIndex = {}; // idempotencyKey -> sessionId
  final Map<String, String> _activeSessionByMeetingId = {}; // meetingId -> sessionId
  int _sessionSequence = 0;

  @override
  Future<List<Organization>> getOrganizations() async {
    if (simulateEmpty) return [];
    return _sampleOrgs;
  }

  @override
  Future<Organization?> getActiveOrganization() async {
    if (simulateEmpty) return null;
    return _sampleOrgs.first;
  }

  @override
  Future<List<Meeting>> getMeetings(String organizationId) async {
    if (simulateEmpty) return [];
    return List.unmodifiable(_meetingsByOrg[organizationId] ?? []);
  }

  @override
  Future<Meeting?> getTodayMeeting(String organizationId) async {
    if (simulateEmpty) return null;
    final meetings = await getMeetings(organizationId);
    return meetings.isNotEmpty ? meetings.first : null;
  }

  @override
  Future<List<ActionItem>> getMyActions({String? tenantId}) async {
    if (simulateEmpty) return [];
    if (tenantId != null) {
      final active = await getActiveOrganization();
      if (active != null && tenantId != active.id) {
        throw ActionTenantMismatchException('Tenant non autorisé : $tenantId');
      }
      return _inMemoryActions.where((a) => a.tenantId == tenantId).toList();
    }
    return List.unmodifiable(_inMemoryActions);
  }

  @override
  Future<ActionItem> updateActionStatus(UpdateActionStatusCommand command) async {
    command.validate();

    final activeOrg = await getActiveOrganization();
    if (activeOrg == null || command.tenantId != activeOrg.id) {
      throw ActionTenantMismatchException('Accès refusé : tenant non autorisé (${command.tenantId})');
    }

    final index = _inMemoryActions.indexWhere((a) => a.id == command.actionId);
    if (index == -1) {
      throw ActionNotFoundException(command.actionId);
    }

    final currentAction = _inMemoryActions[index];
    if (currentAction.tenantId != command.tenantId) {
      throw const ActionTenantMismatchException();
    }

    if (currentAction.revision != command.expectedRevision) {
      throw ActionStaleRevisionException(
        currentRevision: currentAction.revision,
        expectedRevision: command.expectedRevision,
      );
    }

    final newRevision = currentAction.revision + 1;
    final updatedAction = currentAction.copyWith(
      status: command.newStatus,
      revision: newRevision,
      updatedAt: DateTime.now(),
    );

    _inMemoryActions[index] = updatedAction;

    _actionAudits.add(
      ActionMutationAudit(
        actionId: command.actionId,
        tenantId: command.tenantId,
        actorId: command.actorId,
        timestamp: DateTime.now(),
        previousStatus: currentAction.status,
        newStatus: command.newStatus,
        revision: newRevision,
      ),
    );

    return updatedAction;
  }

  @override
  Future<ActionItem> updateActionProgressNote(UpdateActionProgressNoteCommand command) async {
    command.validate();

    final activeOrg = await getActiveOrganization();
    if (activeOrg == null || command.tenantId != activeOrg.id) {
      throw ActionTenantMismatchException('Accès refusé : tenant non autorisé (${command.tenantId})');
    }

    final index = _inMemoryActions.indexWhere((a) => a.id == command.actionId);
    if (index == -1) {
      throw ActionNotFoundException(command.actionId);
    }

    final currentAction = _inMemoryActions[index];
    if (currentAction.tenantId != command.tenantId) {
      throw const ActionTenantMismatchException();
    }

    if (currentAction.revision != command.expectedRevision) {
      throw ActionStaleRevisionException(
        currentRevision: currentAction.revision,
        expectedRevision: command.expectedRevision,
      );
    }

    final newRevision = currentAction.revision + 1;
    final updatedAction = currentAction.copyWith(
      progressNote: command.progressNote,
      revision: newRevision,
      updatedAt: DateTime.now(),
    );

    _inMemoryActions[index] = updatedAction;

    _actionAudits.add(
      ActionMutationAudit(
        actionId: command.actionId,
        tenantId: command.tenantId,
        actorId: command.actorId,
        timestamp: DateTime.now(),
        previousProgressNote: currentAction.progressNote,
        newProgressNote: command.progressNote,
        revision: newRevision,
      ),
    );

    return updatedAction;
  }

  @override
  Future<List<ActionMutationAudit>> getActionAuditHistory(String actionId) async {
    return List.unmodifiable(_actionAudits.where((a) => a.actionId == actionId));
  }

  List<ActionItem> _buildInitialActions() {
    return [
      ActionItem(
        id: 'act-001',
        tenantId: 'org-001',
        meetingId: 'meet-2026-09-28-codir',
        meetingTitle: 'CODIR du 28/09/2026',
        title: 'Finaliser le plan média et valider les devis des prestataires',
        description: 'Préparer la recommandation finale pour validation en réunion suivante.',
        assigneeId: 'usr-001',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().add(const Duration(days: 8)),
        priority: ActionPriority.high,
        status: ActionStatus.inProgress,
        evidence: const ActionEvidenceAnchor(
          meetingId: 'meet-2026-09-28-codir',
          meetingTitle: 'CODIR du 28/09/2026',
          sessionId: 'ses-001-codir',
          audioStartOffsetMs: 864200,
          audioEndOffsetMs: 882200,
          audioDurationSeconds: 18,
          label: 'Extrait source (18s)',
          transcriptSnippet: 'Steve : "Je m\'engage à finaliser le plan média d\'ici le 15 octobre avec les devis chiffrés."',
        ),
        progressNote: 'Devis prestataires reçus et comparatif budgétaire consolidé.',
        revision: 2,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
      ActionItem(
        id: 'act-002',
        tenantId: 'org-001',
        meetingId: 'meet-2026-09-28-codir',
        meetingTitle: 'CODIR du 28/09/2026',
        title: 'Transmettre le rapport d\'audit interne aux commissaires aux comptes',
        description: 'Transmission officielle sous pli sécurisé des conclusions d\'audit.',
        assigneeId: 'usr-001',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().add(const Duration(days: 3)),
        priority: ActionPriority.urgent,
        status: ActionStatus.blocked,
        evidence: const ActionEvidenceAnchor(
          meetingId: 'meet-2026-09-28-codir',
          meetingTitle: 'CODIR du 28/09/2026',
          sessionId: 'ses-001-codir',
          audioStartOffsetMs: 1204000,
          audioEndOffsetMs: 1228000,
          audioDurationSeconds: 24,
          label: 'Extrait source (24s)',
          transcriptSnippet: 'Président : "Le rapport d\'audit doit être transmis sous 72h aux commissaires."',
        ),
        progressNote: 'En attente des signatures de la commission de contrôle interne.',
        revision: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      ActionItem(
        id: 'act-003',
        tenantId: 'org-001',
        meetingId: 'meet-2026-09-25-ca',
        meetingTitle: 'Conseil d\'Administration du 25/09/2026',
        title: 'Vérifier la conformité des mandats et du quorum avant la prochaine AG',
        description: 'Vérification juridique et statutaire des procurations reçues.',
        assigneeId: 'usr-001',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().add(const Duration(days: 5)),
        priority: ActionPriority.medium,
        status: ActionStatus.pending,
        evidence: const ActionEvidenceAnchor(
          meetingId: 'meet-2026-09-25-ca',
          meetingTitle: 'Conseil d\'Administration du 25/09/2026',
          audioDurationSeconds: 15,
          label: 'Extrait source (15s)',
        ),
        revision: 1,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        updatedAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      ActionItem(
        id: 'act-004',
        tenantId: 'org-001',
        meetingId: 'meet-2026-09-20-copil',
        meetingTitle: 'Comité de Pilotage du 20/09/2026',
        title: 'Réviser la grille tarifaire des prestations régionales',
        description: 'Harmonisation des tarifs territoriaux suite aux arbitrages du directoire.',
        assigneeId: 'usr-001',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().subtract(const Duration(days: 1)),
        priority: ActionPriority.low,
        status: ActionStatus.completed,
        progressNote: 'Grille tarifaire mise à jour et diffusée aux directions opérationnelles.',
        revision: 3,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];
  }

  List<InboxNotificationItem> _buildInitialNotifications() {
    final now = DateTime.now();
    return [
      InboxNotificationItem(
        id: 'notif-001',
        tenantId: 'org-001',
        recipientId: 'usr-001',
        eventType: NotificationEventType.actionAssigned,
        title: 'Nouvelle action prioritaire assignée',
        body: 'Steve, une action "Finaliser le plan média et valider les devis des prestataires" vous a été assignée avec échéance au 15/10/2026.',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR du 28/09/2026',
        deepLink: 'reunitool://app/actions/act-001',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 3)),
        actionId: 'act-001',
        actionPriority: ActionPriority.high,
        actorName: 'Mariam S.',
      ),
      InboxNotificationItem(
        id: 'notif-002',
        tenantId: 'org-001',
        recipientId: 'usr-001',
        eventType: NotificationEventType.approvalRequested,
        title: 'Demande d\'approbation requise',
        body: 'Le projet de procès-verbal pour la séance du 28/09/2026 attend votre visa officiel.',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR du 28/09/2026',
        deepLink: 'reunitool://app/meetings/mtg-101',
        isRead: false,
        createdAt: now.subtract(const Duration(hours: 6)),
        actorName: 'Claire D.',
      ),
      InboxNotificationItem(
        id: 'notif-003',
        tenantId: 'org-001',
        recipientId: 'usr-001',
        eventType: NotificationEventType.transcriptionReady,
        title: 'Transcription audio prête',
        body: 'La transcription et l\'alignement des locuteurs de la séance du 28/09/2026 sont terminés.',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR du 28/09/2026',
        deepLink: 'reunitool://app/meetings/mtg-101',
        isRead: true,
        readAt: now.subtract(const Duration(hours: 12)),
        createdAt: now.subtract(const Duration(hours: 14)),
        actorName: 'Moteur ASR',
      ),
      InboxNotificationItem(
        id: 'notif-004',
        tenantId: 'org-001',
        recipientId: 'usr-001',
        eventType: NotificationEventType.invitationReceived,
        title: 'Convocation reçue',
        body: 'Vous êtes convoqué à la session statutaire ordinaire du Conseil d\'Administration.',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR du 28/09/2026',
        deepLink: 'reunitool://app/meetings/mtg-101',
        isRead: true,
        readAt: now.subtract(const Duration(days: 1)),
        createdAt: now.subtract(const Duration(days: 2)),
        actorName: 'Secrétariat Général',
      ),
      InboxNotificationItem(
        id: 'notif-005',
        tenantId: 'org-001',
        recipientId: 'usr-001',
        eventType: NotificationEventType.published,
        title: 'Procès-verbal officiel publié',
        body: 'Le document officiel de la séance du 25/09/2026 a été signé et publié.',
        meetingId: 'mtg-101',
        meetingTitle: 'Conseil d\'Administration du 25/09/2026',
        deepLink: 'reunitool://app/meetings/mtg-101',
        isRead: true,
        readAt: now.subtract(const Duration(days: 3)),
        createdAt: now.subtract(const Duration(days: 4)),
        actorName: 'Greffe & Direction',
      ),
    ];
  }

  @override
  Future<List<InboxNotificationItem>> getInboxNotifications({String? tenantId, String? userId}) async {
    if (simulateEmpty) return [];
    if (tenantId != null) {
      final active = await getActiveOrganization();
      if (active != null && tenantId != active.id) {
        throw NotificationTenantMismatchException('Tenant non autorisé : $tenantId');
      }
      return _inMemoryNotifications
          .where((n) => n.tenantId == tenantId && (userId == null || n.recipientId == userId))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return List.unmodifiable(_inMemoryNotifications
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));
  }

  @override
  Future<int> getUnreadNotificationsCount({String? tenantId, String? userId}) async {
    final list = await getInboxNotifications(tenantId: tenantId, userId: userId);
    return list.where((n) => !n.isRead).length;
  }

  @override
  Future<InboxNotificationItem> markNotificationRead(MarkNotificationReadCommand command) async {
    command.validate();
    final activeOrg = await getActiveOrganization();
    if (activeOrg == null || command.tenantId != activeOrg.id) {
      throw NotificationTenantMismatchException('Accès refusé : tenant non autorisé (${command.tenantId})');
    }

    final index = _inMemoryNotifications.indexWhere((n) => n.id == command.notificationId);
    if (index == -1) {
      throw NotificationNotFoundException(command.notificationId);
    }

    final current = _inMemoryNotifications[index];
    if (current.tenantId != command.tenantId) {
      throw const NotificationTenantMismatchException();
    }

    final updated = current.copyWith(
      isRead: command.isRead,
      readAt: command.isRead ? DateTime.now() : null,
    );
    _inMemoryNotifications[index] = updated;

    final unread = _inMemoryNotifications.where((n) => !n.isRead && n.tenantId == command.tenantId).length;
    _unreadNotificationsController.add(unread);

    return updated;
  }

  @override
  Future<int> markAllNotificationsRead(MarkAllNotificationsReadCommand command) async {
    command.validate();
    final activeOrg = await getActiveOrganization();
    if (activeOrg == null || command.tenantId != activeOrg.id) {
      throw NotificationTenantMismatchException('Accès refusé : tenant non autorisé (${command.tenantId})');
    }

    int count = 0;
    final now = DateTime.now();
    for (int i = 0; i < _inMemoryNotifications.length; i++) {
      final item = _inMemoryNotifications[i];
      if (item.tenantId == command.tenantId && !item.isRead) {
        _inMemoryNotifications[i] = item.copyWith(isRead: true, readAt: now);
        count++;
      }
    }

    _unreadNotificationsController.add(0);
    return count;
  }

  @override
  Future<NotificationIntent> emitNotificationIntent(NotificationIntent intent) async {
    if (!intent.isConfidentialityCompliant) {
      throw const NotificationValidationException('Confidentiality violation: intent leaks raw transcript or audio markers');
    }
    _emittedIntents.add(intent);

    if (intent.channels.contains(NotificationChannel.inApp)) {
      final inboxItem = InboxNotificationItem(
        id: 'inbox-${intent.id}',
        tenantId: intent.tenantId,
        recipientId: intent.recipientId,
        eventType: intent.eventType,
        title: intent.title,
        body: intent.body,
        meetingId: intent.meetingId,
        meetingTitle: intent.meetingTitle,
        deepLink: intent.deepLink,
        isRead: false,
        createdAt: intent.createdAt,
        actionId: intent.entityId,
        actorName: intent.metadata['actorName'] as String?,
      );
      _inMemoryNotifications.insert(0, inboxItem);
      final count = _inMemoryNotifications.where((n) => !n.isRead && n.tenantId == intent.tenantId).length;
      _unreadNotificationsController.add(count);
    }

    return intent;
  }

  @override
  Future<MeetingSession> startMeetingNow(StartMeetingCommand command) async {
    // 1. Validation de la commande
    command.validate();

    // 2. Vérification sécurité / tenant et capability
    final isAuthorizedTenant = _sampleOrgs.any((org) => org.id == command.tenantId);
    if (!isAuthorizedTenant) {
      throw ArgumentError('Tenant non autorisé ou inexistant: ${command.tenantId}');
    }

    // 3. Vérification de l'existence de la réunion pour ce tenant
    final orgMeetings = _meetingsByOrg[command.tenantId] ?? [];
    final meetingIndex = orgMeetings.indexWhere((m) => m.id == command.meetingId);
    if (meetingIndex == -1) {
      throw ArgumentError('Réunion introuvable pour ce tenant: ${command.meetingId}');
    }

    // 3b. Règle de sûreté stricte : blocage immédiat de tout démarrage si l'appareil est en état critique (Ticket 4.5)
    if (_deviceHealthService.isBlocked) {
      final issuesSummary = _deviceHealthService.activeIssues.isNotEmpty
          ? _deviceHealthService.activeIssues.join(' ; ')
          : 'Stockage ou batterie sous les seuils de sûreté critiques';
      throw DeviceHealthBlockedException(
        'Démarrage refusé : sécurité matérielle critique ($issuesSummary). Veuillez libérer du stockage ou brancher l\'appareil.',
        status: _deviceHealthService.currentSafeguardStatus,
        issues: _deviceHealthService.activeIssues,
        snapshot: _deviceHealthService.currentSnapshot,
      );
    }

    // 3c. Contrôle formel de la matrice d'appareils et de l'OS (Ticket 4.7 / POC-1)
    _deviceMatrixService.assertDeviceCanStart(
      _deviceProfile,
      healthSnapshot: _deviceHealthService.currentSnapshot,
    );

    // 4. Idempotence exacte : même clé d'idempotence = même résultat garanti sans duplication
    if (_idempotencyIndex.containsKey(command.idempotencyKey)) {
      final existingSessionId = _idempotencyIndex[command.idempotencyKey]!;
      return _sessionsById[existingSessionId]!;
    }
    if (manifestDb != null) {
      final existingSession = await manifestDb!.getSessionByIdempotencyKey(command.idempotencyKey);
      if (existingSession != null) {
        _sessionsById[existingSession.id] = existingSession;
        _idempotencyIndex[command.idempotencyKey] = existingSession.id;
        return existingSession;
      }
    }

    // 5. Reprise de session active : si une session est déjà active sur cette réunion, on la reprend
    if (_activeSessionByMeetingId.containsKey(command.meetingId)) {
      final activeSessionId = _activeSessionByMeetingId[command.meetingId]!;
      final activeSession = _sessionsById[activeSessionId];
      if (activeSession != null && activeSession.status == MeetingSessionStatus.active) {
        _idempotencyIndex[command.idempotencyKey] = activeSession.id;
        return activeSession;
      }
    }
    if (manifestDb != null) {
      final activeSession = await manifestDb!.getActiveMeetingSessionForMeeting(command.meetingId);
      if (activeSession != null) {
        _sessionsById[activeSession.id] = activeSession;
        _activeSessionByMeetingId[command.meetingId] = activeSession.id;
        _idempotencyIndex[command.idempotencyKey] = activeSession.id;
        return activeSession;
      }
    }

    // 6. Initialisation de la session et démarrage de la captation
    _sessionSequence++;
    final sessionId = command.clientSessionId ?? 'sess-tracer-$_sessionSequence';
    final now = command.startedAt ?? DateTime.now().toUtc();

    CaptureSource captureSource;
    if (_captureEngine != null) {
      await _captureEngine!.startCapture(
        sessionId: sessionId,
        meetingId: command.meetingId,
        tenantId: command.tenantId,
        chunkDuration: chunkDuration,
      );

      final isSimulated = audioCaptureDevice is SimulatedAudioDevice;
      captureSource = CaptureSource(
        id: 'src-local-$sessionId',
        sessionId: sessionId,
        type: command.sourceType,
        name: isSimulated
            ? 'Microphone Mobile Simulé (POC-1 Engine)'
            : 'Microphone Mobile Local',
        isPrimary: true,
        isMock: isSimulated,
        adapterDescriptor: isSimulated
            ? 'Local Audio Manifest Recorder (Simulé - AAC/SHA-256)'
            : 'Local Audio Manifest Recorder (Physique - AAC/SHA-256)',
        metadata: {
          'offlineFirst': true,
          'chunkDurationSec': chunkDuration.inSeconds,
          'storageDirectory': '${baseStorageDirectory ?? 'build/local_audio_storage'}/$sessionId',
          'claimRealRecording': !isSimulated,
          'observedPersistence': true,
        },
      );
    } else {
      captureSource = CaptureSource(
        id: 'src-tracer-$_sessionSequence',
        sessionId: sessionId,
        type: command.sourceType,
        name: simulateOfflineManifest
            ? 'Microphone Mobile Simulé (POC-1 Engine)'
            : 'Microphone Mobile (Tracer Client Mock)',
        isPrimary: true,
        isMock: true,
        adapterDescriptor: simulateOfflineManifest
            ? 'Local Audio Manifest Recorder (Simulé - AAC/SHA-256)'
            : 'Adaptateur Traceur Client (Mock/Fake - Sans captation physique)',
        metadata: {
          'simulated': true,
          'claimRealRecording': false,
          'channelCount': 1,
          'sampleRateHz': 16000,
          if (simulateOfflineManifest) 'offlineFirst': true,
        },
      );
    }

    int existingSessionCount = _sessionsById.values
        .where((s) => s.meetingId == command.meetingId)
        .length;
    if (manifestDb != null) {
      final dbSessions = await manifestDb!.getMeetingSessionsForMeeting(command.meetingId);
      if (dbSessions.length > existingSessionCount) {
        existingSessionCount = dbSessions.length;
      }
    }

    final session = MeetingSession(
      id: sessionId,
      meetingId: command.meetingId,
      tenantId: command.tenantId,
      sessionNumber: existingSessionCount + 1,
      status: MeetingSessionStatus.active,
      startedAt: now,
      endedAt: null,
      captureSources: [captureSource],
      idempotencyKey: command.idempotencyKey,
      createdAt: now,
      updatedAt: now,
    );

    // Enregistrement en mémoire et en base locale SQLite (append-only)
    _sessionsById[sessionId] = session;
    _idempotencyIndex[command.idempotencyKey] = sessionId;
    _activeSessionByMeetingId[command.meetingId] = sessionId;

    if (manifestDb != null) {
      await manifestDb!.saveMeetingSession(session);
    }

    // Mise à jour du statut de la réunion vers inProgress
    final meeting = orgMeetings[meetingIndex];
    orgMeetings[meetingIndex] = Meeting(
      id: meeting.id,
      organizationId: meeting.organizationId,
      title: meeting.title,
      scheduledAt: meeting.scheduledAt,
      location: meeting.location,
      attendeesCount: meeting.attendeesCount,
      status: MeetingStatus.inProgress,
      agendaPoints: meeting.agendaPoints,
    );

    return session;
  }

  @override
  Future<MeetingSession?> getActiveSession(String meetingId) async {
    final sessionId = _activeSessionByMeetingId[meetingId];
    if (sessionId != null) {
      final session = _sessionsById[sessionId];
      if (session != null && session.status == MeetingSessionStatus.active) {
        return session;
      }
    }
    if (manifestDb != null) {
      final dbSession = await manifestDb!.getActiveMeetingSessionForMeeting(meetingId);
      if (dbSession != null) {
        _sessionsById[dbSession.id] = dbSession;
        _activeSessionByMeetingId[meetingId] = dbSession.id;
        return dbSession;
      }
    }
    return null;
  }

  @override
  Future<MeetingSession> concludeSession(String sessionId) async {
    MeetingSession? session = _sessionsById[sessionId];
    if (session == null && manifestDb != null) {
      session = await manifestDb!.getMeetingSession(sessionId);
    }
    if (session == null) {
      throw ArgumentError('Session introuvable: $sessionId');
    }

    if (_captureEngine != null && _captureEngine!.activeSession != null) {
      await _captureEngine!.stopCapture();
    }

    final now = DateTime.now().toUtc();
    final concluded = session.copyWith(
      status: MeetingSessionStatus.concluded,
      endedAt: now,
      updatedAt: now,
    );

    final targetMeetingId = session.meetingId;
    final targetTenantId = session.tenantId;

    _sessionsById[sessionId] = concluded;
    if (_activeSessionByMeetingId[targetMeetingId] == sessionId) {
      _activeSessionByMeetingId.remove(targetMeetingId);
    }

    if (manifestDb != null) {
      await manifestDb!.updateMeetingSessionStatus(
        sessionId,
        MeetingSessionStatus.concluded,
        endedAt: now,
      );
    }

    // Mettre à jour la réunion si plus aucune session active
    final orgMeetings = _meetingsByOrg[targetTenantId] ?? [];
    final meetingIndex = orgMeetings.indexWhere((m) => m.id == targetMeetingId);
    if (meetingIndex != -1) {
      final meeting = orgMeetings[meetingIndex];
      orgMeetings[meetingIndex] = Meeting(
        id: meeting.id,
        organizationId: meeting.organizationId,
        title: meeting.title,
        scheduledAt: meeting.scheduledAt,
        location: meeting.location,
        attendeesCount: meeting.attendeesCount,
        status: MeetingStatus.concluded,
        agendaPoints: meeting.agendaPoints,
      );
    }

    return concluded;
  }

  @override
  Future<List<RecordingChunk>> getSessionChunks(String sessionId) async {
    if (manifestDb != null) {
      return await manifestDb!.getChunksForSession(sessionId);
    }
    return [];
  }

  @override
  Future<List<TimelineGap>> getSessionGaps(String sessionId) async {
    if (manifestDb != null) {
      return await manifestDb!.getGapsForSession(sessionId);
    }
    return List.unmodifiable(_mockGaps);
  }

  @override
  Future<CaptureSessionMetrics?> getCaptureMetrics(String sessionId) async {
    if (_captureEngine != null) {
      return await _captureEngine!.getMetrics(sessionId);
    }
    return null;
  }

  @override
  Future<RecoveryResult> recoverUnsealedSession() async {
    if (_captureEngine != null) {
      final recovery = await _captureEngine!.recoverUnsealedSessionOnStartup();
      return recovery;
    }
    return const RecoveryResult(
      sessionRecovered: false,
      message: 'No capture engine configured.',
    );
  }

  // Ticket 4.2: Background and interruption gaps
  @override
  bool get isCaptureInterrupted => _captureEngine?.isInterrupted ?? _mockIsInterrupted;

  @override
  GapReason? get currentInterruptionReason =>
      _captureEngine?.currentInterruptionReason ?? _mockInterruptionReason;

  @override
  Stream<bool>? get onInterruptionChanged =>
      _captureEngine?.onInterruptionChanged ?? _mockInterruptionController.stream;

  @override
  Future<RecordingChunk?> simulateInterruption(GapReason reason) async {
    if (_captureEngine != null) {
      return await _captureEngine!.handleInterruptionStart(reason);
    }
    _mockIsInterrupted = true;
    _mockInterruptionReason = reason;
    _mockInterruptionController.add(true);
    return null;
  }

  @override
  Future<TimelineGap?> resumeAfterInterruption() async {
    if (_captureEngine != null) {
      return await _captureEngine!.handleInterruptionResume();
    }
    if (!_mockIsInterrupted) return null;
    final gap = TimelineGap(
      id: 'mock-gap-${_mockGaps.length + 1}',
      sessionId: _sessionsById.values.isNotEmpty ? _sessionsById.values.last.id : 'mock-sess',
      startMs: _mockGaps.length * 5000,
      endMs: _mockGaps.length * 5000 + 3500,
      reason: _mockInterruptionReason ?? GapReason.osInterruption,
      observedAtUtc: DateTime.now().toUtc(),
    );
    _mockGaps.add(gap);
    _mockIsInterrupted = false;
    _mockInterruptionReason = null;
    _mockInterruptionController.add(false);
    return gap;
  }

  // Ticket 4.3: Crash Recovery & Operational Reconciliation
  void setPendingCrashSession(ActiveCaptureSession? session) {
    _mockPendingCrashSession = session;
  }

  @override
  Future<ActiveCaptureSession?> checkPendingCrashRecovery() async {
    if (_mockPendingCrashSession != null) {
      return _mockPendingCrashSession;
    }
    if (manifestDb != null) {
      final active = await manifestDb!.getActiveSession();
      if (active != null) {
        return active;
      }
      final unconcluded = await manifestDb!.getUnconcludedMeetingSessions();
      if (unconcluded.isNotEmpty) {
        final first = unconcluded.first;
        return ActiveCaptureSession(
          sessionId: first.id,
          meetingId: first.meetingId,
          tenantId: first.tenantId,
          startedAtUtc: first.startedAt,
          currentChunkIndex: 0,
          currentChunkStartMs: 0,
          currentChunkFilePath: '${baseStorageDirectory ?? "build/local_audio_storage"}/${first.id}/${first.id}_chunk_0.m4a',
          isInterrupted: false,
          lastHeartbeatUtc: first.updatedAt,
        );
      }
    }
    return null;
  }

  @override
  Future<RecoveryResult> recoverAndResumeSession(String sessionId) async {
    _mockPendingCrashSession = null;
    if (_captureEngine != null) {
      final result = await _captureEngine!.recoverUnsealedSessionOnStartup(resumeRecording: true);
      if (_captureEngine!.activeSession != null) {
        final active = _captureEngine!.activeSession!;
        _activeSessionByMeetingId[active.meetingId] = active.sessionId;
      }
      return result;
    }

    final now = DateTime.now().toUtc();
    final gap = TimelineGap(
      id: '${sessionId}_crash_gap_${now.millisecondsSinceEpoch}',
      sessionId: sessionId,
      startMs: 12000,
      endMs: 15000,
      reason: GapReason.appCrashRecovery,
      observedAtUtc: now,
    );
    _mockGaps.add(gap);
    if (manifestDb != null) {
      await manifestDb!.insertTimelineGap(gap);
      await manifestDb!.clearActiveSession(sessionId);
    }
    return RecoveryResult(
      sessionRecovered: true,
      sessionId: sessionId,
      crashGap: gap,
      message: 'Mock crash session recovered and resumed.',
    );
  }

  @override
  Future<RecoveryResult> recoverAndConcludeSession(String sessionId) async {
    _mockPendingCrashSession = null;
    RecoveryResult result;
    if (_captureEngine != null) {
      result = await _captureEngine!.recoverUnsealedSessionOnStartup(resumeRecording: false);
    } else {
      final now = DateTime.now().toUtc();
      final gap = TimelineGap(
        id: '${sessionId}_crash_gap_${now.millisecondsSinceEpoch}',
        sessionId: sessionId,
        startMs: 12000,
        endMs: 15000,
        reason: GapReason.appCrashRecovery,
        observedAtUtc: now,
      );
      _mockGaps.add(gap);
      if (manifestDb != null) {
        await manifestDb!.insertTimelineGap(gap);
        await manifestDb!.clearActiveSession(sessionId);
      }
      result = RecoveryResult(
        sessionRecovered: true,
        sessionId: sessionId,
        crashGap: gap,
        message: 'Mock crash session recovered and concluded.',
      );
    }

    if (_sessionsById.containsKey(sessionId) || manifestDb != null) {
      try {
        await concludeSession(sessionId);
      } catch (_) {}
    }
    return result;
  }

  // Ticket 4.4: Resumable chunk sync
  @override
  Future<SessionSyncManifest> syncSessionChunks(String sessionId, {String? tenantId}) async {
    if (_syncEngine != null) {
      return await _syncEngine!.syncSessionChunks(sessionId, tenantId: tenantId);
    }
    if (_mockSyncProgress != null) {
      _mockSyncProgress = SessionSyncProgress(
        sessionId: sessionId,
        totalChunks: _mockSyncProgress!.totalChunks,
        verifiedChunks: _mockSyncProgress!.totalChunks,
        uploadedChunks: 0,
        uploadingChunks: 0,
        recordedChunks: 0,
        failedChunks: 0,
        corruptChunks: 0,
        totalBytes: _mockSyncProgress!.totalBytes,
        uploadedBytes: _mockSyncProgress!.totalBytes,
        progressRatio: 1.0,
        overallSyncState: SyncState.syncedDurable,
      );
      _mockSyncProgressController.add(_mockSyncProgress!);
    }
    return SessionSyncManifest(
      sessionId: sessionId,
      meetingId: 'mtg-$sessionId',
      captureSourceId: 'src-$sessionId',
      totalChunks: _mockSyncProgress?.totalChunks ?? 0,
      totalDurationMs: 120000,
      totalByteLength: _mockSyncProgress?.totalBytes ?? 0,
      overallSyncState: SyncState.syncedDurable,
      chunks: const [],
      createdAtUtc: DateTime.now().toUtc(),
    );
  }

  @override
  Future<SessionSyncProgress> getSessionSyncProgress(String sessionId) async {
    if (manifestDb != null) {
      return await manifestDb!.getSessionSyncProgress(sessionId);
    }
    return _mockSyncProgress ??
        SessionSyncProgress(
          sessionId: sessionId,
          totalChunks: 0,
          verifiedChunks: 0,
          uploadedChunks: 0,
          uploadingChunks: 0,
          recordedChunks: 0,
          failedChunks: 0,
          corruptChunks: 0,
          totalBytes: 0,
          uploadedBytes: 0,
          progressRatio: 0.0,
          overallSyncState: SyncState.recordingLocal,
        );
  }

  @override
  Stream<SessionSyncProgress>? get onSyncProgressChanged =>
      _syncEngine?.onSyncProgress ?? _mockSyncProgressController.stream;

  @override
  Future<int> purgeVerifiedChunks(String sessionId) async {
    if (_syncEngine != null) {
      return await _syncEngine!.purgeVerifiedChunks(sessionId);
    }
    final purged = _mockSyncProgress?.verifiedChunks ?? 0;
    if (_mockSyncProgress != null) {
      _mockSyncProgress = SessionSyncProgress(
        sessionId: sessionId,
        totalChunks: 0,
        verifiedChunks: 0,
        uploadedChunks: 0,
        uploadingChunks: 0,
        recordedChunks: 0,
        failedChunks: 0,
        corruptChunks: 0,
        totalBytes: 0,
        uploadedBytes: 0,
        progressRatio: 0.0,
        overallSyncState: SyncState.syncedDurable,
      );
      _mockSyncProgressController.add(_mockSyncProgress!);
    }
    return purged;
  }

  @override
  Future<bool> purgeChunkLocalFile(String sessionId, int chunkIndex) async {
    if (_syncEngine != null) {
      return await _syncEngine!.purgeChunkLocalFile(sessionId, chunkIndex);
    }
    return false;
  }

  @override
  Future<List<LocalChunkRecord>> getSessionChunkRecords(String sessionId) async {
    if (manifestDb != null) {
      return await manifestDb!.getChunkRecordsForSession(sessionId);
    }
    return [];
  }

  // Ticket 13.3: Local purge eligibility & certified retention (Epic 13)
  @override
  Future<LocalPurgeEligibility> evaluateLocalPurgeEligibility(
    String sessionId, {
    String? tenantId,
    bool simulateLegalHold = false,
  }) async {
    final activeOrg = await getActiveOrganization();
    final effectiveTenant = tenantId ?? activeOrg?.id ?? 'org-001';

    // 1. Isolation multi-tenant
    if (activeOrg != null && effectiveTenant != activeOrg.id) {
      return LocalPurgeEligibility(
        sessionId: sessionId,
        tenantId: effectiveTenant,
        meetingId: 'unknown',
        isEligible: false,
        reason: PurgeRefusalReason.unauthorizedTenant,
        totalChunks: 0,
        verifiedChunks: 0,
        hasActiveLegalHold: false,
        signature: '',
        evaluatedAt: DateTime.now().toUtc(),
      );
    }

    // 2. Inspection des enregistrements du manifest local
    int total = 0;
    int verified = 0;
    bool hasCorrupt = false;
    bool hasAcceptedOnly = false;

    if (manifestDb != null) {
      final records = await manifestDb!.getChunkRecordsForSession(sessionId);
      total = records.length;
      if (total > 0) {
        for (final r in records) {
          if (r.syncStatus == 'VERIFIED_SERVER' && r.receipt is VerifiedDurableReceipt) {
            final vr = r.receipt as VerifiedDurableReceipt;
            if (vr.sha256Verified && vr.sha256 == r.chunk.sha256) {
              verified++;
            } else {
              hasCorrupt = true;
            }
          } else if (r.syncStatus == 'ACCEPTED') {
            hasAcceptedOnly = true;
          } else if (r.syncStatus == 'CORRUPT' || r.isCorruptRejected) {
            hasCorrupt = true;
          }
        }
      }
    } else if (_mockSyncProgress != null) {
      total = _mockSyncProgress!.totalChunks;
      verified = _mockSyncProgress!.verifiedChunks;
      hasCorrupt = _mockSyncProgress!.corruptChunks > 0;
      hasAcceptedOnly = _mockSyncProgress!.uploadedChunks > 0 && verified < total;
    }

    // 3. Règle de sûreté légale : Legal Hold bloque toute purge
    if (simulateLegalHold) {
      return LocalPurgeEligibility(
        sessionId: sessionId,
        tenantId: effectiveTenant,
        meetingId: 'mtg-$sessionId',
        isEligible: false,
        reason: PurgeRefusalReason.activeLegalHold,
        totalChunks: total,
        verifiedChunks: verified,
        hasActiveLegalHold: true,
        signature: 'unsigned-hold-active',
        evaluatedAt: DateTime.now().toUtc(),
      );
    }

    // 4. Évaluation stricte de complétude et intégrité
    if (hasCorrupt) {
      return LocalPurgeEligibility(
        sessionId: sessionId,
        tenantId: effectiveTenant,
        meetingId: 'mtg-$sessionId',
        isEligible: false,
        reason: PurgeRefusalReason.corruptChecksumMismatch,
        totalChunks: total,
        verifiedChunks: verified,
        hasActiveLegalHold: false,
        signature: '',
        evaluatedAt: DateTime.now().toUtc(),
      );
    }

    if (hasAcceptedOnly) {
      return LocalPurgeEligibility(
        sessionId: sessionId,
        tenantId: effectiveTenant,
        meetingId: 'mtg-$sessionId',
        isEligible: false,
        reason: PurgeRefusalReason.acceptedOnlyNotDurable,
        totalChunks: total,
        verifiedChunks: verified,
        hasActiveLegalHold: false,
        signature: '',
        evaluatedAt: DateTime.now().toUtc(),
      );
    }

    if (total == 0 || verified < total) {
      return LocalPurgeEligibility(
        sessionId: sessionId,
        tenantId: effectiveTenant,
        meetingId: 'mtg-$sessionId',
        isEligible: false,
        reason: PurgeRefusalReason.partialUpload,
        totalChunks: total,
        verifiedChunks: verified,
        hasActiveLegalHold: false,
        signature: '',
        evaluatedAt: DateTime.now().toUtc(),
      );
    }

    // 5. Éligibilité accordée : tous les chunks sont certifiés VERIFIED_DURABLE
    return LocalPurgeEligibility(
      sessionId: sessionId,
      tenantId: effectiveTenant,
      meetingId: 'mtg-$sessionId',
      isEligible: true,
      reason: PurgeRefusalReason.eligible,
      totalChunks: total,
      verifiedChunks: verified,
      hasActiveLegalHold: false,
      signature: 'sig-srv-cert-${sessionId.hashCode.toRadixString(16)}-${DateTime.now().millisecondsSinceEpoch}',
      evaluatedAt: DateTime.now().toUtc(),
    );
  }

  @override
  Future<LocalPurgeResult> executeVerifiedLocalPurge(ExecuteLocalPurgeCommand command) async {
    // 1. Validation de la commande et du jeton
    command.validate();

    final activeOrg = await getActiveOrganization();
    if (activeOrg != null && command.tenantId != activeOrg.id) {
      throw const LocalPurgeTenantMismatchException();
    }

    if (command.eligibilityToken.hasActiveLegalHold) {
      throw const LocalPurgeLegalHoldException();
    }

    if (!command.eligibilityToken.isEligible || !command.eligibilityToken.isSignatureValid) {
      throw LocalPurgeRefusalException(
        command.eligibilityToken.reason,
        'Purge refusée : jeton non éligible (${command.eligibilityToken.reason.label})',
      );
    }

    // 2. Exécution de la purge physique locale des fichiers vérifiés
    int purgedCount = 0;
    int purgedBytes = 0;
    final keys = <String>[];

    if (manifestDb != null) {
      final records = await manifestDb!.getChunkRecordsForSession(command.sessionId);
      for (final r in records) {
        if (r.canPurgeLocalFile && r.chunk.localFilePath?.isNotEmpty == true) {
          purgedBytes += r.chunk.byteLength;
          if (r.receipt is VerifiedDurableReceipt) {
            keys.add((r.receipt as VerifiedDurableReceipt).storageKey);
          }
        }
      }
      purgedCount = await manifestDb!.purgeVerifiedChunksForSession(command.sessionId);
    } else {
      purgedCount = await purgeVerifiedChunks(command.sessionId);
      purgedBytes = purgedCount * 1250;
      keys.add('s3://reunitool-media/${command.tenantId}/${command.sessionId}/chunk_0.m4a');
    }

    // 3. Enregistrement immuable dans l'audit de rétention
    final audit = LocalPurgeAuditRecord(
      id: 'audit-purge-${DateTime.now().millisecondsSinceEpoch}',
      sessionId: command.sessionId,
      tenantId: command.tenantId,
      actorId: command.actorId,
      purgedChunksCount: purgedCount,
      purgedBytes: purgedBytes,
      purgedAt: DateTime.now().toUtc(),
      serverReceiptStorageKeys: keys,
    );
    _purgeAudits.add(audit);

    return LocalPurgeResult(
      sessionId: command.sessionId,
      tenantId: command.tenantId,
      purgedChunksCount: purgedCount,
      retainedChunksCount: 0,
      purgedBytes: purgedBytes,
      purgedAt: audit.purgedAt,
      auditEntryId: audit.id,
      isFullyPurged: true,
    );
  }

  @override
  Future<List<LocalPurgeAuditRecord>> getPurgeAudits(String sessionId) async {
    return List.unmodifiable(_purgeAudits.where((a) => a.sessionId == sessionId));
  }

  // Ticket 4.6 : Assisted markers (SCR-M03)
  @override
  Future<AssistedMarker> addAssistedMarker(CreateMarkerCommand command) async {
    // 1. Validation stricte de la commande sans champ invalide
    command.validate();

    // 2. Contrôle du feature flag
    if (!_featureFlags.isAssistedMarkersEnabled) {
      throw const FeatureFlagDisabledException('assisted_markers');
    }

    // 3. Contrôle de sécurité Tenant
    final active = _captureEngine?.activeSession;
    if (active != null && active.tenantId != command.tenantId) {
      throw UnauthorizedTenantException(
        'Accès non autorisé : le tenant "${command.tenantId}" ne correspond pas au tenant de la session en cours ("${active.tenantId}").',
      );
    }
    if (_sessionsById.containsKey(command.sessionId)) {
      final session = _sessionsById[command.sessionId];
      if (session != null && session.tenantId != command.tenantId) {
        throw UnauthorizedTenantException(
          'Accès non autorisé : le tenant "${command.tenantId}" ne correspond pas à la session ("${session.tenantId}").',
        );
      }
    }
    const knownTenants = {'org-001', 'org-002'};
    if (!knownTenants.contains(command.tenantId)) {
      throw UnauthorizedTenantException(
        'Accès non autorisé : tenant inconnu "${command.tenantId}".',
      );
    }

    // 4. Idempotence : dédoublonnage strict par idempotency_key
    if (manifestDb != null) {
      final existing = await manifestDb!.getMarkerByIdempotencyKey(command.idempotencyKey);
      if (existing != null) {
        return existing;
      }
    } else {
      final existing = _inMemoryMarkers.where((m) => m.idempotencyKey == command.idempotencyKey).firstOrNull;
      if (existing != null) {
        return existing;
      }
    }

    // 5. Création de l'entité marqueur
    final now = DateTime.now().toUtc();
    final marker = AssistedMarker(
      id: 'marker_${now.millisecondsSinceEpoch}_${command.type.toContractString().toLowerCase()}',
      sessionId: command.sessionId,
      meetingId: command.meetingId,
      tenantId: command.tenantId,
      type: command.type,
      timestampMs: command.timestampMs,
      createdAtUtc: now,
      idempotencyKey: command.idempotencyKey,
      label: command.label,
      speakerId: command.speakerId ?? (command.type == MarkerType.speaker ? MarkerSpeakerConstants.unknownSpeakerId : null),
      speakerName: command.speakerName ?? (command.type == MarkerType.speaker ? MarkerSpeakerConstants.unknownSpeakerName : null),
      agendaItemId: command.agendaItemId,
      agendaItemTitle: command.agendaItemTitle,
      actionTitle: command.actionTitle,
      actionAssignee: command.actionAssignee,
      noteText: command.noteText,
      metadata: command.metadata,
      syncStatus: 'PENDING',
    );

    // 6. Persistance locale avec isolation absolue
    try {
      if (manifestDb != null) {
        return await manifestDb!.insertMarker(marker);
      } else {
        final existingIndex = _inMemoryMarkers.indexWhere((m) => m.idempotencyKey == command.idempotencyKey);
        if (existingIndex != -1) {
          return _inMemoryMarkers[existingIndex];
        }
        _inMemoryMarkers.add(marker);
        return marker;
      }
    } catch (_) {
      // Règle d'or : L'enregistrement audio reste totalement indemne
      rethrow;
    }
  }

  @override
  Future<List<AssistedMarker>> getAssistedMarkers(String sessionId) async {
    if (manifestDb != null) {
      return await manifestDb!.getMarkersForSession(sessionId);
    }
    return _inMemoryMarkers.where((m) => m.sessionId == sessionId).toList();
  }

  @override
  Future<MarkerSyncResult> syncAssistedMarkers(String sessionId, {String? tenantId}) async {
    final effectiveTenantId = tenantId ?? _captureEngine?.activeSession?.tenantId ?? _sessionsById[sessionId]?.tenantId ?? 'org-001';
    final List<AssistedMarker> pending;

    if (manifestDb != null) {
      pending = await manifestDb!.getPendingMarkersForSession(sessionId);
    } else {
      pending = _inMemoryMarkers.where((m) => m.sessionId == sessionId && m.syncStatus == 'PENDING').toList();
    }

    if (pending.isEmpty) {
      final allMarkers = await getAssistedMarkers(sessionId);
      return MarkerSyncResult(
        sessionId: sessionId,
        totalMarkers: allMarkers.length,
        syncedMarkers: allMarkers.where((m) => m.syncStatus == 'SYNCED').length,
        pendingMarkers: 0,
        isSuccess: true,
        syncedAtUtc: DateTime.now().toUtc(),
      );
    }

    final backend = mediaSyncBackend ?? FakeMediaSyncBackend();
    final result = await backend.syncMarkers(
      tenantId: effectiveTenantId,
      sessionId: sessionId,
      markers: pending,
    );

    if (result.isSuccess) {
      if (manifestDb != null) {
        for (final m in pending) {
          await manifestDb!.updateMarkerSyncStatus(m.id, 'SYNCED');
        }
      } else {
        for (int i = 0; i < _inMemoryMarkers.length; i++) {
          if (_inMemoryMarkers[i].sessionId == sessionId) {
            _inMemoryMarkers[i] = _inMemoryMarkers[i].copyWith(syncStatus: 'SYNCED');
          }
        }
      }
    }

    return result;
  }

  @override
  Future<void> dispose() async {
    await _mockInterruptionController.close();
    await _mockSyncProgressController.close();
    await _unreadNotificationsController.close();
    if (_syncEngine != null) {
      await _syncEngine!.dispose();
    }
    if (_captureEngine != null) {
      await _captureEngine!.dispose();
    }
    if (manifestDb != null) {
      await manifestDb!.close();
    }
    _featureFlags.dispose();
    _deviceHealthService.dispose();
  }
}

