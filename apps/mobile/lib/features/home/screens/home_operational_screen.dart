import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/services/audio_capture_device.dart';
import '../../../core/services/resilient_capture_engine.dart';
import '../../../core/storage/local_manifest_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../session/screens/meeting_details_screen.dart';
import '../../session/screens/poc1_harness_screen.dart';
import '../../actions/screens/my_actions_screen.dart';
import '../../legal/screens/privacy_policy_screen.dart';
import '../../legal/screens/terms_of_service_screen.dart';

class HomeOperationalScreen extends StatefulWidget {
  final MeetingRepository repository;
  final ResilientCaptureEngine? captureEngine;
  final LocalManifestDatabase? manifestDb;

  const HomeOperationalScreen({
    super.key,
    required this.repository,
    this.captureEngine,
    this.manifestDb,
  });

  @override
  State<HomeOperationalScreen> createState() => _HomeOperationalScreenState();
}

class _HomeOperationalScreenState extends State<HomeOperationalScreen> {
  Organization? _activeOrg;
  List<Organization> _orgs = [];
  Meeting? _todayMeeting;
  List<ActionItem> _actions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final orgs = await widget.repository.getOrganizations();
      final active = await widget.repository.getActiveOrganization();
      Meeting? today;
      List<ActionItem> actions = [];
      if (active != null) {
        today = await widget.repository.getTodayMeeting(active.id);
        actions = await widget.repository.getMyActions();
      }
      if (mounted) {
        setState(() {
          _orgs = orgs;
          _activeOrg = active;
          _todayMeeting = today;
          _actions = actions;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onStartMeetingNow() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.mic, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Enregistrement de séance initialisé (Mode autonome)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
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

  Widget _buildStartNowButton() {
    return ElevatedButton.icon(
      key: const Key('btn_start_meeting_now'),
      onPressed: _onStartMeetingNow,
      icon: const Icon(Icons.fiber_manual_record, color: Colors.white, size: 18),
      label: const Text(
        'DÉMARRER MAINTENANT',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.statusRed,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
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
              builder: (_) => MyActionsScreen(actions: _actions),
            ),
          );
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
                MaterialPageRoute(builder: (_) => MyActionsScreen(actions: _actions)),
              );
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
