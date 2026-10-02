## Deferred from: code review of story-establish-tenant-test-and-observability-harnesses-plan (2026-10-02)

- The canonical development workflow has ambiguous synchronization steps for Carlos’s local-only mode: §4 permits rebasing an unshared local branch onto `origin/dev`, and §5 presents fetch/integrate steps without clearly limiting them to shared PR work, despite the local no-fetch exception. Clarify the local-vs-shared sequence in a separate workflow-spec update.

## Deferred from: code review of story-publish-shared-domain-and-api-contracts-plan (2026-10-02)

- The MeetingAggregate JSON Schema validates nested object shape but not equality between organization.id, meeting.tenantId, meeting.id, session.meetingId/session.tenantId, and captureSource.sessionId. The TypeScript and Dart parsers enforce these relationships; check whether any consumer relies on JSON Schema alone before deciding whether to add an explicit shared semantic-validation requirement.
- The TypeScript `parseMeetingAggregate` accepts non-object `CaptureSource.metadata`, although the MeetingSession schema requires this optional value to be an object. Add a semantic-shape check and a malformed-metadata contract test.
- The standalone Flutter `MeetingSession.fromJson` remains more permissive than the aggregate contract parser: it accepts date-only timestamps through `DateTime.parse` and defaults required `sessionNumber` / `captureSources` values. Tighten it or constrain callers to the validated aggregate path, with direct-decoder parity tests.
- The metadata-shape gap also affects Flutter: `CaptureSource.fromJson` silently converts explicit `metadata: null` to `{}`, although the shared v1 schema permits omission but not null. Align both parsers with the schema and add cross-language malformed-metadata tests.
- The standalone `MeetingSession.fromJson` permissiveness was reconfirmed in the review of `c3d66b4`; retain this as an unresolved direct-decoder parity item until its callers are constrained or it validates required fields and timestamps itself.
