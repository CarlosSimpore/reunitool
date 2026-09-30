---
type: epic
title: "Structured AI suggestions"
parent: delivery-reunitool-mvp
covers: [DEL-07]
after: []
risk: high
estimate: L
estimate_basis: entries
---

# Structured AI suggestions

## Description

Runs versioned structured extraction and narrative synthesis behind provider adapters, materializing only reviewable AIProcessingRuns and AISuggestions. Decisions, actions, and official data remain unreachable from the worker write path until an authenticated human command in Epic 8.

## Outcome

Versioned AI runs create only reviewable suggestions with abstention and provenance.

## Requirements

- AI-01 (DEL-07, FR-302, FIT-01): Decision candidates are `DRAFT_AI`/`UNCERTAIN`, evidence-bearing suggestions; an AI worker cannot insert or update confirmed Decisions.
- AI-02 (DEL-07, FR-303, EC-09, EC-10): Action candidates preserve missing owner/due date as `UNASSIGNED`/`NO_DUE_DATE`; an AI worker cannot insert or update ActionItems.
- AI-03 (DEL-07, FR-304): Per-agenda narrative drafts are versioned, provenance-linked, clearly AI-labelled, and remain human-editable draft content.
- AI-04 (DEL-07, POC Gate 3): Extraction exposes uncertainty and abstention, and the selected adapter meets the accepted precision/recall/false-positive/false-negative/provenance gate.
- AI-05 (DEL-07, INV-02): Every AIProcessingRun records provider/model, prompt/config version, input fingerprint, cost/latency, status, retry lineage, and supersession without overwriting human-confirmed work.

## Done when

1. Accepted POC-3 thresholds are encoded in a repeatable evaluation suite before the real extraction adapter is enabled.
2. Representative transcripts yield decision, action, and narrative suggestions with navigable EvidenceAnchors; ambiguous discussions abstain or remain `UNCERTAIN / NEEDS_REVIEW`.
3. Provider failure, invalid structured output, retry, duplicate job, superseded run, missing assignee/due date, and cross-tenant attempts are tested without authoritative side effects.
4. FIT-01 proves no AI execution context can directly mutate Decisions or ActionItems; prompt/config migrations are versioned and n8n owns no AI state.

## Boundaries

Included: AIProcessingRun, provider/prompt adapters, structured decision/action candidates, narrative drafts, abstention, provenance, retry and supersession. Excluded: ASR/transcript creation (Epic 6), human confirmation (Epic 8), deterministic fields, document publication, autonomous legal judgment, and provider selection outside POC-3.

## References

- parent — _bmad-output/delivery-reunitool-mvp/initiative-reunitool-mvp.md, DEL-07
- PRD — _bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md, FR-302-FR-304, EC-08-EC-10, NFR-203, POC Gate 3
- UX — _bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md, SCR-W03, sections 8-10
- architecture — _bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md, sections 12, 21, 24, 26 and FIT-01

## Entry dependencies and linked decisions

- Entry dependencies: 7.1 consumes fake 6.1; real 7.2 waits for POC-3 and 6.2; confirmation remains in Epic 8.
- UX surfaces: SCR-W03–W04 in `_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md`; visual semantics in `DESIGN.md`.
- Validated ADRs: ADR-01, ADR-08 in `_bmad-output/planning-artifacts/architecture/architecture-reunitool-2026-09-28/ARCHITECTURE-SPINE.md`.

## Multi-Agent Delivery Protocol

Every Story/spike in this Epic inherits [DEVELOPMENT-WORKFLOW.md](../DEVELOPMENT-WORKFLOW.md) and the repository-wide `AGENTS.md`. Before modifying code, the agent fetches `origin`, reads the canonical Story/Epic and all `after` dependencies, checks POC/DoR, verifies real predecessors are accepted and merged into `origin/dev` (or records the exact approved mock boundary), and creates/updates one ticket branch from current `dev`. Branch pattern: `story/<id>-<slug>` or `spike/<id>-<slug>` for POCs; PR base: **`dev`**.

Before handoff, the agent refreshes `dev`, checks concurrent migrations/shared contracts, runs Story and regression tests, updates the BMAD plan to at most `in-review`/`built`, pushes the ticket branch, opens a reviewed PR to `dev`, returns its URL and **stops**. No direct push to `dev`/`main`, self-merge or self-marked `done`. A downstream code dependency is satisfied only after human BMAD acceptance, PR merge into `dev`, and required migration/contract availability on `origin/dev`.

## Notes

- Decision: 2026-09-29 — Final entry is cleanup and integrated verification, not feature growth.
