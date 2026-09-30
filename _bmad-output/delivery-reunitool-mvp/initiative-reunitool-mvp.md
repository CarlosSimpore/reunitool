---
type: initiative
title: "Reunitool Pilot MVP delivery"
parent: none
covers: [DEL-01, DEL-02, DEL-03, DEL-04, DEL-05, DEL-06, DEL-07, DEL-08, DEL-09, DEL-10, DEL-11, DEL-12, DEL-13, DEL-14, DEL-15]
after: []
assignee: ""
risk: high
estimate: XL
estimate_basis: entries
---

# Reunitool Pilot MVP delivery

## Description

Deliver the validated Reunitool MVP as a controlled sequence from shared contracts and explicit POC gates to a pilot-ready Meeting Record lifecycle. The initiative preserves offline capture, non-authoritative AI, deterministic documents, tenant isolation, capability-based permissions, immutable official history, and peripheral-only n8n.

## Outcome

Three developers can continuously deliver a demonstrable, secure path from meeting preparation through capture, evidence-backed human reconciliation, official publication, and N to N+1 action continuity without permanent layer ownership or late integration. Every AI-assisted Story follows a Story branch → reviewed PR → `dev` integration wave; only validated milestones progress from `dev` to stable `main`.

## Requirements

- DEL-01: Establish a short engineering foundation and executable shared contracts that unblock all three clients and services.
- DEL-02: Enforce organization tenancy, membership, scoped capabilities, confidentiality, and PostgreSQL RLS from the first business resource.
- DEL-03: Deliver the Meeting Record governance lifecycle, participants, attendance, agenda, series, and Start Meeting Now.
- DEL-04: Prove and deliver resilient offline-first mobile capture, recovery, observed states, assisted markers, and deferred sync.
- DEL-05: Ingest mobile uploads and imported audio, video, or transcript through integrity-checked MediaAssets.
- DEL-06: Produce timestamped transcripts and non-nominative speaker clusters with explicit UNKNOWN, overlap, failure, and retry states.
- DEL-07: Produce versioned, provenance-bearing AI suggestions that can abstain and never directly create confirmed Decisions or Actions.
- DEL-08: Let an authorized human reconcile suggestions, speakers, transcript, audio, evidence, and audit with preview and undo.
- DEL-09: Project deterministic Meeting Record facts and supervised narratives into stable DOCX/PDF document versions.
- DEL-10: Evaluate immutable, versioned, sandboxed Rule Packs, with OHADA_BOARD as seed data rather than hard-coded logic.
- DEL-11: Submit, review, approve, publish, correct, supersede, amend, or revoke official versions without mutating history.
- DEL-12: Track meeting commitments and propose open items into the next meeting without becoming a project-management suite.
- DEL-13: Audit critical mutations and apply configurable local/server retention and purge without blocking early delivery.
- DEL-14: Notify relevant users through in-app, email, and appropriate push channels while n8n remains non-authoritative.
- DEL-15: Resolve the three mandatory POC gates with measured results and collective decisions before production paths become READY.

## Done when

1. A pilot tenant completes the full Meeting Record lifecycle from authenticated preparation to OFFICIAL_PUBLISHED and N to N+1 action review.
2. The mobile support matrix approved from POC-1 completes a two-hour offline capture with verified recovery and no network-caused local audio loss.
3. AI outputs remain suggestions until an authorized human command confirms them, and every confirmed Decision or Action has navigable evidence.
4. Deterministic document fields match the approved Meeting Record snapshot and published versions reject in-place mutation.
5. Cross-tenant security tests, capability tests, critical audit checks, migration rehearsal, and the release end-to-end suite pass in CI and staging.
6. No P0/P1 defect or unresolved blocking POC gate remains for the pilot cohort.

## Boundaries

Capability and lifecycle boundaries inside one modular monolith plus specialized workers. Not microservices, conferencing bots, voice biometrics, microphone swarm, certified e-signature, GraphRAG, or general project management. Tracer path: authenticated tenant creates a meeting, starts/imports a session, attaches a source, runs a fake processing job, reviews a suggestion with evidence, generates a projection, and submits/approves a document.

- Touch point: n8n — outward notification and connector delivery only; owner: epic-notifications
- Touch point: S3-compatible storage — media and rendered artifacts behind presigned URLs; owner: epic-media-ingestion
- Touch point: ASR/LLM providers — adapters behind versioned ports; owners: epic-transcription and epic-ai-suggestions

## References

- product brief — _bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/brief.md
- research — _bmad-output/planning-artifacts/research/recon-reunitool-feasibility-2026-09-28/research.md
- prd — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md
- ux — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md
- design — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/DESIGN.md
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md
- baseline — commit f54c4a41d565cb6a507208651a10fff7b54e3628
- multi-agent delivery protocol — _bmad-output/delivery-reunitool-mvp/DEVELOPMENT-WORKFLOW.md, sections 1–11 and AI DEVELOPMENT AGENT CONTRACT

## Notes

- Decision: 2026-09-29 — Initial delivery leads are DEV-A Carlos for contracts/core, DEV-B Steve for mobile capture, and DEV-C Jonas for web/reconciliation; secondary ownership and rotation are mandatory.
- Decision: 2026-09-29 — `dev` is the permanent daily integration branch from validated `main`; every Story/POC uses a dedicated branch from current `dev`, reviewed PR into `dev`, required CI and cross-stream review. Milestones alone use `dev → main`.
- Decision: 2026-09-29 — A code dependency is available only after BMAD acceptance, PR merge into `dev`, and migration/contract presence on `origin/dev`; explicitly approved contract mocks permit bounded parallel work only. AI agents must fetch/pre-flight, sync/post-flight, open a PR, then stop without self-merging or marking done.
- Decision: 2026-09-29 — WIP limit is one primary story per developer plus one review/assist item total per developer; spikes are visible work.
- Decision: 2026-09-29 — Story points use 1/2/3/5 mapped to XS/S/M/L; any work larger than 5 must be split.
- Assumption: The git-backed BMAD store is the system of record until the team explicitly selects a hosted tracker.
- Source conflict: architecture .memlog.md AD-2 and AD-10 still mention PostgreSQL 16+ and Prisma/Kysely options; ARCHITECTURE-SPINE.md ADR-02, ADR-07, and Technology Baseline Refresh at f54c4a4 settle PostgreSQL 18 GA and Kysely 0.29.x. The latter governs these tickets.
- Source conflict: PRD FR-102 describes immediate real capture, while Walking Skeleton story 3.2 is a temporary fake session tracer. The POC-1-gated production capture story completes FR-102 before Alpha exit.
- Open question: PO must decide whether SCR-W06 organization-wide action reporting is Pilot MVP or P2 immediately after pilot.
- Open question: PO must set the default local retention period after POC-1 evidence; 14 days is only a proposal.
- Open question: PO/legal must classify OHADA proxy-limit violations as blocking or warning.
