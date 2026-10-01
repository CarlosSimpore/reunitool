import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/features/actions/screens/my_actions_screen.dart';
import 'package:reunitool_mobile/features/home/screens/home_operational_screen.dart';
import 'package:reunitool_mobile/features/notifications/screens/inbox_screen.dart';
import 'package:reunitool_mobile/features/session/screens/meeting_details_screen.dart';

void main() {
  group('Ticket 14.2: In-App Inbox & Notification Centre (Epic 14)', () {
    test('1. Repository Integration: In-app inbox retrieval, unread count & multi-tenant isolation', () async {
      final repository = FakeMeetingRepository();

      // Retrieve initial notifications
      final notifications = await repository.getInboxNotifications(tenantId: 'org-001');
      expect(notifications.length, equals(5));

      // Check unread count (2 unread in initial seed: notif-001 and notif-002)
      final unreadCount = await repository.getUnreadNotificationsCount(tenantId: 'org-001');
      expect(unreadCount, equals(2));

      // Multi-tenant check: unauthorized tenant throws NotificationTenantMismatchException
      expect(
        () => repository.getInboxNotifications(tenantId: 'org-forbidden-999'),
        throwsA(isA<NotificationTenantMismatchException>()),
      );
    });

    test('2. Repository Integration: Read mutations, optimistic streams & bulk mark all as read', () async {
      final repository = FakeMeetingRepository();

      int latestStreamedCount = -1;
      final sub = repository.onUnreadNotificationsCountChanged?.listen((count) {
        latestStreamedCount = count;
      });

      // Mark notif-001 as read
      final updated = await repository.markNotificationRead(
        const MarkNotificationReadCommand(
          notificationId: 'notif-001',
          tenantId: 'org-001',
          userId: 'usr-001',
          isRead: true,
        ),
      );
      await pumpEventQueue();
      expect(updated.isRead, isTrue);
      expect(updated.readAt, isNotNull);
      expect(latestStreamedCount, equals(1));

      // Mark non-existent notification throws NotFound
      expect(
        () => repository.markNotificationRead(
          const MarkNotificationReadCommand(
            notificationId: 'notif-unknown',
            tenantId: 'org-001',
            userId: 'usr-001',
            isRead: true,
          ),
        ),
        throwsA(isA<NotificationNotFoundException>()),
      );

      // Bulk mark all as read
      final markedCount = await repository.markAllNotificationsRead(
        const MarkAllNotificationsReadCommand(
          tenantId: 'org-001',
          userId: 'usr-001',
        ),
      );
      await pumpEventQueue();
      expect(markedCount, equals(1)); // only notif-002 was still unread
      expect(latestStreamedCount, equals(0));

      final remainingUnread = await repository.getUnreadNotificationsCount(tenantId: 'org-001');
      expect(remainingUnread, equals(0));

      await sub?.cancel();
    });

    test('3. Intent Emission: Confidentiality guards fail-closed and safe intents update in-app inbox', () async {
      final repository = FakeMeetingRepository();

      // Leaking raw transcript timestamp fails closed
      final leakIntent = NotificationIntent(
        id: 'intent-leak-001',
        tenantId: 'org-001',
        eventType: NotificationEventType.transcriptionReady,
        recipientId: 'usr-001',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR',
        title: 'Transcription prête',
        body: 'Le segment audio 00:12:44 contient un enregistrement.',
        deepLink: 'reunitool://app/meetings/mtg-101',
        createdAt: DateTime.now(),
      );
      expect(
        () => repository.emitNotificationIntent(leakIntent),
        throwsA(isA<NotificationValidationException>()),
      );

      // Compliant intent emits safely and appears in inbox
      final safeIntent = NotificationIntent(
        id: 'intent-safe-002',
        tenantId: 'org-001',
        eventType: NotificationEventType.actionAssigned,
        recipientId: 'usr-001',
        meetingId: 'mtg-101',
        meetingTitle: 'CODIR du 28/09/2026',
        entityId: 'act-new-999',
        title: 'Action urgente assignée',
        body: 'Une action requérant votre arbitrage immédiat vous a été confiée.',
        deepLink: 'reunitool://app/actions/act-new-999',
        channels: const [NotificationChannel.inApp],
        createdAt: DateTime.now(),
      );

      await repository.emitNotificationIntent(safeIntent);

      final inbox = await repository.getInboxNotifications(tenantId: 'org-001');
      expect(inbox.first.id, equals('inbox-intent-safe-002'));
      expect(inbox.first.title, equals('Action urgente assignée'));
      expect(inbox.first.isRead, isFalse);
    });

    testWidgets('UI Journey 1: Notification Bell & dynamic badge in HomeOperationalScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: HomeOperationalScreen(repository: repository),
        ),
      );
      await tester.pumpAndSettle();

      // Verify notification bell icon exists with badge '2'
      expect(find.byKey(const Key('btn_notification_bell')), findsOneWidget);
      expect(find.text('2'), findsWidgets);

      // Tap on bell opens InboxScreen
      await tester.tap(find.byKey(const Key('btn_notification_bell')));
      await tester.pumpAndSettle();

      expect(find.text('Boîte de Réception'), findsOneWidget);
      expect(find.byType(InboxScreen), findsOneWidget);
    });

    testWidgets('UI Journey 2: InboxScreen rendering, filter tabs, toggle read & mark all read', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: InboxScreen(
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check header and cards
      expect(find.text('Boîte de Réception'), findsOneWidget);
      expect(find.byKey(const Key('btn_mark_all_read')), findsOneWidget);
      expect(find.byKey(const Key('notification_card_notif-001')), findsOneWidget);
      expect(find.text('Nouvelle action prioritaire assignée'), findsOneWidget);

      // Check filters: filter by "Non lues"
      await tester.tap(find.byKey(const Key('filter_unreadOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification_card_notif-001')), findsOneWidget);
      expect(find.byKey(const Key('notification_card_notif-002')), findsOneWidget);
      expect(find.byKey(const Key('notification_card_notif-003')), findsNothing); // read

      // Filter by "Actions"
      await tester.tap(find.byKey(const Key('filter_actionsOnly')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification_card_notif-001')), findsOneWidget);
      expect(find.byKey(const Key('notification_card_notif-002')), findsNothing);

      // Return to all
      await tester.tap(find.byKey(const Key('filter_all')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('notification_card_notif-001')), findsOneWidget);

      // Toggle read state of notif-001
      await tester.tap(find.byKey(const Key('btn_toggle_read_notif-001')));
      await tester.pumpAndSettle();

      // Click "Tout marquer comme lu"
      await tester.tap(find.byKey(const Key('btn_mark_all_read')));
      await tester.pumpAndSettle();

      expect(find.textContaining('marquée(s) comme lue(s)'), findsOneWidget);
    });

    testWidgets('UI Journey 3: Deep Link navigation to MyActionsScreen (SCR-M04) and MeetingDetails', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: InboxScreen(
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on action card notif-001 -> navigates to MyActionsScreen (SCR-M04)
      await tester.tap(find.byKey(const Key('notification_card_notif-001')));
      await tester.pumpAndSettle();

      expect(find.byType(MyActionsScreen), findsOneWidget);
      expect(find.text('Mes Engagements (SCR-M04)'), findsOneWidget);

      // Pop back to InboxScreen
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.pop();
      await tester.pumpAndSettle();

      expect(find.byType(InboxScreen), findsOneWidget);

      // Tap on meeting card notif-002 -> navigates to MeetingDetailsScreen
      await tester.tap(find.byKey(const Key('notification_card_notif-002')));
      await tester.pumpAndSettle();

      expect(find.byType(MeetingDetailsScreen), findsOneWidget);
      expect(find.text('Ordre du Jour & Séance'), findsOneWidget);
    });

    testWidgets('UI Journey 4: Stale or revoked deep link fails safely without crashing', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      // Emit intent with non-existent meeting target (stale / deleted target)
      await repository.emitNotificationIntent(
        NotificationIntent(
          id: 'intent-stale-099',
          tenantId: 'org-001',
          eventType: NotificationEventType.approvalRequested,
          recipientId: 'usr-001',
          meetingId: 'mtg-non-existent-999',
          meetingTitle: 'Séance supprimée',
          title: 'Visa sur séance archivée',
          body: 'Cette séance n\'existe plus sur le serveur.',
          deepLink: 'reunitool://app/meetings/mtg-non-existent-999',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: InboxScreen(
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on stale meeting card
      await tester.tap(find.byKey(const Key('notification_card_inbox-intent-stale-099')));
      await tester.pumpAndSettle();

      // Verifies safe warning SnackBar displayed and no unhandled crash
      expect(find.textContaining('Séance introuvable ou accès révoqué'), findsOneWidget);
      expect(find.byType(InboxScreen), findsOneWidget);
    });
  });
}
