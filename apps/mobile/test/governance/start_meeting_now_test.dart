import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/main.dart';

void main() {
  group('Ticket 3.2 - Start Meeting Now (Session Tracer Client Path sur Fakes)', () {
    late FakeMeetingRepository repository;

    setUp(() {
      repository = FakeMeetingRepository();
    });

    group('Unit & Contract Validation', () {
      test('StartMeetingCommand validates required non-empty fields', () {
        expect(
          () => const StartMeetingCommand(
            meetingId: '',
            tenantId: 'org-001',
            idempotencyKey: 'idem-1',
          ).validate(),
          throwsArgumentError,
        );

        expect(
          () => const StartMeetingCommand(
            meetingId: 'mtg-101',
            tenantId: '  ',
            idempotencyKey: 'idem-1',
          ).validate(),
          throwsArgumentError,
        );

        expect(
          () => const StartMeetingCommand(
            meetingId: 'mtg-101',
            tenantId: 'org-001',
            idempotencyKey: '',
          ).validate(),
          throwsArgumentError,
        );
      });

      test('MeetingSession and CaptureSource serialize and deserialize cleanly', () {
        final now = DateTime.utc(2026, 9, 29, 10, 0, 0);
        final session = MeetingSession(
          id: 'sess-test-001',
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          sessionNumber: 1,
          status: MeetingSessionStatus.active,
          startedAt: now,
          captureSources: [
            const CaptureSource(
              id: 'src-test-001',
              sessionId: 'sess-test-001',
              type: CaptureSourceType.mobileMic,
              name: 'Microphone Mobile (Tracer Mock)',
              isPrimary: true,
              isMock: true,
              adapterDescriptor: 'Adaptateur Traceur Client (Mock/Fake - Sans captation physique)',
              metadata: {
                'claimRealRecording': false,
                'simulated': true,
              },
            ),
          ],
          idempotencyKey: 'idem-test-001',
          createdAt: now,
          updatedAt: now,
        );

        final json = session.toJson();
        final deserialized = MeetingSession.fromJson(json);

        expect(deserialized.id, equals(session.id));
        expect(deserialized.meetingId, equals(session.meetingId));
        expect(deserialized.status, equals(MeetingSessionStatus.active));
        expect(deserialized.isActive, isTrue);
        expect(deserialized.captureSources.length, equals(1));

        final src = deserialized.captureSources.first;
        expect(src.isMock, isTrue);
        expect(src.adapterDescriptor, contains('Sans captation physique'));
        expect(src.metadata['claimRealRecording'], isFalse);
      });
    });

    group('Idempotency & Security Guards', () {
      test('Idempotency: duplicate commands return identical session without duplicate state', () async {
        const command1 = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-key-duplicate-check',
          sourceType: CaptureSourceType.mobileMic,
        );

        final session1 = await repository.startMeetingNow(command1);
        final session2 = await repository.startMeetingNow(command1);

        expect(session1.id, equals(session2.id));
        expect(session1.startedAt, equals(session2.startedAt));
        expect(session1.idempotencyKey, equals(session2.idempotencyKey));
        expect(session2.captureSources.first.isMock, isTrue);
      });

      test('Resumption: calling start on existing active meeting resumes same active session', () async {
        const command1 = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-first-call',
        );
        final session1 = await repository.startMeetingNow(command1);

        const command2 = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-retry-different-key',
        );
        final session2 = await repository.startMeetingNow(command2);

        expect(session2.id, equals(session1.id));
        expect(session2.status, equals(MeetingSessionStatus.active));
      });

      test('Security: unauthorized tenant fails without partial state mutation', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-unauthorized-999',
          idempotencyKey: 'idem-security-check',
        );

        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<ArgumentError>()),
        );

        final activeSession = await repository.getActiveSession('mtg-101');
        expect(activeSession, isNull);
      });

      test('Edge: invalid meetingId fails without partial state mutation', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-non-existent',
          tenantId: 'org-001',
          idempotencyKey: 'idem-invalid-mtg',
        );

        expect(
          () => repository.startMeetingNow(command),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('Lifecycle: concludeSession concludes active session and updates meeting status', () async {
        const command = StartMeetingCommand(
          meetingId: 'mtg-101',
          tenantId: 'org-001',
          idempotencyKey: 'idem-lifecycle',
        );
        final active = await repository.startMeetingNow(command);
        expect(active.status, equals(MeetingSessionStatus.active));

        final concluded = await repository.concludeSession(active.id);
        expect(concluded.status, equals(MeetingSessionStatus.concluded));
        expect(concluded.endedAt, isNotNull);

        final currentActive = await repository.getActiveSession('mtg-101');
        expect(currentActive, isNull);
      });
    });

    group('Widget Tests (SCR-M01 UI Journey)', () {
      testWidgets('SCR-M01: starts meeting now, switches to SÉANCE EN COURS, and displays official tracer status', (WidgetTester tester) async {
        final repo = FakeMeetingRepository();

        await tester.pumpWidget(ReunitoolMobileApp(repository: repo));
        await tester.pumpAndSettle();

        // 1. État initial : en préparation
        expect(find.text('EN PRÉPARATION'), findsOneWidget);
        expect(find.byKey(const Key('btn_start_meeting_now')), findsOneWidget);
        expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);
        expect(find.text('SÉANCE EN COURS'), findsNothing);

        // 2. Déclenchement de Start Meeting Now
        await tester.tap(find.byKey(const Key('btn_start_meeting_now')));
        await tester.pumpAndSettle();

        // 3. Basculement d'interface vers SÉANCE EN COURS
        expect(find.text('SÉANCE EN COURS'), findsOneWidget);
        expect(find.text('EN PRÉPARATION'), findsNothing);

        // 4. Suivi du statut officiel et de la source mock (sans allégation d'enregistrement réel)
        expect(find.textContaining('STATUT OFFICIEL : SÉANCE ACTIVE'), findsOneWidget);
        expect(find.textContaining('Mode traceur client actif sans allégation d\'enregistrement matériel réel'), findsOneWidget);

        // 5. Bouton mis à jour en REPRENDRE LA SÉANCE EN COURS + présence du bouton de clôture
        expect(find.text('REPRENDRE LA SÉANCE EN COURS'), findsOneWidget);
        expect(find.byKey(const Key('btn_conclude_session')), findsOneWidget);
        expect(find.text('CLÔTURER LA SÉANCE EN COURS'), findsOneWidget);

        // 6. Test de reprise idempotente via l'UI
        final resumeBtnFinder = find.byKey(const Key('btn_start_meeting_now'));
        await tester.ensureVisible(resumeBtnFinder);
        await tester.tap(resumeBtnFinder);
        await tester.pumpAndSettle();

        // L'interface reste en SÉANCE EN COURS sans dupliquer la session
        expect(find.text('SÉANCE EN COURS'), findsOneWidget);

        // 7. Clôture de la séance
        final concludeBtnFinder = find.byKey(const Key('btn_conclude_session'));
        await tester.ensureVisible(concludeBtnFinder);
        await tester.tap(concludeBtnFinder);
        await tester.pumpAndSettle();

        // L'état de session active est réinitialisé et le bouton revient à l'état initial
        expect(find.text('SÉANCE EN COURS'), findsNothing);
        expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);
        expect(find.byKey(const Key('btn_conclude_session')), findsNothing);
      });
    });
  });
}
