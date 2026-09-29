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
      expect(find.text('Identifiant Tenant : org-001'), findsOneWidget);

      // Verify local persistence guarantee badge (offline-first)
      expect(find.text('Persistance locale garantie'), findsOneWidget);

      // Verify meeting card is rendered
      expect(find.text('Séance Ordinaire du Conseil de Direction'), findsOneWidget);
      expect(find.text('EN PRÉPARATION'), findsOneWidget);

      // Verify primary action button exists (rectangular, no pill)
      expect(find.byKey(const Key('btn_start_meeting_now')), findsOneWidget);
      expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);

      // Verify My Actions is displayed
      expect(find.text('Mes Engagements (SCR-M04)'), findsOneWidget);

      // Verify Legal Links are present in footer
      expect(find.text('Politique de Confidentialité'), findsOneWidget);
      expect(find.text('Conditions d\'Utilisation (CGU)'), findsOneWidget);
    });

    testWidgets('Opens Privacy Policy screen', (WidgetTester tester) async {
      final repository = FakeMeetingRepository();

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      final privacyFinder = find.text('Politique de Confidentialité');
      await tester.ensureVisible(privacyFinder);
      await tester.tap(privacyFinder);
      await tester.pumpAndSettle();

      expect(find.text('Engagement de Confidentialité & Protection des Données'), findsOneWidget);
      expect(find.text('1. Confidentialité des Débats Statutaires'), findsOneWidget);
    });

    testWidgets('Opens Terms of Service screen', (WidgetTester tester) async {
      final repository = FakeMeetingRepository();

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      final termsFinder = find.text('Conditions d\'Utilisation (CGU)');
      await tester.ensureVisible(termsFinder);
      await tester.tap(termsFinder);
      await tester.pumpAndSettle();

      expect(find.text('Conditions d\'Utilisation de la Plateforme Reunitool'), findsOneWidget);
      expect(find.text('1. Objet du Service'), findsOneWidget);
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
      expect(find.textContaining('Enregistrement de séance initialisé'), findsOneWidget);
    });

    testWidgets('Ticket 4.1 UI Journey: Starts session with local capture manifest, displays capture badge, and concludes cleanly', (WidgetTester tester) async {
      final repository = FakeMeetingRepository(simulateOfflineManifest: true);

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      // Vérification état initial
      expect(find.text('EN PRÉPARATION'), findsOneWidget);
      expect(find.byKey(const Key('btn_start_meeting_now')), findsOneWidget);

      // Clic sur DÉMARRER MAINTENANT
      await tester.tap(find.byKey(const Key('btn_start_meeting_now')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Vérification état actif et badge Ticket 4.1
      expect(find.text('SÉANCE EN COURS'), findsOneWidget);
      expect(find.textContaining('Captation locale active • Découpage séquentiel (~60s) • Manifest scellé SHA-256 (Ticket 4.1)'), findsOneWidget);
      expect(find.textContaining('Local Audio Manifest Recorder (Simulé - AAC/SHA-256)'), findsOneWidget);

      // Clôture de la séance
      final concludeBtnFinder = find.byKey(const Key('btn_conclude_session'));
      await tester.ensureVisible(concludeBtnFinder);
      await tester.tap(concludeBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Vérification retour à l'état préparatoire / repos
      expect(find.text('SÉANCE EN COURS'), findsNothing);
      expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);
    });
  });
}
