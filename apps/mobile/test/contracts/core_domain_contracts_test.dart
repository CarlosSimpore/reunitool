import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/contracts/meeting_contract.dart';

void main() {
  group('Core domain contracts', () {
    final fixturesDir = Directory('../../packages/contracts/fixtures/golden');

    Map<String, dynamic> loadFixture(String filename) =>
        jsonDecode(File('${fixturesDir.path}/$filename').readAsStringSync())
            as Map<String, dynamic>;

    test(
      'Meeting aggregate round-trips with one session and multiple sources',
      () {
        final fixture = loadFixture('meeting_aggregate_v1.json');
        final aggregate = MeetingAggregateContract.fromJson(fixture);

        expect(aggregate.contractVersion, 1);
        expect(
          aggregate.meeting.tenantId,
          '01937e5a-8a5e-7a11-8f4a-45d97a8d0001',
        );
        expect(aggregate.sessions, hasLength(1));
        expect(aggregate.sessions.single.captureSources, hasLength(2));
        expect(aggregate.toJson(), fixture);
      },
    );

    test('Meeting aggregate rejects incomplete capture source contracts', () {
      final fixture = loadFixture('meeting_aggregate_v1.json');
      final session =
          (fixture['sessions'] as List<dynamic>).single as Map<String, dynamic>;
      final source =
          (session['captureSources'] as List<dynamic>).first
              as Map<String, dynamic>;
      source.remove('isMock');

      expect(
        () => MeetingAggregateContract.fromJson(fixture),
        throwsFormatException,
      );
    });

    test(
      'Meeting aggregate rejects null required fields instead of defaulting',
      () {
        final nullSessionNumber = loadFixture('meeting_aggregate_v1.json');
        final session =
            (nullSessionNumber['sessions'] as List<dynamic>).single
                as Map<String, dynamic>;
        session['sessionNumber'] = null;
        expect(
          () => MeetingAggregateContract.fromJson(nullSessionNumber),
          throwsFormatException,
        );

        final nullSources = loadFixture('meeting_aggregate_v1.json');
        final sessionWithNullSources =
            (nullSources['sessions'] as List<dynamic>).single
                as Map<String, dynamic>;
        sessionWithNullSources['captureSources'] = null;
        expect(
          () => MeetingAggregateContract.fromJson(nullSources),
          throwsFormatException,
        );

        final nullSourceFlag = loadFixture('meeting_aggregate_v1.json');
        final sourceSession =
            (nullSourceFlag['sessions'] as List<dynamic>).single
                as Map<String, dynamic>;
        ((sourceSession['captureSources'] as List<dynamic>).first
                as Map<String, dynamic>)['isPrimary'] =
            null;
        expect(
          () => MeetingAggregateContract.fromJson(nullSourceFlag),
          throwsFormatException,
        );
      },
    );

    test(
      'v1 response decoders ignore additive fields and default optional updatedAt',
      () {
        final fixture = loadFixture('meeting_aggregate_v1.json');
        fixture['futureAggregateField'] = 'future';
        (fixture['organization'] as Map<String, dynamic>)['futureField'] =
            'future';
        (fixture['meeting'] as Map<String, dynamic>)['futureField'] = 'future';
        final session =
            (fixture['sessions'] as List<dynamic>).single
                as Map<String, dynamic>;
        session['futureField'] = 'future';
        session.remove('updatedAt');
        ((session['captureSources'] as List<dynamic>).first
                as Map<String, dynamic>)['futureField'] =
            'future';

        final aggregate = MeetingAggregateContract.fromJson(fixture);
        expect(
          aggregate.sessions.single.updatedAt,
          aggregate.sessions.single.createdAt,
        );
        expect(aggregate.toJson().containsKey('futureAggregateField'), isFalse);
        expect(
          aggregate.organization.toJson().containsKey('futureField'),
          isFalse,
        );
        expect(aggregate.meeting.toJson().containsKey('futureField'), isFalse);
        expect(
          aggregate.sessions.single.toJson().containsKey('futureField'),
          isFalse,
        );
        expect(
          aggregate.sessions.single.captureSources.first.toJson().containsKey(
            'futureField',
          ),
          isFalse,
        );
      },
    );

    test('Create Meeting body does not carry tenant authority', () {
      final fixture = loadFixture('create_meeting_request_v1.json');
      final request = CreateMeetingRequestContract.fromJson(fixture);

      expect(request.toJson(), fixture);
      expect(request.toJson().containsKey('tenantId'), isFalse);
      expect(
        () => CreateMeetingRequestContract.fromJson({
          ...fixture,
          'tenantId': 'attacker',
        }),
        throwsArgumentError,
      );
      expect(
        () => CreateMeetingRequestContract.fromJson({
          'title': '   ',
          'scheduledAt': '2026-09-28T09:00:00.000Z',
        }),
        throwsFormatException,
      );
      expect(
        () => CreateMeetingRequestContract.fromJson({
          'title': 'Board',
          'scheduledAt': '2026-09-28',
        }),
        throwsFormatException,
      );
      for (final scheduledAt in [
        '2026-02-30T09:00:00.000Z',
        '2026-09-28T24:00:00.000Z',
        '2026-09-28T09:00:00.000+24:00',
      ]) {
        expect(
          () => CreateMeetingRequestContract.fromJson({
            'title': 'Board',
            'scheduledAt': scheduledAt,
          }),
          throwsFormatException,
        );
      }
    });

    test(
      'Start Meeting Session body keeps auth and idempotency outside the payload',
      () {
        final fixture = loadFixture('start_meeting_session_request_v1.json');
        final request = StartMeetingSessionRequestContract.fromJson(fixture);

        expect(request.toJson(), fixture);
        expect(request.toJson().containsKey('tenantId'), isFalse);
        expect(request.toJson().containsKey('idempotencyKey'), isFalse);
        expect(
          () => StartMeetingSessionRequestContract.fromJson({
            ...fixture,
            'tenantId': 'attacker',
          }),
          throwsArgumentError,
        );
        expect(request.toJson().containsKey('meetingId'), isFalse);
        expect(
          () => StartMeetingSessionRequestContract.fromJson({
            'startedAt': '2026-09-28',
          }),
          throwsFormatException,
        );
        for (final field in ['sourceType', 'clientSessionId', 'startedAt']) {
          expect(
            () => StartMeetingSessionRequestContract.fromJson({
              ...fixture,
              field: null,
            }),
            throwsFormatException,
          );
        }
        expect(
          () => StartMeetingSessionRequestContract.fromJson({
            ...fixture,
            'idempotencyKey': 'body-key',
          }),
          throwsArgumentError,
        );
      },
    );

    test('tenant context and Problem Details round-trip', () {
      final context = TenantContextContract.fromJson(
        loadFixture('authenticated_tenant_context_v1.json'),
      );
      expect(context.capabilities, contains(MeetingCapability.meetingCreate));
      expect(
        context.toJson(),
        loadFixture('authenticated_tenant_context_v1.json'),
      );

      final problem = ProblemDetailsContract.fromJson(
        loadFixture('meeting_conflict_problem_v1.json'),
      );
      expect(problem.status, 409);
      expect(problem.code, 'MEETING_VERSION_CONFLICT');
      expect(problem.toJson(), loadFixture('meeting_conflict_problem_v1.json'));
    });

    test('UUIDv7 idempotency header rejects legacy arbitrary keys', () {
      expect(
        IdempotencyKeyContract.parse(
          '01937e5a-8a5e-7a11-8f4a-45d97a8d0001',
        ).value,
        '01937e5a-8a5e-7a11-8f4a-45d97a8d0001',
      );
      expect(
        () => IdempotencyKeyContract.parse('idem-not-a-uuid'),
        throwsFormatException,
      );
      expect(
        () => IdempotencyKeyContract.parse(
          '550e8400-e29b-41d4-a716-446655440000',
        ),
        throwsFormatException,
      );
    });
  });
}
