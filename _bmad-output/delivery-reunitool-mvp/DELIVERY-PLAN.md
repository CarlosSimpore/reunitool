# Reunitool — BMAD Delivery Strategy

The [Multi-Agent Development Workflow](DEVELOPMENT-WORKFLOW.md) is mandatory for every Story, spike, fix and AI agent. This plan prioritizes work; it does not override the `dev` merge/dependency gates.

## 1. Delivery Strategy for 3 Developers

The three streams are temporary delivery lanes, not permanent layer ownership:

| Lane | Initial lead | First focus | Secondary owner |
|---|---|---|---|
| A — Trust Core | Carlos (DEV-A) | contracts, tenancy/RLS, Meeting Record, async/audit | Jonas |
| B — Field Reliability | Steve (DEV-B) | Flutter capture, POC-1, recovery, sync | Carlos |
| C — Human Workstation | Jonas (DEV-C) | React mocks, reconciliation, POC-2, documents | Steve |

Contracts, fixtures, generated clients, fake repositories, and a contract-bound mock server open lanes B/C before real endpoints. After Iteration 2, secondary owners take at least one story in each adjacent lane; critical areas use pairing: RLS/auth, mobile interruption/recovery, AI-to-human confirmation, deterministic projection, and official immutability.

## 2. Milestones / Releases

| Release | Exit signal | Main scope |
|---|---|---|
| R0 Internal Skeleton | Three surfaces start and exchange contract-bound fake data | Milestone 0, contracts, CI, fakes, observability |
| R1 Walking Skeleton | Thirteen-step fake end-to-end trust chain passes | tenant → meeting → fake source/job/transcript/suggestion → human decision/evidence → projection → submit/approve/audit |
| R2 Alpha — Real Capture & Truth | Real capture/import, ASR, structured AI, and reconciliation operate | POC-gated capture, ingestion, transcript, AI, evidence |
| R3 Pilot MVP — Governance & Continuity | Official documents, Rule Packs, actions, N→N+1, retention, notifications and hardening pass | pilot-ready product |

M0 is deliberately short: 1.1, 1.11–1.16, 1.3–1.4 and the Internal Skeleton integration 1.8. POCs 15.1–15.3 begin alongside M0 but gate later production stories, not R0/R1. The `iteration` field is a dependency wave, not a one-week sprint promise; Wave 1 contains 30 tickets and must be pulled in several small WIP-limited batches. Only M0 is the first committed pull; R1 is the next pull after contract review.

## 3. Epic Map

1. Foundational Contracts & Engineering Skeleton
2. Identity, Organization & Scoped Permissions
3. Meeting Governance & Preparation
4. Resilient Mobile Capture & Sync
5. Media Ingestion & Integrity
6. Transcription & Speaker Clusters
7. Structured AI Suggestions
8. Human Reconciliation & Evidence
9. Deterministic Document Engine
10. Versioned Governance Rule Packs
11. Approval & Official Versioning
12. Actions & N→N+1 Continuity
13. Audit, Retention & Data Lifecycle
14. Lifecycle Notifications
15. Technical POC Gates

PRD traceability: Epic 3 owns FR-101–104; 4 owns FR-201–203/205; 5 owns FR-204; 6 owns FR-301; 7 owns FR-302–304; 8 owns FR-401–403; 9 owns FR-501–502; 10 owns FR-503; 11 owns FR-601; 12 owns FR-701–703; 13 owns FR-602/801. Epics 1, 2, 14, and 15 deliver necessary foundation, access control, notifications, and the explicit PRD section 9.2 gates. NFR-101–103 are proved in 4/15; NFR-201–203 span 2/5/7/13; NFR-301–303 are measured in 4/6/8/15; NFR-401–402 apply to mobile/web release checks.

The cut follows business capability and architectural bounded context. There is no backend, frontend, mobile, or AI mega-Epic.

## 4. Dependency Graph

```mermaid
flowchart LR
  F[1 Contracts + fakes] --> I[2 Identity/RLS]
  F --> M[3 Meeting]
  F --> P1{{15.1 POC-1}}
  F --> P2{{15.2 POC-2}}
  F --> P3{{15.3 POC-3}}
  I --> M
  M --> C[4 Mobile Capture]
  P1 --> C
  M --> G[5 Media Ingestion]
  C -. mobile upload contract .-> G
  G --> T[6 Transcript]
  T --> A[7 AI Suggestions]
  P3 --> A
  A --> R[8 Reconciliation + Evidence]
  F -. fake suggestion/transcript .-> R
  R --> D[9 Document Projection]
  P2 --> D
  M --> RP[10 Rule Packs]
  RP --> D
  F -. fake projection .-> D
  D --> O[11 Approval/Official]
  R --> AC[12 Actions]
  M --> AC
  I --> AU[13 Audit/Retention]
  AU --> R
  AU --> O
  C -. verified receipts feed later retention .-> AU
  I --> N[14 Notifications]
  O --> N
  AC --> N
```

The computed longest remaining chain is `1.1 → 1.2 → 1.4 → 13.1 → 2.1 → 2.7 → 2.2 → 2.4 → 10.1 → 10.2 → 9.2 → 9.6 → 9.3 → 11.2 → 11.3 → 11.4 → 11.6`. This is a delivery-risk indicator, not a mandate to complete whole Epics serially. The real pilot path is contracts → tenant/RLS → Meeting/Session → verified media or transcript import → transcript → suggestion → human reconciliation/evidence → deterministic projection → rendered document → RuleEvaluation and approval → immutable publication. Mobile capture and media import are alternative ingress paths; Rule Packs can grow alongside capture and transcription. POCs block only the production choices they condition; the fake Walking Skeleton bypasses them deliberately.

## 5. Parallel Work Streams and Convergence

| Phase | Carlos | Steve | Jonas | Convergence |
|---|---|---|---|---|
| J1 / M0 | workspace + contracts + tenant harness | Flutter shell + POC-1 harness | Web shell + mock server + POC-2 fixtures | contract review and Internal Skeleton |
| R1 pull after M0 | Identity/RLS + Meeting APIs + fake jobs | Mobile Meeting/session client + POC-1 | Web Meeting/review/projection fakes | story 1.9 Walking Skeleton |
| Iteration 2 | Media API/worker + ASR adapter support | real capture/recovery/upload | preparation + reconciliation skeleton | real CaptureSource and transcript visible on Web |
| Iteration 3 | AI adapter + human commands + audit | device matrix + evidence playback support | reconciliation + document POC integration | Decision/Action/Evidence → document → approval baseline |
| Pilot | Rule Packs, immutability, retention | cross-stream Mobile/My Actions/notifications | actions, approval, docs hardening | pilot E2E and rotation |

### Initial story parallelization matrix

| Story | Lead lane | Earliest start | Blocked by | Mock / POC |
|---|---|---|---|---|
| 1.1 workspace convention | Carlos | J1 | nothing | neither |
| 1.11 Fastify/local data shell | Carlos | after 1.1 | workspace pins | local services, no POC |
| 1.12 Flutter shell | Steve | after 1.1 | workspace pins | contract fixture, no POC |
| 1.13 React shell | Jonas | after 1.1 | workspace pins | contract fixture, no POC |
| 1.2 core tenant/Meeting/CaptureSource contract | Carlos with pair review | after 1.1 | shared vocabulary | fixtures, no POC |
| 1.15 media/sync/transcript contract | Steve | after 1.2 | core IDs/time model | fixtures, no POC |
| 1.16 truth/document/rules contract | Jonas | after 1.2 | core IDs/time model | fixtures, no POC |
| 15.1 POC-1 mobile | Steve | after 1.2 and 1.12 | capture contract and device shell | itself the gate |
| 15.2 POC-2 document | Jonas | after 1.16 | projection fixture | itself the gate |
| 15.3 POC-3 extraction | Carlos or Jonas by expertise | after 1.16 | suggestion/evidence fixture and consented corpus | itself the gate |
| 1.3 mock server and repositories | Jonas | after 1.13, 1.15, 1.16 | stable fixtures | yes, no POC |
| 13.1 audit then 2.1/2.7/2.2 org/auth/RLS | Carlos | after 1.4 and 1.2 | tenant harness | local auth is real; only external IdP adapter may be fake |
| 3.2 fake Start Meeting Now session | Steve | after 3.1/2.4 | Meeting and capability contract | yes; real capture is 3.7 after 15.1 |
| 8.1 Web review queue | Jonas | after 1.3/1.16 | suggestion fixture | yes; no ASR/AI provider gate |
| 1.9 Walking Skeleton integration | all, pairing | after tracer entries and 13.1 | truth commands, audit, shells | fake media/AI/renderer; no POC |

The dependency is on an accepted contract or a narrow provider entry, not the completion of an entire Epic. For real code it must be accepted **and merged into `origin/dev`**; `built`, review or an open PR is insufficient. An explicit approved mock may unblock only its bounded contract-first scope. A mock must pass the same consumer contract tests as the real adapter and be switchable by configuration. Cross-stream schema edits have one owner and a reviewed compatibility fixture.

### Story dependencies and handoff contracts

| Handoff | Producer ticket | Consumer tickets | Parallel rule |
|---|---|---|---|
| Tenant, Meeting, Session, CaptureSource, capability | 1.2 + 2.2 | 3.1, 3.2, 5.1, 8.2 | Web/Mobile implement against 1.3 fixtures before protected endpoints land |
| Upload/sync, Transcript, time ranges | 1.15 | 4.1, 5.2, 6.1, 8.3 | Steve owns manifest fixtures; Carlos owns receipt adapter; Jonas consumes both |
| AISuggestion, EvidenceAnchor, Decision/Action | 1.16 + 7.1 | 8.1/8.2, 9.1, 12.1 | AI remains DRAFT_AI; only human command crosses truth boundary |
| Audit hook | 13.1 | 8.2, 11.2/11.3, 12.1 and other critical mutators | Hook/test fixture is accepted before a critical mutation story is Done |
| Document projection and RuleEvaluation | 1.16 + 10.2 | 9.2, 9.6, 11.3 | Jonas can preview fake projection at 9.1; final values remain deterministic |
| POC decisions | 15.1 / 15.2 / 15.3 | 4.1 / 9.3–9.4 / 7.2 | The production ticket stays NOT READY until its recorded gate is accepted |

Technical enablers are 1.1–1.4 and 1.11–1.16: workspace/bootstrap, versioned contracts, mock server, CI, tenant/test/observability harness. They are deliberately split by independently reviewable output, not a long DevOps phase. Architecture changes are proposed as explicit ADR amendments; the approved baseline is not silently replaced.

## 6. Walking Skeleton

Story 1.9 is the integration ticket. It requires Internal Skeleton 1.8 and the thin tracer entries 2.2, 3.2, 5.1, 6.1, 7.1, 8.2, 9.1, 11.1, and 13.1. Its demo is exactly: authenticate → select Organization → create Meeting → start/import MeetingSession → attach CaptureSource → mock upload → fake job → Transcript → AISuggestion → human confirms Decision → EvidenceAnchor → document projection → submit → approve → AuditEntry. Fakes are behind the same ports as production adapters and are removed by configuration, not rewrites.

## 7. POC Tickets and Gates

| Ticket | Lead / review | Gate | Blocks |
|---|---|---|---|
| 15.1 POC-1 Mobile Capture | Steve / Carlos / collective review | support matrix, two-hour run, background/lock/network/calls/crash/recovery/storage/battery, chunk decision | production capture stories 4.1+ and real handoff 3.7 |
| 15.2 POC-2 Document Engine | Jonas / Carlos / collective review | DOCX/PDF fidelity, long tables, conditions, deterministic values, narratives, operability | renderer stories 9.3-9.4 |
| 15.3 POC-3 AI Extraction | Carlos (or Jonas by expertise) / collective review | precision, recall, FP/FN, abstention, provenance, ambiguity, cost/latency | production extraction 7.2+ |

## 8. Story Model and Technical Enablers

The native `tickets.toml` entries are the story system of record: 15 Epics and 95 entries (92 stories plus 3 spikes). Every entry includes value, scope, dependencies, acceptance, tests, edge cases, security/audit, architecture/UX references, size, priority, stream, mock policy, and POC gate. Enablers are visible in Epic 1; POCs are visible spikes 15.1-15.3. No entry is XL; scale is 1/2/3/5 = XS/S/M/L. Story estimates are relative complexity, not calendar days.

## 9. Priority Policy

- P0 Critical Path: contracts, tenant/RLS, thin Meeting/session/source/transcript/suggestion/review/projection/approval tracer, three POCs, real capture integrity and official immutability.
- P1 MVP Required: remaining MVP lifecycle, errors, retries, actions, Rule Packs, retention, notification essentials, refactor/verification closures.
- P2 MVP Should: SCR-W06 consolidated organization reporting, bounded action progress note, retention optimizations and optional n8n delivery.
- P3 Post-MVP: platform capture adapters, swarm, biometrics, certified e-signature, GraphRAG, advanced facilitation.

## 10. Iteration 1 — Walking Skeleton Foundation

Goal: R0, then R1 in the next pull. This is a dependency wave, not a single fixed-duration sprint: 30 entries are too many to commit at once for three developers. Commit only the M0 starter set first, pull further tickets after its exit, and keep at most one primary story per developer. Initial order:

- Carlos: 1.1 → 1.11 and 1.2 → 1.4 → 13.1 → 2.1/2.7/2.2 and 3.1; shares contract review.
- Steve: 1.12 and 1.15 → POC-1 ticket 15.1; then fake 3.2 client path. Real recorder 4.1 belongs to Wave 2.
- Jonas: 1.13 and 1.16 → 1.3 and POC-2 ticket 15.2; then 8.1/9.1 against fakes.
- Team: start POC-3 ticket 15.3 when 1.16 and its consented corpus are ready; complete 1.14/1.8, then converge on 1.9 with human command 8.2 and audit 13.1.

Exit: three surfaces start; Organization/User/Membership/Meeting/MeetingSession exist; fake CaptureSource/job/Transcript/AISuggestion/Decision/Evidence/projection/approval/audit pass. Real media may still be isolated in POC.

## 11. Iteration 2 — Real Capture + Ingestion

- Steve: 4.1-4.5 in POC-approved order, physical evidence included.
- Carlos: 5.2-5.4 and 6.2-6.3, with tenant, checksum, idempotency, retries, and worker observability.
- Jonas: Web preparation/agenda and 8.3 against mocks, then real meeting/transcript read paths.

Exit: real local capture or import produces a verified MediaAsset and initial timestamped transcript; preparation and review skeletons consume real contracts.

## 12. Iteration 3 — Truth & Documents

- Carlos: 7.2-7.4, 10.1-10.2 Rule Pack foundation and audit/command support.
- Jonas: 8.4-8.5, 9.2-9.4 after POC-2.
- Steve: closes capture device gaps, Assisted markers, and supports audio/evidence playback integration; then rotates into Actions Mobile.

Exit: real structured suggestions remain non-authoritative; reconciliation creates Evidence-backed Decision/Action; deterministic projection and approval baseline operate.

## 13. Definition of Ready

A story is READY only when its objective and value are clear; UX surface is sufficiently specified; contract/schema is merged into `origin/dev` or an explicit approved mock bounds the work; every real-code predecessor is BMAD-accepted and merged into `dev`; blocking POC is accepted; criteria and tests are executable; tenant/capability/data classification are known; migration/versioning impact is stated; no unresolved PO choice changes the implementation. The agent must run the [pre-flight](DEVELOPMENT-WORKFLOW.md#2-pre-flight--before-any-code-change) after `git fetch origin`; a `tickets.py next` candidate is not automatically technically READY.

## 14. Definition of Done

Implementation complete; unit/contract/integration/E2E evidence proportional to risk; lint/static analysis green; additive/expand-contract migration rehearsed against current `dev` where needed; RLS and capability tests pass; critical mutation audited; loading/empty/error/retry/conflict states covered; relevant logs/metrics/traces added without sensitive content; minimal module/contract docs updated; then either a reviewed Story PR merged to `dev`, or Carlos's loop merges the isolated worktree into local `dev` with automated validation. His loop path has no human reviewer by request. Mark `done` only after the integration commit exists on the relevant `dev` base; remote team consumers require it on `origin/dev`. Mobile capture additionally requires the POC-approved physical-device matrix.

## 15. Testing Expectations

Tests live in each story. Global fitness functions: FIT-01 AI isolation, FIT-02 tenant isolation, FIT-03 official immutability, FIT-04 two-hour passive offline capture. Add contract compatibility, migration forward/backward compatibility, idempotency/replay, document structural+visual goldens, Rule Pack golden fixtures, ASR timeline alignment, AI evaluation datasets, and accessibility/keyboard E2E. A green archive/ZIP or schema check is not visual/device proof.

## 16. Branch / PR Strategy and Ownership

The shared GitHub branch model is `story|spike|fix branch → dev → milestone PR → main`. `dev` is the permanent daily integration branch; `main` is stable and receives no individual Story. The normal shared path is one Story/POC branch and a PR to `dev` using [the repository template](../../.github/pull_request_template.md). Carlos's BMAD Loop path merges each isolated Story worktree into his local `dev` without PR/reviewer. This supports his sequential dependent work; other team members consume it after it is published to shared `origin/dev`. Other developers are not subject to a special GitHub prohibition and may use repository-authorized merge paths. The agent fetches before starting, verifies dependencies and stops after local merge or PR creation. The exact pre-flight, dependency, migration, contract, post-flight, review and hotfix rules live in [DEVELOPMENT-WORKFLOW.md](DEVELOPMENT-WORKFLOW.md).

For PR-based integration, require a non-author review and CI; Carlos joins structural reviews as Integration Lead, but is not the only reviewer. Carlos's local loop path omits PR/reviewer while retaining automated test, migration, contract and security gates. CODEOWNERS may request review but must not create exclusive ownership. Each module has primary/secondary owners, critical changes are paired, and ownership rotates after the first capability cycle.

## 17. WIP Limits

Team WIP: three primary stories maximum (one per developer). Each developer may carry one review/assist item; no second primary ticket. Active POCs count as WIP; backlog assignments do not. A developer whose PR is open may review or pull a different independent READY ticket without waiting for all three developers, but a new agent run is required after its own PR. Pair instead of parallelizing when work touches the same schema/migration, the same capture state machine, confirmation/immutability invariants, or a shared contract changing under two consumers.

## 18. Feature Flags

Use flags for production AI extraction, Assisted markers, non-default Rule Packs, experimental document renderer, and organization-wide action reporting. Do not flag core tenant checks, audit, confirmed-vs-AI separation, or offline persistence correctness.

## 19. Technical Debt Policy

No anonymous TODOs. Each compromise gets a ticket or register line with reason, owner, impact, removal trigger, and review milestone. MVP fakes are acceptable only behind production contracts. Review debt at every release exit; security, data integrity, offline loss, and official immutability debt cannot be deferred.

| Compromise | Reason | Owner | Review |
|---|---|---|---|
| Fake ASR/AI/rendering in Walking Skeleton | early integration before POC gates | Carlos | R2 entry |
| One primary audio source per physical space | MVP scope; preserves N sources model | Steve | post-pilot |
| External signature status only | certified e-signature excluded | Jonas | post-pilot |
| SCR-W06 deferred by default | explicit MVP SHOULD pending PO | PO | before R3 commitment |

## 20. Principal Risks

Mobile OS background variability; POC datasets not representative; renderer fidelity/operability; shared contract churn becoming a bottleneck; schema collisions if multiple stories change the same aggregate; privacy leakage through logs/notifications/provider prompts; accidental coupling of confirmation to AI workers; Rule Pack legal interpretation drift; retention defaults chosen without policy owner; three-person review capacity becoming the real WIP constraint.

## 21. Remaining Product / Engineering Decisions

Only decisions that change MVP, UX, cost, security, architecture, or schedule remain:

1. Is SCR-W06 consolidated organization action reporting in Pilot MVP (P2) or immediately after pilot?
2. What default local retention period applies after server verification? Confirm after POC-1 and policy/legal review; 14 days is not yet a decision.
3. In OHADA_BOARD, are proxy/delegation limit violations blocking or warning, and which tenant/statute configuration owns the threshold?
4. Which representative device/OS matrix and pilot tenant data-classification policy define POC-1 acceptance?
5. Which lawful, consented meeting corpus and minimum metric thresholds authorize POC-3 production activation?

## 22. Quality Control Verdict

- No backend/frontend/mobile/AI mega-Epic: PASS.
- No story above 5 points / XL: PASS.
- Dependency graph cycle and unresolved-reference check: PASS via `tickets.py status`.
- Frontends proceed with contract fakes: PASS.
- POCs precede production commitments they condition: PASS.
- Walking Skeleton is early and end to end: PASS.
- Three developers have parallel J1 work: PASS.
- Tenant isolation/capabilities start in the first business slices: PASS.
- AI non-authoritative, deterministic documents, offline guarantee, and peripheral n8n: PASS by explicit contracts and gates.

Implementation readiness verdict: **READY WITH GATES** for the M0 pull only. R1 and later stories become READY individually under the Definition of Ready; any production story marked `requires_poc` remains NOT READY until its gate is accepted. This document does not authorize implementation to start automatically.

### Carlos Local BMAD Loop Queue

For Carlos's own implementation run, `CARLOS-LOOP-SCOPE.md` defines a local execution projection over the existing tickets: Core/Trust/Backend plus shared backend enablers, excluding Steve's Flutter, Jonas's React, and real mobile handoff work. It does not change canonical ticket ownership, dependency status, or POC decisions. The projection orders Carlos-owned predecessors before consumers; an explicit mock enables only the ticket's bounded contract-first slice. Current POC-gated production stories remain blocked. The dry-run dispatch count is a queue size, not a claim that the complete MVP is implementation-ready.

## 23. GitHub Coordination Mirror — Initial Pull

The BMAD repo-store tree remains the specification and dependency source of truth. GitHub issues are a small execution mirror, created only for the first assigned pull and the three explicit POC gates. All six are open/planned, not started; an assignee is a proposed lead, not permanent code ownership. Do not open all 95 issues or put six items simultaneously in progress.

| BMAD ticket | GitHub issue | Initial assignee | Pull condition |
|---|---|---|---|
| 1.1 workspace pins | [#1](https://github.com/Louiscarlos2508/reunitool/issues/1) | Carlos / DEV-A | J1 |
| 1.12 Flutter shell | [#2](https://github.com/Louiscarlos2508/reunitool/issues/2) | Steve / DEV-B | 1.1 accepted and merged into dev |
| 1.13 React shell | [#3](https://github.com/Louiscarlos2508/reunitool/issues/3) | Jonas / DEV-C | 1.1 accepted and merged into dev |
| 15.1 POC-1 capture | [#4](https://github.com/Louiscarlos2508/reunitool/issues/4) | Steve / DEV-B | 1.2 and 1.12 accepted/merged; then replaces #2 in WIP |
| 15.2 POC-2 documents | [#5](https://github.com/Louiscarlos2508/reunitool/issues/5) | Jonas / DEV-C | 1.16 accepted/merged; then replaces #3 in WIP |
| 15.3 POC-3 extraction | [#6](https://github.com/Louiscarlos2508/reunitool/issues/6) | Carlos / DEV-A | 1.16 accepted/merged and consented corpus ready; then replaces #1 in WIP |

Later GitHub issues are published at the pull/Ready boundary, with the BMAD reference, blocking predecessors, expected `story|spike|fix` branch, PR target `dev` and status, then assigned to the developer actually taking them. This preserves rotation and avoids a misleading mass-assignment of the full backlog.

## 24. Integration Waves and Branch Settings

A wave is about one principal Story per developer, plus an optional enabler/POC. Stories integrate asynchronously: via PR or, for Carlos, local loop merge to `dev`; then the team performs a short integration check on shared `dev` (migrations, contracts, Walking Skeleton, security regressions) and selects the next coherent wave. Do not wait for an entire Epic. Carlos's local dependencies require BMAD acceptance and code present on his local `dev`; team dependencies additionally require the commit on `origin/dev` with migrations/contracts available. The [read-only helper](../../_bmad/custom/check_delivery_dependencies.py) checks the remote team gate.

`dev` was created from validated `main` HEAD `bd254df`. GitHub repository metadata now reports `dev` as the default branch. Protection settings could not be inspected or changed because the connected integration lacks branch-administration access and local `gh` authentication is invalid. Milestones alone use `dev → main` release PRs; main hotfixes must be forward-ported to `dev`.
