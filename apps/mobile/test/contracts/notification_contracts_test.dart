import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/contracts/contracts.dart';

void main() {
  group('Ticket 14.1: NotificationIntent & InboxNotificationItem Shared Contracts (Epic 14)', () {
    final fixturesDir = Directory('../../packages/contracts/fixtures/golden');

    String loadFixture(String filename) {
      final file = File('${fixturesDir.path}/$filename');
      if (!file.existsSync()) {
        throw StateError('Fixture file not found at: ${file.path}');
      }
      return file.readAsStringSync();
    }

    test('AC 1 & Contract: NotificationIntent deserializes from golden fixture and preserves roundtrip', () {
      final json = jsonDecode(loadFixture('notification_intent_action_assigned.json')) as Map<String, dynamic>;
      final intent = NotificationIntent.fromJson(json);

      expect(intent.id, 'notif-intent-001');
      expect(intent.tenantId, 'org-001');
      expect(intent.eventType, NotificationEventType.actionAssigned);
      expect(intent.recipientId, 'usr-042');
      expect(intent.recipientEmail, 'patrick.mensah@reunitool.gouv');
      expect(intent.recipientName, 'Patrick Mensah');
      expect(intent.meetingId, 'meet-2026-09-28-codir');
      expect(intent.meetingTitle, 'CODIR du 28/09/2026');
      expect(intent.entityId, 'act-001');
      expect(intent.title, 'Nouvelle action assignée');
      expect(intent.body, contains('Finaliser le plan média'));
      expect(intent.deepLink, 'reunitool://app/actions/act-001');
      expect(intent.channels, containsAll([NotificationChannel.inApp, NotificationChannel.push, NotificationChannel.email]));
      expect(intent.priority, 'HIGH');
      expect(intent.status, NotificationDeliveryStatus.delivered);
      expect(intent.createdAt, DateTime.parse('2026-09-28T16:30:05.000Z'));
      expect(intent.processedAt, DateTime.parse('2026-09-28T16:30:06.000Z'));
      expect(intent.isConfidentialityCompliant, isTrue);

      // Roundtrip check
      final serialized = intent.toJson();
      expect(serialized['id'], 'notif-intent-001');
      expect(serialized['tenantId'], 'org-001');
      expect(serialized['eventType'], 'ACTION_ASSIGNED');
      expect(serialized['status'], 'DELIVERED');
      expect(serialized['deepLink'], 'reunitool://app/actions/act-001');
    });

    test('AC 1 & Contract: NotificationIntent PUBLISHED fixture deserializes and roundtrips', () {
      final json = jsonDecode(loadFixture('notification_intent_published.json')) as Map<String, dynamic>;
      final intent = NotificationIntent.fromJson(json);

      expect(intent.id, 'notif-intent-002');
      expect(intent.eventType, NotificationEventType.published);
      expect(intent.title, 'Procès-verbal officiel publié');
      expect(intent.deepLink, 'reunitool://app/meetings/meet-2026-09-28-codir');
      expect(intent.channels, [NotificationChannel.inApp, NotificationChannel.email]);
      expect(intent.isConfidentialityCompliant, isTrue);

      final serialized = intent.toJson();
      expect(serialized['eventType'], 'PUBLISHED');
      expect(serialized['channels'], ['IN_APP', 'EMAIL']);
    });

    test('AC 1 & Contract: InboxNotificationItem deserializes from golden fixture and preserves roundtrip', () {
      final json = jsonDecode(loadFixture('inbox_notification_item.json')) as Map<String, dynamic>;
      final item = InboxNotificationItem.fromJson(json);

      expect(item.id, 'inbox-notif-001');
      expect(item.tenantId, 'org-001');
      expect(item.recipientId, 'usr-042');
      expect(item.eventType, NotificationEventType.actionAssigned);
      expect(item.title, 'Nouvelle action assignée');
      expect(item.meetingId, 'meet-2026-09-28-codir');
      expect(item.deepLink, 'reunitool://app/actions/act-001');
      expect(item.isRead, isFalse);
      expect(item.readAt, isNull);
      expect(item.actionId, 'act-001');
      expect(item.actionPriority, ActionPriority.high);
      expect(item.actorName, 'Mariam S.');

      // Check copyWith
      final updated = item.copyWith(isRead: true, readAt: DateTime.parse('2026-09-28T17:00:00.000Z'));
      expect(updated.isRead, isTrue);
      expect(updated.readAt, DateTime.parse('2026-09-28T17:00:00.000Z'));

      // Roundtrip check
      final serialized = item.toJson();
      expect(serialized['id'], 'inbox-notif-001');
      expect(serialized['eventType'], 'ACTION_ASSIGNED');
      expect(serialized['actionPriority'], 'HIGH');
      expect(serialized['isRead'], isFalse);
    });

    test('AC 2: NotificationEventType and Channel enum mappings strictly follow governance standards', () {
      final events = [
        NotificationEventType.actionAssigned,
        NotificationEventType.invitationReceived,
        NotificationEventType.approvalRequested,
        NotificationEventType.transcriptionReady,
        NotificationEventType.published,
      ];

      for (final event in events) {
        final serialized = event.toSerializedString();
        final deserialized = NotificationEventType.fromString(serialized);
        expect(deserialized, equals(event));
        expect(event.label.isNotEmpty, isTrue);
      }

      final channels = [
        NotificationChannel.inApp,
        NotificationChannel.email,
        NotificationChannel.push,
      ];

      for (final ch in channels) {
        final serialized = ch.toSerializedString();
        expect(NotificationChannel.fromString(serialized), equals(ch));
      }

      final statuses = [
        NotificationDeliveryStatus.pending,
        NotificationDeliveryStatus.delivered,
        NotificationDeliveryStatus.failed,
        NotificationDeliveryStatus.discarded,
      ];

      for (final st in statuses) {
        final serialized = st.toSerializedString();
        expect(NotificationDeliveryStatus.fromString(serialized), equals(st));
      }

      expect(() => NotificationEventType.fromString('INVALID'), throwsArgumentError);
      expect(() => NotificationChannel.fromString('INVALID'), throwsArgumentError);
      expect(() => NotificationDeliveryStatus.fromString('INVALID'), throwsArgumentError);
    });

    test('AC 3: Strict confidentiality enforcement rejects previews leaking raw transcript or audio internals', () {
      final validIntent = NotificationIntent(
        id: 'notif-safe',
        tenantId: 'org-001',
        eventType: NotificationEventType.actionAssigned,
        recipientId: 'usr-001',
        meetingId: 'meet-001',
        meetingTitle: 'Comité Exécutif',
        title: 'Action à traiter',
        body: 'Une tâche vous attend pour validation.',
        deepLink: 'reunitool://app/actions/act-101',
        createdAt: DateTime.now(),
      );
      expect(validIntent.isConfidentialityCompliant, isTrue);

      final leakTimestampIntent = NotificationIntent(
        id: 'notif-leak-ts',
        tenantId: 'org-001',
        eventType: NotificationEventType.transcriptionReady,
        recipientId: 'usr-001',
        meetingId: 'meet-001',
        meetingTitle: 'Comité Exécutif',
        title: 'Transcription prête',
        body: 'Le passage 00:14:22 contient des déclarations confidentielles.',
        deepLink: 'reunitool://app/meetings/meet-001',
        createdAt: DateTime.now(),
      );
      expect(leakTimestampIntent.isConfidentialityCompliant, isFalse);

      final leakUncertainIntent = NotificationIntent(
        id: 'notif-leak-unc',
        tenantId: 'org-001',
        eventType: NotificationEventType.transcriptionReady,
        recipientId: 'usr-001',
        meetingId: 'meet-001',
        meetingTitle: 'Comité Exécutif',
        title: 'Transcription prête',
        body: 'Extrait avec [UNCERTAIN: propos non confirmés]',
        deepLink: 'reunitool://app/meetings/meet-001',
        createdAt: DateTime.now(),
      );
      expect(leakUncertainIntent.isConfidentialityCompliant, isFalse);

      final leakOffsetIntent = NotificationIntent(
        id: 'notif-leak-off',
        tenantId: 'org-001',
        eventType: NotificationEventType.transcriptionReady,
        recipientId: 'usr-001',
        meetingId: 'meet-001',
        meetingTitle: 'Comité Exécutif',
        title: 'Transcription prête',
        body: 'Détails audioStartOffsetMs: 14000',
        deepLink: 'reunitool://app/meetings/meet-001',
        createdAt: DateTime.now(),
      );
      expect(leakOffsetIntent.isConfidentialityCompliant, isFalse);
    });

    test('AC 4: Notification commands validate required parameters and fail closed on invalid inputs', () {
      final validMark = MarkNotificationReadCommand(
        notificationId: 'notif-1',
        tenantId: 'org-001',
        userId: 'usr-042',
        isRead: true,
      );
      expect(() => validMark.validate(), returnsNormally);

      final emptyNotif = MarkNotificationReadCommand(
        notificationId: '   ',
        tenantId: 'org-001',
        userId: 'usr-042',
        isRead: true,
      );
      expect(() => emptyNotif.validate(), throwsA(isA<NotificationValidationException>()));

      final emptyTenant = MarkNotificationReadCommand(
        notificationId: 'notif-1',
        tenantId: '',
        userId: 'usr-042',
        isRead: true,
      );
      expect(() => emptyTenant.validate(), throwsA(isA<NotificationValidationException>()));

      final emptyUser = MarkNotificationReadCommand(
        notificationId: 'notif-1',
        tenantId: 'org-001',
        userId: ' ',
        isRead: true,
      );
      expect(() => emptyUser.validate(), throwsA(isA<NotificationValidationException>()));

      final validMarkAll = MarkAllNotificationsReadCommand(
        tenantId: 'org-001',
        userId: 'usr-042',
      );
      expect(() => validMarkAll.validate(), returnsNormally);

      final emptyMarkAllTenant = MarkAllNotificationsReadCommand(
        tenantId: '',
        userId: 'usr-042',
      );
      expect(() => emptyMarkAllTenant.validate(), throwsA(isA<NotificationValidationException>()));
    });
  });
}
