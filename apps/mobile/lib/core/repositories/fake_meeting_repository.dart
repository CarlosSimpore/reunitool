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

  @override
  Future<List<Organization>> getOrganizations() async {
    // Immediate offline-first resolution (no network required)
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
    return [
      Meeting(
        id: 'mtg-101',
        organizationId: organizationId,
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
        organizationId: organizationId,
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
    ];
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
}
