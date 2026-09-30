import 'dart:async';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/services/audio_capture_device.dart';
import '../../../core/services/device_health_service.dart';
import '../../../core/services/resilient_capture_engine.dart';
import '../../../core/storage/local_manifest_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../session/screens/meeting_details_screen.dart';
import '../../session/screens/poc1_harness_screen.dart';
import '../../session/widgets/assisted_marker_drawer.dart';
import '../../actions/screens/my_actions_screen.dart';
import '../../notifications/screens/inbox_screen.dart';
import '../../legal/screens/privacy_policy_screen.dart';
import '../../legal/screens/terms_of_service_screen.dart';

class HomeOperationalScreen extends StatefulWidget {
  final MeetingRepository repository;
  final ResilientCaptureEngine? captureEngine;
  final LocalManifestDatabase? manifestDb;
  final DeviceHealthService? deviceHealthService;

  const HomeOperationalScreen({
    super.key,
    required this.repository,
    this.captureEngine,
    this.manifestDb,
    this.deviceHealthService,
  });

  @override
  State<HomeOperationalScreen> createState() => _HomeOperationalScreenState();
}

class _HomeOperationalScreenState extends State<HomeOperationalScreen> {
  Organization? _activeOrg;
  List<Organization> _orgs = [];
  Meeting? _todayMeeting;
  MeetingSession? _activeSession;
  List<ActionItem> _actions = [];
  bool _isLoading = true;
  String? _currentSessionIdempotencyKey;
  bool _isStartingCapture = false;

  // Ticket 4.2: Background & interruption gaps tracking
  StreamSubscription<bool>? _interruptionSub;
  List<TimelineGap> _sessionGaps = [];
  bool _isInterrupted = false;
  GapReason? _currentInterruptionReason;

  // Ticket 4.3: Crash Recovery & Operational Emergency Banner
  ActiveCaptureSession? _crashedSession;

  // Ticket 4.4: Resumable chunk sync tracking
  StreamSubscription<SessionSyncProgress>? _syncProgressSub;
  SessionSyncProgress? _syncProgress;
  bool _isSyncing = false;
  String? _lastConcludedSessionId;

  // Ticket 4.5: Low storage & battery safeguard states
  DeviceHealthService get _effectiveDeviceHealthService =>
      widget.deviceHealthService ?? widget.repository.deviceHealthService;
  StreamSubscription<DeviceHealthSnapshot>? _healthSnapshotSub;
  StreamSubscription<HardwareSafeguardStatus>? _safeguardStatusSub;
  DeviceHealthSnapshot? _healthSnapshot;
  HardwareSafeguardStatus _safeguardStatus = HardwareSafeguardStatus.nominal;

  // Ticket 14.2: In-App Inbox & unread counter tracking
  int _unreadNotificationsCount = 0;
  StreamSubscription<int>? _unreadNotificationsSub;

  @override
  void initState() {
    super.initState();
    _subscribeToInterruptionEvents();
    _subscribeToSyncEvents();
    _subscribeToSafeguardEvents();
    _subscribeToNotificationEvents();
    _loadData();
  }

  void _subscribeToNotificationEvents() {
    _unreadNotificationsSub = widget.repository.onUnreadNotificationsCountChanged?.listen((count) {
      if (mounted) {
        setState(() {
          _unreadNotificationsCount = count;
        });
      }
    });
  }

  void _subscribeToInterruptionEvents() {
    _interruptionSub = widget.repository.onInterruptionChanged?.listen((isInterrupted) {
      _loadGapsAndInterruptionState();
    });
  }

  void _subscribeToSyncEvents() {
    _syncProgressSub = widget.repository.onSyncProgressChanged?.listen((progress) {
      if (mounted) {
        setState(() {
          _syncProgress = progress;
        });
      }
    });
  }

  void _subscribeToSafeguardEvents() {
    _healthSnapshot = _effectiveDeviceHealthService.currentSnapshot;
    _safeguardStatus = _effectiveDeviceHealthService.currentSafeguardStatus;
    _healthSnapshotSub = _effectiveDeviceHealthService.onHealthChanged.listen((snapshot) {
      if (mounted) {
        setState(() {
          _healthSnapshot = snapshot;
        });
      }
    });
    _safeguardStatusSub = _effectiveDeviceHealthService.onSafeguardStatusChanged.listen((status) {
      if (mounted) {
        setState(() {
          _safeguardStatus = status;
        });
      }
    });
  }

  @override
  void dispose() {
    _interruptionSub?.cancel();
    _syncProgressSub?.cancel();
    _healthSnapshotSub?.cancel();
    _safeguardStatusSub?.cancel();
    _unreadNotificationsSub?.cancel();
    super.dispose();
  }

  Future<void> _loadGapsAndInterruptionState() async {
    if (_activeSession != null) {
      try {
        final gaps = await widget.repository.getSessionGaps(_activeSession!.id);
        if (mounted) {
          setState(() {
            _sessionGaps = gaps;
            _isInterrupted = widget.repository.isCaptureInterrupted;
            _currentInterruptionReason = widget.repository.currentInterruptionReason;
          });
        }
      } catch (_) {}
    } else {
      if (mounted) {
        setState(() {
          _sessionGaps = [];
          _isInterrupted = false;
          _currentInterruptionReason = null;
        });
      }
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final orgs = await widget.repository.getOrganizations();
      final active = await widget.repository.getActiveOrganization();
      Meeting? today;
      MeetingSession? activeSession;
      List<ActionItem> actions = [];
      List<TimelineGap> gaps = [];
      ActiveCaptureSession? crashedSession;
      int unreadCount = 0;

      // Détection Ticket 4.3 au lancement : session orpheline post-crash
      try {
        crashedSession = await widget.repository.checkPendingCrashRecovery();
      } catch (_) {}

      if (active != null) {
        today = await widget.repository.getTodayMeeting(active.id);
        if (today != null) {
          activeSession = await widget.repository.getActiveSession(today.id);
          if (activeSession != null) {
            gaps = await widget.repository.getSessionGaps(activeSession.id);
            try {
              _syncProgress = await widget.repository.getSessionSyncProgress(activeSession.id);
            } catch (_) {}
          }
        }
        actions = await widget.repository.getMyActions();
        try {
          unreadCount = await widget.repository.getUnreadNotificationsCount(tenantId: active.id);
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _orgs = orgs;
          _activeOrg = active;
          _todayMeeting = today;
          _activeSession = activeSession;
          _actions = actions;
          _sessionGaps = gaps;
          _crashedSession = crashedSession;
          _unreadNotificationsCount = unreadCount;
          _isInterrupted = widget.repository.isCaptureInterrupted;
          _currentInterruptionReason = widget.repository.currentInterruptionReason;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _onCrashResumeRecording() async {
    if (_crashedSession == null) return;
    try {
      final result = await widget.repository.recoverAndResumeSession(_crashedSession!.sessionId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Session restaurée (${result.sessionId}) : coupure d\'incident archivée (${result.crashGap?.durationMs ?? 0}ms). Enregistrement repris.',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la reprise post-incident : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  Future<void> _onCrashConcludeSession() async {
    if (_crashedSession == null) return;
    try {
      final result = await widget.repository.recoverAndConcludeSession(_crashedSession!.sessionId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Session post-incident finalisée (${result.sessionId}). Manifeste consolidé et résidus purgés.',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la finalisation post-incident : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  Future<void> _onStartMeetingNow() async {
    if (_isStartingCapture) return;

    if (_todayMeeting == null || _activeOrg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Aucune séance planifiée disponible pour initialiser une session.'),
          backgroundColor: AppTheme.textSecondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      );
      return;
    }

    // Conservation de la clé d'idempotence pour les réessais / multi-clics
    _currentSessionIdempotencyKey ??= 'idem-${_todayMeeting!.id}-${DateTime.now().millisecondsSinceEpoch}';

    // Ticket 4.5: Vérification pré-vol de sécurité matérielle
    if (_safeguardStatus == HardwareSafeguardStatus.blocked) {
      final issuesSummary = _healthSnapshot?.activeIssues.isNotEmpty == true
          ? _healthSnapshot!.activeIssues.join(' ; ')
          : 'Capacité de stockage ou batterie sous le seuil critique';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.block, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Démarrage refusé : sécurité matérielle critique ($issuesSummary).',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.statusRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      );
      return;
    }

    setState(() => _isStartingCapture = true);

    try {
      final command = StartMeetingCommand(
        meetingId: _todayMeeting!.id,
        tenantId: _activeOrg!.id,
        idempotencyKey: _currentSessionIdempotencyKey!,
        sourceType: CaptureSourceType.mobileMic,
      );

      final session = await widget.repository.startMeetingNow(command);
      final updatedMeeting = await widget.repository.getTodayMeeting(_activeOrg!.id);

      if (mounted) {
        setState(() {
          _activeSession = session;
          if (updatedMeeting != null) {
            _todayMeeting = updatedMeeting;
          }
        });
        await _loadGapsAndInterruptionState();
        if (!mounted) return;

        final isRealCapture = session.captureSources.any(
          (s) => s.metadata['offlineFirst'] == true || s.metadata['observedPersistence'] == true,
        );

        final feedbackMessage = isRealCapture
            ? 'Enregistrement de séance initialisé (Captation locale active • Persistance observée) [${session.id}]'
            : 'Enregistrement de séance initialisé (Mode traceur client - Sans enregistrement réel) [${session.id}]';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    feedbackMessage,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } on DeviceHealthBlockedException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.block, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.message,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } on UnsupportedDeviceException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.phonelink_erase, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Démarrage refusé (Appareil non supporté) : ${e.message}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } on MicrophonePermissionDeniedException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.mic_off, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.message,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } on AudioRecorderUnavailableException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e.message,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur lors du démarrage : $e',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isStartingCapture = false);
      }
    }
  }

  Future<void> _onConcludeSession() async {
    if (_activeSession == null || _activeOrg == null) return;
    try {
      final concluded = await widget.repository.concludeSession(_activeSession!.id);
      final updatedMeeting = await widget.repository.getTodayMeeting(_activeOrg!.id);
      SessionSyncProgress? finalProgress;
      try {
        finalProgress = await widget.repository.getSessionSyncProgress(concluded.id);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _lastConcludedSessionId = concluded.id;
          _syncProgress = finalProgress;
          _activeSession = null;
          _currentSessionIdempotencyKey = null;
          _sessionGaps = [];
          _isInterrupted = false;
          _currentInterruptionReason = null;
          if (updatedMeeting != null) {
            _todayMeeting = updatedMeeting;
          }
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Séance clôturée avec succès (${concluded.id}).',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la clôture : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  Future<void> _onResumeAfterInterruption() async {
    try {
      final gap = await widget.repository.resumeAfterInterruption();
      await _loadGapsAndInterruptionState();
      if (mounted && gap != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Captation reprise avec succès. Coupure archivée (${gap.durationMs}ms - ${_getReasonLabel(gap.reason)}).',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la reprise : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  Future<void> _onSimulateInterruption(GapReason reason) async {
    try {
      await widget.repository.simulateInterruption(reason);
      await _loadGapsAndInterruptionState();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Interruption simulée déclenchée : ${_getReasonLabel(reason)}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.statusAmber,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur simulation : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  String _getReasonLabel(GapReason? reason) {
    switch (reason) {
      case GapReason.callIncoming:
        return 'Appel entrant (CALL_INCOMING)';
      case GapReason.audioFocusLoss:
        return 'Perte focus audio (AUDIO_FOCUS_LOSS)';
      case GapReason.screenLockOemSleep:
        return 'Veille OEM / Verrouillage (SCREEN_LOCK_OEM_SLEEP)';
      case GapReason.permissionRevoked:
        return 'Permission révoquée (PERMISSION_REVOKED)';
      case GapReason.priorityAlarm:
        return 'Alarme prioritaire (PRIORITY_ALARM)';
      case GapReason.appCrashRecovery:
        return 'Reprise sur incident (APP_CRASH_RECOVERY)';
      case GapReason.networkOffline:
        return 'Hors-ligne (NETWORK_OFFLINE)';
      case GapReason.osInterruption:
      default:
        return 'Interruption système (OS_INTERRUPTION)';
    }
  }

  Future<void> _onSyncSessionChunks() async {
    final targetSessionId = _activeSession?.id ?? _lastConcludedSessionId;
    if (targetSessionId == null) return;
    setState(() => _isSyncing = true);
    try {
      final manifest = await widget.repository.syncSessionChunks(targetSessionId);
      final progress = await widget.repository.getSessionSyncProgress(targetSessionId);
      if (mounted) {
        setState(() {
          _syncProgress = progress;
          _isSyncing = false;
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Synchronisation achevée : ${progress.verifiedChunks}/${progress.totalChunks} segment(s) vérifié(s) durablement (${manifest.overallSyncState.toContractString()}).',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSyncing = false);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de synchronisation : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  Future<void> _onPurgeVerifiedChunks() async {
    final targetSessionId = _activeSession?.id ?? _lastConcludedSessionId;
    if (targetSessionId == null) return;
    try {
      final eligibility = await widget.repository.evaluateLocalPurgeEligibility(
        targetSessionId,
        tenantId: _activeOrg?.id,
      );

      if (!eligibility.isEligible) {
        if (mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Purge refusée : ${eligibility.reason.label}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              backgroundColor: AppTheme.statusAmber,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          );
        }
        return;
      }

      final cmd = ExecuteLocalPurgeCommand(
        sessionId: targetSessionId,
        tenantId: _activeOrg?.id ?? 'org-001',
        actorId: 'usr-operator',
        eligibilityToken: eligibility,
      );
      final result = await widget.repository.executeVerifiedLocalPurge(cmd);
      final progress = await widget.repository.getSessionSyncProgress(targetSessionId);
      if (mounted) {
        setState(() {
          _syncProgress = progress;
        });
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.purgedChunksCount} segment(s) vérifié(s) purgé(s) localement en toute sécurité.',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            backgroundColor: AppTheme.primaryNavy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la purge : $e'),
            backgroundColor: AppTheme.statusRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.shield_outlined, color: AppTheme.primaryNavy, size: 20),
            const SizedBox(width: 8),
            const Text(
              'REUNITOOL FIELD',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const Spacer(),
            if (_activeOrg != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.borderNeutral),
                ),
                child: Text(
                  _activeOrg!.code,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryNavy,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('btn_notification_bell'),
            tooltip: 'Boîte de Réception ($_unreadNotificationsCount non lue(s))',
            icon: Badge(
              isLabelVisible: _unreadNotificationsCount > 0,
              label: Text(
                '$_unreadNotificationsCount',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
              backgroundColor: AppTheme.statusRed,
              child: const Icon(Icons.notifications_outlined, color: AppTheme.primaryNavy, size: 22),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => InboxScreen(
                    repository: widget.repository,
                    tenantId: _activeOrg?.id,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      drawer: _buildAppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Badge Persistance Locale Observée (Rectangulaire, sobre)
                    _buildPersistenceBadge(),
                    const SizedBox(height: 16),

                    // Carte Reprise d'Urgence après incident système (Ticket 4.3)
                    if (_crashedSession != null) ...[
                      _buildCrashRecoveryCard(_crashedSession!),
                      const SizedBox(height: 16),
                    ],



                    // Carte Synchronisation Résiliente des Chunks (Ticket 4.4)
                    if (_activeSession != null || _lastConcludedSessionId != null || (_syncProgress != null && _syncProgress!.totalChunks > 0)) ...[
                      _buildResumableChunkSyncCard(),
                      const SizedBox(height: 16),
                    ],

                    // Contexte Organisation
                    _buildTenantContextCard(),
                    const SizedBox(height: 20),

                    // Section Séance du jour
                    const Text(
                      'SÉANCE STATUTAIRE DU JOUR',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_todayMeeting != null)
                      _buildTodayMeetingCard(_todayMeeting!)
                    else
                      _buildEmptyMeetingCard(),

                    const SizedBox(height: 20),

                    // Bouton Action Primaire: DÉMARRER MAINTENANT (Rectangulaire, non-pilule)
                    _buildStartNowButton(),

                    const SizedBox(height: 16),

                    // Carte Santé Matérielle et Garde-fous (Ticket 4.5)
                    _buildDeviceHealthSafeguardCard(),

                    const SizedBox(height: 16),

                    // Actions Secondaires: Mes Engagements (SCR-M04)
                    _buildSecondaryActions(),

                    const SizedBox(height: 24),

                    // Pied de page légal et gouvernance
                    _buildLegalFooter(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPersistenceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.statusGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.35)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline, color: AppTheme.statusGreen, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Persistance locale garantie',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.statusGreen,
                  ),
                ),
                Text(
                  'Capture autonome active • Données chiffrées au repos',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_outline, size: 16, color: AppTheme.statusGreen),
        ],
      ),
    );
  }

  Widget _buildCrashRecoveryCard(ActiveCaptureSession crashed) {
    return Card(
      key: const Key('card_crash_recovery_emergency'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AppTheme.statusAmber, width: 1.5),
      ),
      color: AppTheme.statusAmber.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.statusAmber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.warning_amber_rounded, color: AppTheme.statusAmber, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INCIDENT SYSTÈME DÉTECTÉ • SESSION NON CONCLUE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Session orpheline : ${crashed.sessionId}',
                        style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'L\'application a redémarré après une coupure brutale du processus. Le manifeste SQLite garantit la préservation des segments scellés intègres avec leur signature SHA-256.',
              style: TextStyle(fontSize: 11, color: AppTheme.textSecondary, height: 1.3),
            ),
            const SizedBox(height: 6),
            const Text(
              'Zéro durée factice : un intervalle de coupure (APP_CRASH_RECOVERY) sera scellé jusqu\'à la reprise effective.',
              style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('btn_crash_resume_recording'),
                    onPressed: _onCrashResumeRecording,
                    icon: const Icon(Icons.play_arrow, size: 16, color: Colors.white),
                    label: const Text(
                      'REPRENDRE',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryNavy,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('btn_crash_conclude_session'),
                    onPressed: _onCrashConcludeSession,
                    icon: const Icon(Icons.check_circle_outline, size: 16, color: AppTheme.statusRed),
                    label: const Text(
                      'FINALISER',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.statusRed),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.statusRed),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumableChunkSyncCard() {
    final progress = _syncProgress;
    final totalChunks = progress?.totalChunks ?? 0;
    final verifiedChunks = progress?.verifiedChunks ?? 0;
    final uploadedBytes = progress?.uploadedBytes ?? 0;
    final totalBytes = progress?.totalBytes ?? 0;
    final progressRatio = progress?.progressRatio ?? 0.0;
    final syncState = progress?.overallSyncState ?? SyncState.recordingLocal;

    Color stateColor;
    IconData stateIcon;
    String stateLabel;

    switch (syncState) {
      case SyncState.syncedDurable:
        stateColor = AppTheme.statusGreen;
        stateIcon = Icons.cloud_done_outlined;
        stateLabel = 'SYNCHRONISÉ (DURABLE) • REÇU CERTIFIÉ';
        break;
      case SyncState.uploading:
        stateColor = AppTheme.accentBlue;
        stateIcon = Icons.cloud_upload_outlined;
        stateLabel = 'TÉLÉVERSEMENT EN COURS (PAR BLOCS)';
        break;
      case SyncState.failedRetryable:
        stateColor = AppTheme.statusAmber;
        stateIcon = Icons.sync_problem_outlined;
        stateLabel = 'RUPTURE RÉSEAU • REPRISE DISPONIBLE';
        break;
      case SyncState.corruptRejected:
        stateColor = AppTheme.statusRed;
        stateIcon = Icons.error_outline;
        stateLabel = 'SEGMENT CORROMPU REJETÉ (SHA-256)';
        break;
      case SyncState.syncPending:
      case SyncState.recordingLocal:
        stateColor = AppTheme.secondarySlate;
        stateIcon = Icons.cloud_queue_outlined;
        stateLabel = 'EN ATTENTE DE SYNCHRONISATION';
        break;
    }

    return Card(
      key: const Key('card_chunk_sync_operational'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: stateColor.withValues(alpha: 0.35), width: 1.2),
      ),
      color: stateColor.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: stateColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(stateIcon, color: stateColor, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        stateLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: stateColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Synchronisation résiliente (Ticket 4.4) • Sûreté locale & SHA-256',
                        style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Jauge de progression
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                key: const Key('gauge_chunk_sync_progress'),
                value: totalChunks > 0 ? progressRatio : 0.0,
                minHeight: 6,
                backgroundColor: AppTheme.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(
                  syncState == SyncState.syncedDurable ? AppTheme.statusGreen : AppTheme.accentBlue,
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Métriques réelles observées
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$verifiedChunks/$totalChunks segment(s) vérifié(s) (${(progressRatio * 100).toInt()}%)',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                ),
                Text(
                  '$uploadedBytes / $totalBytes octets',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Actions opérationnelles (non-pilule, sobre)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('btn_trigger_chunk_sync'),
                    onPressed: _isSyncing ? null : _onSyncSessionChunks,
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync, size: 16),
                    label: Text(
                      _isSyncing ? 'SYNCHRONISATION...' : 'SYNCHRONISER',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ),
                if (verifiedChunks > 0) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('btn_purge_verified_chunks'),
                      onPressed: _onPurgeVerifiedChunks,
                      icon: const Icon(Icons.cleaning_services_outlined, size: 16, color: AppTheme.secondarySlate),
                      label: const Text(
                        'PURGER SÉCURISÉ',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.secondarySlate),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTenantContextCard() {
    if (_activeOrg == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Aucune organisation sélectionnée',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.surfaceSubtle,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppTheme.borderNeutral),
              ),
              child: const Icon(Icons.apartment_rounded, color: AppTheme.primaryNavy, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _activeOrg!.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'Identifiant Tenant : ${_activeOrg!.id}',
                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            PopupMenuButton<Organization>(
              icon: const Icon(Icons.swap_vert_rounded, size: 20, color: AppTheme.textSecondary),
              tooltip: 'Changer d\'organisation',
              onSelected: (org) {
                setState(() => _activeOrg = org);
                _loadData();
              },
              itemBuilder: (context) {
                return _orgs.map((org) {
                  return PopupMenuItem(
                    value: org,
                    child: Text(org.name, style: const TextStyle(fontSize: 13)),
                  );
                }).toList();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayMeetingCard(Meeting meeting) {
    final isSessionActive = _activeSession != null && _activeSession!.isActive;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isSessionActive)
                  if (_isInterrupted)
                    Container(
                      key: const Key('badge_session_interrupted'),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.statusAmber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppTheme.statusAmber.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.pause_circle_outline, color: AppTheme.statusAmber, size: 10),
                          SizedBox(width: 6),
                          Text(
                            'INTERRUPTION DÉTECTÉE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.statusAmber,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      key: const Key('badge_session_active'),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.statusGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.35)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fiber_manual_record, color: AppTheme.statusGreen, size: 10),
                          SizedBox(width: 6),
                          Text(
                            'SÉANCE EN COURS',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.statusGreen,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.statusAmber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppTheme.statusAmber.withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'EN PRÉPARATION',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.statusAmber,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                const Spacer(),
                Text(
                  '${meeting.attendeesCount} participants inscrits',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              meeting.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 15, color: AppTheme.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meeting.location,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
            if (isSessionActive) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.borderNeutral),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isInterrupted ? Icons.pause_circle_outline : Icons.radio_button_checked,
                          size: 16,
                          color: _isInterrupted ? AppTheme.statusAmber : AppTheme.statusGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isInterrupted
                                ? 'STATUT OFFICIEL : EN PAUSE / INTERRUPTION (${_activeSession!.id})'
                                : 'STATUT OFFICIEL : SÉANCE ACTIVE (${_activeSession!.id})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _isInterrupted ? AppTheme.statusAmber : AppTheme.primaryNavy,
                            ),
                          ),
                        ),
                        if (!_isInterrupted)
                          PopupMenuButton<GapReason>(
                            key: const Key('btn_simulate_interruption_menu'),
                            tooltip: 'Simuler une coupure système',
                            icon: const Icon(Icons.flash_on_outlined, size: 16, color: AppTheme.textSecondary),
                            onSelected: _onSimulateInterruption,
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: GapReason.callIncoming,
                                child: Text('Appel téléphonique entrant', style: TextStyle(fontSize: 12)),
                              ),
                              PopupMenuItem(
                                value: GapReason.audioFocusLoss,
                                child: Text('Perte de focus audio', style: TextStyle(fontSize: 12)),
                              ),
                              PopupMenuItem(
                                value: GapReason.screenLockOemSleep,
                                child: Text('Verrouillage écran / Veille OEM', style: TextStyle(fontSize: 12)),
                              ),
                              PopupMenuItem(
                                value: GapReason.permissionRevoked,
                                child: Text('Révocation permission micro', style: TextStyle(fontSize: 12)),
                              ),
                              PopupMenuItem(
                                value: GapReason.priorityAlarm,
                                child: Text('Alarme prioritaire', style: TextStyle(fontSize: 12)),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Source de captation : ${_activeSession!.captureSources.isNotEmpty ? _activeSession!.captureSources.first.adapterDescriptor : "Adaptateur Traceur Client"}',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Clé d\'idempotence : ${_activeSession!.idempotencyKey}',
                      style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: AppTheme.textMuted),
                    ),
                    if (_isInterrupted) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('box_interruption_details'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.statusAmber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.statusAmber.withValues(alpha: 0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.pause_circle_filled, size: 16, color: AppTheme.statusAmber),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'CAUSE OBSERVÉE : ${_getReasonLabel(_currentInterruptionReason)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Compteur de gaps enregistrés : ${_sessionGaps.length} coupure(s) archivée(s) au manifest local.',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Continuité factice exclue : segment scellé avec SHA-256 avant la coupure.',
                              style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppTheme.textMuted),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              key: const Key('btn_resume_after_interruption'),
                              onPressed: _onResumeAfterInterruption,
                              icon: const Icon(Icons.play_arrow, size: 16, color: AppTheme.primaryNavy),
                              label: const Text(
                                'REPRENDRE LA CAPTATION DE LA SÉANCE',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryNavy),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                side: const BorderSide(color: AppTheme.primaryNavy),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_sessionGaps.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        key: const Key('box_timeline_gaps_count'),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.borderNeutral),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timeline_rounded, size: 14, color: AppTheme.textSecondary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Timeline vérifiée : ${_sessionGaps.length} interruption(s) archivée(s) sans continuité factice',
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_activeSession!.captureSources.isNotEmpty &&
                        _activeSession!.captureSources.first.metadata['offlineFirst'] == true) ...[
                      const SizedBox(height: 6),
                      Container(
                        key: const Key('badge_offline_capture_active'),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.statusGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.3)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.lock_clock_outlined, size: 14, color: AppTheme.statusGreen),
                            SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Captation locale active • Découpage séquentiel (~60s) • Manifest scellé SHA-256 (Ticket 4.1)',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppTheme.statusGreen),
                                  ),
                                  Text(
                                    'Persistance observée au manifeste local SQLite (1er segment actif)',
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w500, color: AppTheme.statusGreen),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 4),
                      const Text(
                        'Note de conformité : Mode traceur client actif sans allégation d\'enregistrement matériel réel (Ticket 3.2)',
                        style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppTheme.textMuted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MeetingDetailsScreen(meeting: meeting),
                    ),
                  );
                },
                icon: const Icon(Icons.list_alt_rounded, size: 16),
                label: const Text('Consulter l\'Ordre du Jour & Documents', style: TextStyle(fontSize: 13)),
              ),
            ),
            if (isSessionActive && _todayMeeting != null && _activeOrg != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('btn_home_assisted_console'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryNavy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                      ),
                      builder: (ctx) => SafeArea(
                        child: Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(ctx).viewInsets.bottom,
                          ),
                          child: AssistedMarkerDrawer(
                            sessionId: _activeSession!.id,
                            meetingId: _todayMeeting!.id,
                            tenantId: _activeOrg!.id,
                            repository: widget.repository,
                            getCurrentTimestampMs: () =>
                                (widget.captureEngine ?? widget.repository.captureEngine)?.currentSessionElapsedMs ?? 0,
                            agendaPoints: _todayMeeting!.agendaPoints,
                            participants: const [
                              'Jean Dupont (Président)',
                              'Mariam Ouedraogo (Secrétaire)',
                              'Paul Martin (Commissaire aux comptes)',
                            ],
                            isRecording: !_isInterrupted,
                            isInterrupted: _isInterrupted,
                          ),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.tune_outlined, size: 16),
                  label: const Text(
                    'CONSOLE ASSISTED (SCR-M03) : MARQUAGE EN SÉANCE',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyMeetingCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: const [
            Icon(Icons.event_note_outlined, size: 36, color: AppTheme.textMuted),
            SizedBox(height: 8),
            Text(
              'Aucune séance planifiée pour aujourd\'hui',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            SizedBox(height: 4),
            Text(
              'Vous pouvez initier un enregistrement express autonome ci-dessous.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceHealthSafeguardCard() {
    final snapshot = _healthSnapshot ?? _effectiveDeviceHealthService.currentSnapshot;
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

    final storageColor = snapshot.isStorageCritical
        ? AppTheme.statusRed
        : (snapshot.isStorageWarning ? AppTheme.statusAmber : AppTheme.statusGreen);

    final isBatteryAlert = snapshot.isBatteryCritical || snapshot.isBatteryWarning;
    final batteryColor = snapshot.isBatteryCritical
        ? AppTheme.statusRed
        : (snapshot.isBatteryWarning ? AppTheme.statusAmber : AppTheme.statusGreen);

    return Card(
      key: const Key('card_device_health_safeguard'),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: statusColor.withValues(alpha: 0.35), width: 1.2),
      ),
      color: statusColor.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec statut du garde-fou
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SANTÉ MATÉRIELLE & CAPACITÉS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Surveillance continue • Sûreté batterie & stockage',
                        style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  key: const Key('badge_safeguard_status'),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Jauge Stockage
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.storage_outlined, size: 14, color: storageColor),
                    const SizedBox(width: 6),
                    const Text(
                      'Stockage libre :',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                Text(
                  snapshot.freeStorageMb < 1024
                      ? '${snapshot.freeStorageMb.toStringAsFixed(1)} Mo libres (< 1 Go)'
                      : '${snapshot.freeStorageGb.toStringAsFixed(1)} Go libres / ${snapshot.totalStorageGb.toStringAsFixed(1)} Go',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: storageColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                key: const Key('gauge_device_storage'),
                value: snapshot.freeStorageBytes <= 0
                    ? 0.0
                    : (snapshot.freeStorageBytes / (snapshot.totalStorageBytes > 0 ? snapshot.totalStorageBytes : 1)).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppTheme.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(storageColor),
              ),
            ),
            const SizedBox(height: 12),

            // Jauge Batterie
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      snapshot.isCharging
                          ? Icons.battery_charging_full
                          : (isBatteryAlert ? Icons.battery_alert : Icons.battery_std),
                      size: 14,
                      color: batteryColor,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Niveau batterie :',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
                Text(
                  '${snapshot.batteryPercentage}% ${snapshot.isCharging ? "(Sur secteur • En charge)" : "(Sur batterie)"}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: batteryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                key: const Key('gauge_device_battery'),
                value: snapshot.batteryLevel.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: AppTheme.surfaceSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
              ),
            ),

            // Bannières d'alerte contextuelles
            if (status == HardwareSafeguardStatus.blocked) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('banner_safeguard_blocked'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.statusRed.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusRed.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.gpp_bad_outlined, size: 16, color: AppTheme.statusRed),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'SÉCURITÉ MATÉRIELLE CRITIQUE : ENREGISTREMENT BLOQUÉ',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: AppTheme.statusRed,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...snapshot.activeIssues.map(
                      (issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 2.0),
                        child: Text(
                          '• $issue',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary, height: 1.2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Règle stricte : démarrage interdit sous 150 Mo ou ≤ 5% batterie (sans chargeur).',
                      style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ] else if (status == HardwareSafeguardStatus.warning) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('banner_safeguard_warning'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.statusAmber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusAmber.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 16, color: AppTheme.statusAmber),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'AVERTISSEMENT : CAPACITÉS MATÉRIELLES FAIBLES',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: AppTheme.statusAmber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...snapshot.activeIssues.map(
                      (issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 2.0),
                        child: Text(
                          '• $issue',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textPrimary, height: 1.2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Seuil d\'alerte : < 500 Mo ou ≤ 15% batterie (sans chargeur). Pensez à brancher l\'appareil.',
                      style: TextStyle(fontSize: 10, fontStyle: FontStyle.italic, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
            ] else if (status == HardwareSafeguardStatus.recovered) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('banner_safeguard_recovered'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.statusGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.5)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 16, color: AppTheme.statusGreen),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'CONDITIONS NOMINALES RÉTABLIES : Les ressources matérielles sont à nouveau suffisantes pour enregistrer.',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.statusGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStartNowButton() {
    final isSessionActive = _activeSession != null && _activeSession!.isActive;
    final isBlocked = _safeguardStatus == HardwareSafeguardStatus.blocked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          key: const Key('btn_start_meeting_now'),
          onPressed: (isBlocked || _isStartingCapture)
              ? null
              : (_isInterrupted ? _onResumeAfterInterruption : _onStartMeetingNow),
          icon: _isStartingCapture
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Icon(
                  isBlocked
                      ? Icons.block
                      : (isSessionActive
                          ? (_isInterrupted ? Icons.play_arrow : Icons.sync)
                          : Icons.fiber_manual_record),
                  color: isBlocked ? AppTheme.textMuted : Colors.white,
                  size: 18,
                ),
          label: Text(
            _isStartingCapture
                ? 'INITIALISATION DE LA CAPTATION...'
                : (isBlocked
                    ? (isSessionActive ? 'REPRISE BLOQUÉE (RESSOURCES CRITIQUES)' : 'DÉMARRAGE BLOQUÉ (SÉCURITÉ MATÉRIELLE)')
                    : (isSessionActive
                        ? (_isInterrupted ? 'REPRENDRE APRÈS INTERRUPTION' : 'REPRENDRE LA SÉANCE EN COURS')
                        : 'DÉMARRER MAINTENANT')),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: isBlocked ? AppTheme.textMuted : Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: isSessionActive
                ? (_isInterrupted ? const Color(0xFFD97706) : AppTheme.primaryNavy)
                : AppTheme.statusRed,
            disabledBackgroundColor: AppTheme.surfaceSubtle,
            disabledForegroundColor: AppTheme.textMuted,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
        ),
        if (isBlocked) ...[
          const SizedBox(height: 6),
          Container(
            key: const Key('text_start_blocked_reason'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.statusRed.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppTheme.statusRed.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: AppTheme.statusRed),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Démarrage impossible : batterie critique (≤ 5%) ou stockage critique (< 150 Mo). Libérez de l\'espace ou branchez le chargeur.',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.statusRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (isSessionActive && !isBlocked) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('btn_conclude_session'),
            onPressed: _onConcludeSession,
            icon: const Icon(Icons.stop_circle_outlined, size: 18, color: AppTheme.statusRed),
            label: const Text(
              'CLÔTURER LA SÉANCE EN COURS',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.statusRed,
              ),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: AppTheme.statusRed),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSecondaryActions() {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppTheme.borderNeutral),
          ),
          child: const Icon(Icons.assignment_outlined, color: AppTheme.primaryNavy, size: 18),
        ),
        title: const Text(
          'Mes Engagements (SCR-M04)',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        subtitle: Text(
          '${_actions.length} action(s) sous votre responsabilité',
          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MyActionsScreen(
                actions: _actions,
                repository: widget.repository,
                tenantId: _activeOrg?.id,
              ),
            ),
          ).then((_) => _loadData());
        },
      ),
    );
  }

  Widget _buildLegalFooter() {
    return Column(
      children: [
        const Divider(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                );
              },
              child: const Text(
                'Politique de Confidentialité',
                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
            ),
            const Text('•', style: TextStyle(color: AppTheme.textMuted)),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TermsOfServiceScreen()),
                );
              },
              child: const Text(
                'Conditions d\'Utilisation (CGU)',
                style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
        const Text(
          'Reunitool v1.0.0 • Environnement de Gouvernance Sécurisé',
          style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
        ),
      ],
    );
  }

  Widget _buildAppDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppTheme.primaryNavy),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: const [
                Icon(Icons.shield_outlined, color: Colors.white, size: 30),
                SizedBox(height: 10),
                Text(
                  'REUNITOOL FIELD',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Gouvernance & Séances Officielles',
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined, size: 20),
            title: const Text('Accueil Opérationnel', style: TextStyle(fontSize: 13)),
            onTap: () => Navigator.of(context).pop(),
          ),
          ListTile(
            leading: const Icon(Icons.assignment_outlined, size: 20),
            title: const Text('Mes Engagements (SCR-M04)', style: TextStyle(fontSize: 13)),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MyActionsScreen(
                    actions: _actions,
                    repository: widget.repository,
                    tenantId: _activeOrg?.id,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          ListTile(
            key: const Key('drawer_item_inbox'),
            leading: const Icon(Icons.inbox_outlined, size: 20),
            title: Row(
              children: [
                const Text('Boîte de Réception', style: TextStyle(fontSize: 13)),
                if (_unreadNotificationsCount > 0) ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.statusRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$_unreadNotificationsCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => InboxScreen(
                    repository: widget.repository,
                    tenantId: _activeOrg?.id,
                  ),
                ),
              ).then((_) => _loadData());
            },
          ),
          ListTile(
            leading: const Icon(Icons.mic_none_outlined, size: 20),
            title: const Text('POC-1 : Capture Résiliente (Spike 15.1)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            onTap: () async {
              final nav = Navigator.of(context);
              nav.pop();
              final db = widget.manifestDb ?? LocalManifestDatabase();
              if (!db.isOpen) {
                await db.init();
              }
              final engine = widget.captureEngine ?? ResilientCaptureEngine(
                device: RealAudioCaptureDevice(),
                manifestDb: db,
                baseStorageDirectory: (await getApplicationDocumentsDirectory()).path,
              );
              if (mounted) {
                nav.push(
                  MaterialPageRoute(
                    builder: (_) => POC1CaptureHarnessScreen(
                      engine: engine,
                      manifestDb: db,
                    ),
                  ),
                );
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, size: 20),
            title: const Text('Politique de Confidentialité', style: TextStyle(fontSize: 13)),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.gavel_outlined, size: 20),
            title: const Text('Conditions d\'Utilisation (CGU)', style: TextStyle(fontSize: 13)),
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TermsOfServiceScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}
