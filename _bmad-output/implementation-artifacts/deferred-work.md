## Deferred from: code review of story-establish-tenant-test-and-observability-harnesses-plan (2026-10-02)

- The canonical development workflow has ambiguous synchronization steps for Carlos’s local-only mode: §4 permits rebasing an unshared local branch onto `origin/dev`, and §5 presents fetch/integrate steps without clearly limiting them to shared PR work, despite the local no-fetch exception. Clarify the local-vs-shared sequence in a separate workflow-spec update.
