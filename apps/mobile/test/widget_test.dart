import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/main.dart';

void main() {
  group('Ticket 1.12 - Bootstrap Flutter field shell smoke tests', () {
    testWidgets('Starts offline and renders fake organization and meeting', (WidgetTester tester) async {
      final repository = FakeMeetingRepository();

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      // Verify explicit tenant context is displayed
      expect(find.text('Direction Générale Reunitool'), findsOneWidget);
      expect(find.text('Identifiant Tenant: org-001'), findsOneWidget);

      // Verify local persistence guarantee badge (offline-first)
      expect(find.text('Persistance locale garantie'), findsOneWidget);

      // Verify meeting card is rendered
      expect(find.text('Séance Ordinaire du Conseil de Direction'), findsOneWidget);
      expect(find.text('EN PRÉPARATION'), findsOneWidget);

      // Verify primary action button exists
      expect(find.byKey(const Key('btn_start_meeting_now')), findsOneWidget);
      expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);

      // Verify My Actions is displayed
      expect(find.text('Mes Engagements (My Actions)'), findsOneWidget);
    });

    testWidgets('Starts safely when fixture is empty (edge case)', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(simulateEmpty: true);

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      // App should not crash and show empty state
      expect(find.text('Aucune organisation sélectionnée'), findsOneWidget);
      expect(find.text('Aucune séance planifiée pour aujourd\'hui'), findsOneWidget);
      expect(find.byKey(const Key('btn_start_meeting_now')), findsOneWidget);
    });

    testWidgets('Tapping start now triggers operational feedback', (WidgetTester tester) async {
      final repository = FakeMeetingRepository();

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_start_meeting_now')));
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('POC-1'), findsOneWidget);
    });
  });
}
