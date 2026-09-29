import 'package:flutter/material.dart';
import '../../../core/models/models.dart';
import '../../../core/repositories/meeting_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../session/screens/meeting_details_screen.dart';
import '../../actions/screens/my_actions_screen.dart';

class HomeOperationalScreen extends StatefulWidget {
  final MeetingRepository repository;

  const HomeOperationalScreen({
    super.key,
    required this.repository,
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
            Icon(Icons.mic, color: Colors.white),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Démarrage express de séance (POC-1 / Ticket 3.2)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.accentIndigo,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.shield_outlined, color: AppTheme.accentIndigo, size: 24),
            const SizedBox(width: 8),
            const Text('REUNITOOL FIELD'),
            const Spacer(),
            if (_activeOrg != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.2)),
                ),
                child: Text(
                  _activeOrg!.code,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ),
          ],
        ),
      ),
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
                    // Badge Persistance Locale Observée
                    _buildPersistenceBadge(),
                    const SizedBox(height: 16),

                    // Contexte Organisation
                    _buildTenantContextCard(),
                    const SizedBox(height: 20),

                    // Section Séance du jour
                    Text(
                      'SÉANCE DU JOUR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_todayMeeting != null)
                      _buildTodayMeetingCard(_todayMeeting!)
                    else
                      _buildEmptyMeetingCard(),

                    const SizedBox(height: 24),

                    // Bouton Action Primaire: DÉMARRER MAINTENANT
                    _buildStartNowButton(),

                    const SizedBox(height: 20),

                    // Actions Secondaires: Mes Actions & Navigation
                    _buildSecondaryActions(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPersistenceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.statusGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.statusGreen.withValues(alpha: 0.3)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_rounded, color: AppTheme.statusGreen, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Persistance locale garantie',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.statusGreen,
                  ),
                ),
                Text(
                  'Prêt pour capture autonome sans dépendance réseau',
                  style: TextStyle(fontSize: 11, color: Colors.black87),
                ),
              ],
            ),
          ),
          Icon(Icons.cloud_off, size: 18, color: AppTheme.statusGreen),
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
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1),
              child: const Icon(Icons.business_rounded, color: AppTheme.primaryBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _activeOrg!.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Identifiant Tenant: ${_activeOrg!.id}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            PopupMenuButton<Organization>(
              icon: const Icon(Icons.swap_horiz_rounded),
              tooltip: 'Changer d\'organisation',
              onSelected: (org) {
                setState(() => _activeOrg = org);
                _loadData();
              },
              itemBuilder: (context) {
                return _orgs.map((org) {
                  return PopupMenuItem(
                    value: org,
                    child: Text(org.name),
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.statusAmber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'EN PRÉPARATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.statusAmber,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${meeting.attendeesCount} participants',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              meeting.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meeting.location,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MeetingDetailsScreen(meeting: meeting),
                  ),
                );
              },
              icon: const Icon(Icons.format_list_bulleted_rounded, size: 18),
              label: const Text('Ouvrir la séance & Ordre du jour'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryBlue,
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Icon(Icons.event_busy_rounded, size: 40, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            const Text(
              'Aucune séance planifiée pour aujourd\'hui',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Vous pouvez tout de même démarrer un enregistrement express ci-dessous.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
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
      icon: const Icon(Icons.radio_button_checked_rounded, color: Colors.white, size: 24),
      label: const Text(
        'DÉMARRER MAINTENANT',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFDC2626), // Rouge enregistrement officiel
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 2,
      ),
    );
  }

  Widget _buildSecondaryActions() {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.accentIndigo.withValues(alpha: 0.1),
              child: const Icon(Icons.assignment_turned_in_outlined, color: AppTheme.accentIndigo),
            ),
            title: const Text(
              'Mes Engagements (My Actions)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${_actions.length} action(s) sous votre responsabilité',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MyActionsScreen(actions: _actions),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
