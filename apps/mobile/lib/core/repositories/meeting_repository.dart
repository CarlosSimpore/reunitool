import '../models/models.dart';

abstract class MeetingRepository {
  Future<List<Organization>> getOrganizations();
  Future<Organization?> getActiveOrganization();
  Future<List<Meeting>> getMeetings(String organizationId);
  Future<Meeting?> getTodayMeeting(String organizationId);
  Future<List<ActionItem>> getMyActions();
}
