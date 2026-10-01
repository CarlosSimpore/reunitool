import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:reunitool_mobile/core/models/contracts/contracts.dart';
import 'package:reunitool_mobile/core/repositories/fake_meeting_repository.dart';

void main() {
  group('Ticket 12.3: ActionItem Contract & Lifecycle Verification (Epic 12)', () {
    final fixturesDir = Directory('../../packages/contracts/fixtures/golden');

    String loadFixture(String filename) {
      final file = File('${fixturesDir.path}/$filename');
      if (!file.existsSync()) {
        throw StateError('Fixture file not found at: ${file.path}');
      }
      return file.readAsStringSync();
    }

    test('AC 1 & Contract: ActionItem deserializes from golden fixture and preserves roundtrip', () {
      final json = jsonDecode(loadFixture('action_item.json')) as Map<String, dynamic>;
      final action = ActionItem.fromJson(json);

      expect(action.id, 'act-001');
      expect(action.tenantId, 'org-001');
      expect(action.meetingId, 'meet-2026-09-28-codir');
      expect(action.meetingTitle, 'CODIR du 28/09/2026');
      expect(action.title, 'Finaliser le plan média et valider les devis des prestataires');
      expect(action.assigneeId, 'usr-042');
      expect(action.assigneeName, 'Patrick Mensah');
      expect(action.dueDate, DateTime.parse('2026-10-15T18:00:00.000Z'));
      expect(action.priority, ActionPriority.high);
      expect(action.status, ActionStatus.inProgress);
      expect(action.revision, 2);
      expect(action.progressNote, contains('Devis prestataires'));

      // Check evidence anchor
      expect(action.evidence, isNotNull);
      expect(action.evidence!.meetingId, 'meet-2026-09-28-codir');
      expect(action.evidence!.audioDurationSeconds, 18);
      expect(action.evidence!.label, 'Extrait source (18s)');
      expect(action.evidence!.transcriptSnippet, contains('plan média'));
      expect(action.audioEvidenceLabel, 'Extrait source (18s)');
      expect(action.audioEvidenceDurationSeconds, 18);

      // Roundtrip serialization check
      final serialized = action.toJson();
      expect(serialized['id'], 'act-001');
      expect(serialized['tenantId'], 'org-001');
      expect(serialized['priority'], 'HIGH');
      expect(serialized['status'], 'IN_PROGRESS');
      expect(serialized['evidence']['label'], 'Extrait source (18s)');
      expect(serialized['revision'], 2);
    });

    test('AC 2: ActionPriority and ActionStatus enum mappings strictly follow governance standards', () {
      // Priority
      expect(ActionPriority.low.toSerializedString(), 'LOW');
      expect(ActionPriority.medium.toSerializedString(), 'MEDIUM');
      expect(ActionPriority.high.toSerializedString(), 'HIGH');
      expect(ActionPriority.urgent.toSerializedString(), 'URGENT');

      expect(ActionPriority.fromString('LOW'), ActionPriority.low);
      expect(ActionPriority.fromString('MEDIUM'), ActionPriority.medium);
      expect(ActionPriority.fromString('HIGH'), ActionPriority.high);
      expect(ActionPriority.fromString('URGENT'), ActionPriority.urgent);

      // Status
      expect(ActionStatus.pending.toSerializedString(), 'OPEN');
      expect(ActionStatus.inProgress.toSerializedString(), 'IN_PROGRESS');
      expect(ActionStatus.blocked.toSerializedString(), 'BLOCKED');
      expect(ActionStatus.completed.toSerializedString(), 'DONE');
      expect(ActionStatus.cancelled.toSerializedString(), 'CANCELLED');

      expect(ActionStatus.fromString('OPEN'), ActionStatus.pending);
      expect(ActionStatus.fromString('PENDING'), ActionStatus.pending);
      expect(ActionStatus.fromString('IN_PROGRESS'), ActionStatus.inProgress);
      expect(ActionStatus.fromString('BLOCKED'), ActionStatus.blocked);
      expect(ActionStatus.fromString('DONE'), ActionStatus.completed);
      expect(ActionStatus.fromString('COMPLETED'), ActionStatus.completed);
      expect(ActionStatus.fromString('CANCELLED'), ActionStatus.cancelled);
    });

    test('AC 3: Bounded progress note validation enforces <= 500 characters and rejects control characters', () {
      // 1. Valid command
      const validCmd = UpdateActionProgressNoteCommand(
        actionId: 'act-001',
        tenantId: 'org-001',
        actorId: 'usr-001',
        progressNote: 'Note conforme aux exigences de gouvernance.',
        expectedRevision: 1,
      );
      expect(() => validCmd.validate(), returnsNormally);

      // 2. Exact 500 characters passes
      final exactly500Chars = 'A' * 500;
      final maxCmd = UpdateActionProgressNoteCommand(
        actionId: 'act-001',
        tenantId: 'org-001',
        actorId: 'usr-001',
        progressNote: exactly500Chars,
        expectedRevision: 1,
      );
      expect(() => maxCmd.validate(), returnsNormally);

      // 3. 501 characters throws ActionValidationException
      final over500Chars = 'A' * 501;
      final invalidLenCmd = UpdateActionProgressNoteCommand(
        actionId: 'act-001',
        tenantId: 'org-001',
        actorId: 'usr-001',
        progressNote: over500Chars,
        expectedRevision: 1,
      );
      expect(() => invalidLenCmd.validate(), throwsA(isA<ActionValidationException>()));

      // 4. Forbidden control characters throw ActionValidationException
      const controlCharCmd = UpdateActionProgressNoteCommand(
        actionId: 'act-001',
        tenantId: 'org-001',
        actorId: 'usr-001',
        progressNote: 'Contenu avec caractère nul \x00 interdit.',
        expectedRevision: 1,
      );
      expect(() => controlCharCmd.validate(), throwsA(isA<ActionValidationException>()));
    });

    test('AC 4: Status mutation records actor, increments revision, and appends audit entry', () async {
      final repository = FakeMeetingRepository();
      final initialActions = await repository.getMyActions();
      final target = initialActions.firstWhere((a) => a.id == 'act-001');

      expect(target.status, ActionStatus.inProgress);
      final initialRevision = target.revision;

      final updated = await repository.updateActionStatus(
        UpdateActionStatusCommand(
          actionId: target.id,
          tenantId: target.tenantId,
          actorId: 'usr-auditor',
          newStatus: ActionStatus.completed,
          expectedRevision: initialRevision,
        ),
      );

      expect(updated.status, ActionStatus.completed);
      expect(updated.revision, initialRevision + 1);

      // Verify audit history is preserved
      final audits = await repository.getActionAuditHistory(target.id);
      expect(audits, isNotEmpty);
      final latest = audits.last;
      expect(latest.actionId, target.id);
      expect(latest.actorId, 'usr-auditor');
      expect(latest.previousStatus, ActionStatus.inProgress);
      expect(latest.newStatus, ActionStatus.completed);
      expect(latest.revision, initialRevision + 1);
    });

    test('AC 5: Stale revision conflict rejects mutation without modifying state', () async {
      final repository = FakeMeetingRepository();
      final initialActions = await repository.getMyActions();
      final target = initialActions.firstWhere((a) => a.id == 'act-001');

      // Attempt update with mismatched expectedRevision
      expect(
        () => repository.updateActionStatus(
          UpdateActionStatusCommand(
            actionId: target.id,
            tenantId: target.tenantId,
            actorId: 'usr-concurrent',
            newStatus: ActionStatus.blocked,
            expectedRevision: 999, // Stale!
          ),
        ),
        throwsA(isA<ActionStaleRevisionException>()),
      );

      // Verify prior state is unchanged
      final afterAttempt = (await repository.getMyActions()).firstWhere((a) => a.id == target.id);
      expect(afterAttempt.status, target.status);
      expect(afterAttempt.revision, target.revision);
    });

    test('AC 6: Cross-tenant isolation prevents leakage and rejects unauthorized mutations', () async {
      final repository = FakeMeetingRepository();

      // Querying with an unauthorized tenant throws
      expect(
        () => repository.getMyActions(tenantId: 'cross-tenant-intruder'),
        throwsA(isA<ActionTenantMismatchException>()),
      );

      // Mutating with unauthorized tenant throws without mutation
      expect(
        () => repository.updateActionStatus(
          const UpdateActionStatusCommand(
            actionId: 'act-001',
            tenantId: 'cross-tenant-intruder',
            actorId: 'usr-attacker',
            newStatus: ActionStatus.cancelled,
            expectedRevision: 2,
          ),
        ),
        throwsA(isA<ActionTenantMismatchException>()),
      );
    });
  });
}
