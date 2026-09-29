import '../models/models.dart';
import 'meeting_repository.dart';

class FakeMeetingRepository implements MeetingRepository {
  final bool simulateEmpty;

  FakeMeetingRepository({this.simulateEmpty = false});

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
  Future<List<ActionItem>> getMyActions() async {
    if (simulateEmpty) return [];
    return [
      ActionItem(
        id: 'act-001',
        title: 'Finaliser la synthèse du procès-verbal de séance',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().add(const Duration(days: 1)),
        priority: ActionPriority.high,
        status: ActionStatus.inProgress,
      ),
      ActionItem(
        id: 'act-002',
        title: 'Vérifier la conformité des mandats et quorum',
        assigneeName: 'Steve Kader',
        dueDate: DateTime.now().add(const Duration(days: 3)),
        priority: ActionPriority.medium,
        status: ActionStatus.pending,
      ),
    ];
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

    // 4. Idempotence exacte : même clé d'idempotence = même résultat garanti sans duplication
    if (_idempotencyIndex.containsKey(command.idempotencyKey)) {
      final existingSessionId = _idempotencyIndex[command.idempotencyKey]!;
      return _sessionsById[existingSessionId]!;
    }

    // 5. Reprise de session active : si une session est déjà active sur cette réunion, on la reprend
    if (_activeSessionByMeetingId.containsKey(command.meetingId)) {
      final activeSessionId = _activeSessionByMeetingId[command.meetingId]!;
      final activeSession = _sessionsById[activeSessionId];
      if (activeSession != null && activeSession.status == MeetingSessionStatus.active) {
        // Enregistrer la nouvelle clé d'idempotence pointant vers cette même session
        _idempotencyIndex[command.idempotencyKey] = activeSession.id;
        return activeSession;
      }
    }

    // 6. Création d'une nouvelle MeetingSession tracer sur adaptateur Mock
    _sessionSequence++;
    final sessionId = command.clientSessionId ?? 'sess-tracer-$_sessionSequence';
    final now = command.startedAt ?? DateTime.now().toUtc();

    final captureSource = CaptureSource(
      id: 'src-tracer-$_sessionSequence',
      sessionId: sessionId,
      type: command.sourceType,
      name: 'Microphone Mobile (Tracer Client Mock)',
      isPrimary: true,
      isMock: true,
      adapterDescriptor: 'Adaptateur Traceur Client (Mock/Fake - Sans captation physique)',
      metadata: const {
        'simulated': true,
        'claimRealRecording': false,
        'channelCount': 1,
        'sampleRateHz': 16000,
      },
    );

    final existingSessionCount = _sessionsById.values
        .where((s) => s.meetingId == command.meetingId)
        .length;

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

    // Enregistrement atomique
    _sessionsById[sessionId] = session;
    _idempotencyIndex[command.idempotencyKey] = sessionId;
    _activeSessionByMeetingId[command.meetingId] = sessionId;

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
    if (sessionId == null) return null;
    final session = _sessionsById[sessionId];
    if (session != null && session.status == MeetingSessionStatus.active) {
      return session;
    }
    return null;
  }

  @override
  Future<MeetingSession> concludeSession(String sessionId) async {
    final session = _sessionsById[sessionId];
    if (session == null) {
      throw ArgumentError('Session introuvable: $sessionId');
    }

    final now = DateTime.now().toUtc();
    final concluded = session.copyWith(
      status: MeetingSessionStatus.concluded,
      endedAt: now,
      updatedAt: now,
    );

    _sessionsById[sessionId] = concluded;
    if (_activeSessionByMeetingId[session.meetingId] == sessionId) {
      _activeSessionByMeetingId.remove(session.meetingId);
    }

    // Mettre à jour la réunion si plus aucune session active
    final orgMeetings = _meetingsByOrg[session.tenantId] ?? [];
    final meetingIndex = orgMeetings.indexWhere((m) => m.id == session.meetingId);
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
}
