import '../models/models.dart';

abstract class MeetingRepository {
  Future<List<Organization>> getOrganizations();
  Future<Organization?> getActiveOrganization();
  Future<List<Meeting>> getMeetings(String organizationId);
  Future<Meeting?> getTodayMeeting(String organizationId);
  Future<List<ActionItem>> getMyActions();

  // Ticket 3.2: Start Meeting Now & Session Tracer Client Path
  Future<MeetingSession> startMeetingNow(StartMeetingCommand command);
  Future<MeetingSession?> getActiveSession(String meetingId);
  Future<MeetingSession> concludeSession(String sessionId);
}
