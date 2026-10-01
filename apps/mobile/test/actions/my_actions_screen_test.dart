import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/models.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';
import 'package:reunitool_mobile/features/actions/screens/my_actions_screen.dart';
import 'package:reunitool_mobile/main.dart';

void main() {
  group('Ticket 12.3: SCR-M04 "Mes Engagements" UI Journeys & Interactions', () {
    testWidgets('Journey 1: Renders MyActionsScreen with origin meetings, priorities, and counts', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Screen Title and Active engagements subtitle
      expect(find.text('Mes Engagements (SCR-M04)'), findsOneWidget);
      expect(find.textContaining('engagement(s) actif(s)'), findsOneWidget);

      // Verify origin meeting is rendered on cards
      expect(find.text('Issu de : CODIR du 28/09/2026'), findsNWidgets(2));
      expect(find.text('Issu de : Conseil d\'Administration du 25/09/2026'), findsOneWidget);

      // Verify priorities
      expect(find.text('ÉLEVÉE'), findsOneWidget);
      expect(find.text('URGENT'), findsOneWidget);
      expect(find.text('MOYENNE'), findsOneWidget);

      // Verify audio evidence buttons are present
      expect(find.byKey(const Key('btn_audio_evidence_act-001')), findsOneWidget);
      expect(find.textContaining('Extrait source (18s)'), findsOneWidget);
    });

    testWidgets('Journey 2: Filter by status tabs isolates actions and displays empty state on zero match', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially all 4 actions are present
      expect(find.byType(Card), findsNWidgets(4));

      // 1. Filter by "Bloqué"
      await tester.tap(find.byKey(const Key('filter_status_BLOCKED')));
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Transmettre le rapport d\'audit interne aux commissaires aux comptes'), findsOneWidget);
      expect(find.text('Finaliser le plan média et valider les devis des prestataires'), findsNothing);

      // 2. Filter by "Terminé"
      await tester.tap(find.byKey(const Key('filter_status_DONE')));
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.text('Réviser la grille tarifaire des prestations régionales'), findsOneWidget);

      // 3. Filter back to "Tous"
      await tester.tap(find.byKey(const Key('filter_status_ALL')));
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsNWidgets(4));
    });

    testWidgets('Journey 3: Real-time search filters actions and clear button resets results', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter search query "audit"
      await tester.enterText(find.byKey(const Key('input_search_actions')), 'audit');
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsOneWidget);
      expect(find.textContaining('audit interne'), findsOneWidget);

      // Enter search query that matches nothing
      await tester.enterText(find.byKey(const Key('input_search_actions')), 'introuvable123');
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsNothing);
      expect(find.text('Aucun engagement trouvé'), findsOneWidget);
      expect(find.byKey(const Key('btn_clear_filters')), findsOneWidget);

      // Tap reset button
      await tester.tap(find.byKey(const Key('btn_clear_filters')));
      await tester.pumpAndSettle();

      expect(find.byType(Card), findsNWidgets(4));
    });

    testWidgets('Journey 4: Audio evidence modal displays snippet and player controls', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap audio evidence button on action 001
      await tester.tap(find.byKey(const Key('btn_audio_evidence_act-001')));
      await tester.pumpAndSettle();

      // Modal appears
      expect(find.byKey(const Key('modal_audio_evidence')), findsOneWidget);
      expect(find.text('Preuve Orale Contextuelle'), findsOneWidget);
      expect(find.textContaining('plan média d\'ici le 15 octobre'), findsOneWidget);
      expect(find.byKey(const Key('btn_modal_play_pause')), findsOneWidget);

      // Toggle play/pause
      await tester.tap(find.byKey(const Key('btn_modal_play_pause')));
      await tester.pump();

      // Close modal
      await tester.tap(find.text('FERMER'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('modal_audio_evidence')), findsNothing);
    });

    testWidgets('Journey 5: Transitioning status updates card, increments revision, and displays snackbar', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // act-001 is initially IN_PROGRESS, Rév. 2
      expect(find.text('Rév. 2'), findsOneWidget);

      // Tap "Terminé" on act-001 selector
      await tester.tap(find.byKey(const Key('btn_status_act-001_DONE')));
      await tester.pumpAndSettle();

      // Verify SnackBar appears with new revision info
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Statut mis à jour : Terminé (Rév. 3)'), findsOneWidget);

      // Verify card revision updated to Rév. 3 on target action card
      expect(
        find.descendant(
          of: find.byKey(const Key('card_action_act-001')),
          matching: find.text('Rév. 3'),
        ),
        findsOneWidget,
      );

      // Verify repository was mutated
      final repoActions = await repository.getMyActions();
      final updatedInRepo = repoActions.firstWhere((a) => a.id == 'act-001');
      expect(updatedInRepo.status, ActionStatus.completed);
      expect(updatedInRepo.revision, 3);
    });

    testWidgets('Journey 6: Editing bounded progress note updates card and persists note', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();
      final actions = await repository.getMyActions();

      await tester.pumpWidget(
        MaterialApp(
          home: MyActionsScreen(
            actions: actions,
            repository: repository,
            tenantId: 'org-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap edit note on act-001
      await tester.tap(find.byKey(const Key('btn_edit_note_act-001')));
      await tester.pumpAndSettle();

      // Verify dialog is open
      expect(find.text('Note d\'avancement'), findsOneWidget);
      expect(find.byKey(const Key('input_progress_note')), findsOneWidget);

      // Enter new progress note
      await tester.enterText(
        find.byKey(const Key('input_progress_note')),
        'Négociation des tarifs conclue à -15% avec le prestataire principal.',
      );
      await tester.pumpAndSettle();

      // Tap ENREGISTRER
      await tester.tap(find.byKey(const Key('btn_save_progress_note')));
      await tester.pumpAndSettle();

      // Verify dialog is closed and card displays updated note
      expect(find.textContaining('Négociation des tarifs conclue'), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('Note d\'avancement enregistrée'), findsOneWidget);

      // Verify repository updated
      final repoActions = await repository.getMyActions();
      final updatedInRepo = repoActions.firstWhere((a) => a.id == 'act-001');
      expect(updatedInRepo.progressNote, contains('Négociation des tarifs'));
    });

    testWidgets('Journey 7: Seamless navigation from HomeOperationalScreen into MyActionsScreen', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repository = FakeMeetingRepository();

      await tester.pumpWidget(ReunitoolMobileApp(repository: repository));
      await tester.pumpAndSettle();

      // Find "Mes Engagements (SCR-M04)" card in home screen and ensure visible
      final myActionsFinder = find.text('Mes Engagements (SCR-M04)');
      await tester.ensureVisible(myActionsFinder);
      await tester.tap(myActionsFinder);
      await tester.pumpAndSettle();

      // Verify MyActionsScreen is pushed and active
      expect(find.byType(MyActionsScreen), findsOneWidget);
      expect(find.textContaining('engagement(s) actif(s)'), findsOneWidget);

      // Pop back to home
      final backButton = find.byType(BackButton);
      if (backButton.evaluate().isNotEmpty) {
        await tester.tap(backButton);
        await tester.pumpAndSettle();
      }

      // Back on Home
      expect(find.text('DÉMARRER MAINTENANT'), findsOneWidget);
    });
  });
}
