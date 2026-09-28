---
name: reunitool-architecture-spine
type: architecture-spine
purpose: build-substrate
altitude: system
paradigm: modular-monolith-hexagonal-async-workers
scope: "Reunitool End-to-End System: Mobile Capture, Web Workstation, Core Backend, Asynchronous Workers, AI Pipeline, Document Engine, Compliance Rule Packs"
status: final
created: 2026-09-28
updated: 2026-09-28
binds:
  - CAP-PLAN
  - CAP-MEET
  - CAP-CAPTURE
  - CAP-STRUCTURE
  - CAP-VALIDATE
  - CAP-DOCUMENT
  - CAP-EXECUTE
  - CAP-REMEMBER
  - CAP-PREPARE-NEXT
sources:
  - "_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/brief.md"
  - "_bmad-output/planning-artifacts/research/recon-reunitool-feasibility-2026-09-28/research.md"
  - "_bmad-output/planning-artifacts/prds/prd-reunitool-2026-09-28/prd.md"
  - "_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/EXPERIENCE.md"
  - "_bmad-output/planning-artifacts/ux-designs/ux-reunitool-2026-09-28/DESIGN.md"
companions: []
---

# Architecture Spine — Reunitool

## 1. Architecture Executive Summary

Reunitool est une plateforme d'autorité institutionnelle et d'intelligence opérationnelle régissant l'intégralité du cycle de vie des réunions et séances structurées :
$$\text{PLAN} \rightarrow \text{MEET} \rightarrow \text{CAPTURE} \rightarrow \text{STRUCTURE} \rightarrow \text{VALIDATE} \rightarrow \text{DOCUMENT} \rightarrow \text{EXECUTE} \rightarrow \text{REMEMBER} \rightarrow \text{PREPARE NEXT}$$

L'architecture est conçue pour concilier trois impératifs cardinaux :
1. **Résilience Opérationnelle Terrain (Offline-First)** : Captation mobile autonome et infaillible, tolérant le silence interactif, les coupures réseau complètes et les suspensions par l'OS sans perte de données.
2. **Intégrité Institutionnelle & Vérité Étagée (Truth Tiering)** : Séparation étanche entre les inférences algorithmiques non vérifiées (`DRAFT_AI`), les validations humaines (`CONFIRMED_HUMAN`) et les publications officielles scellées (`OFFICIAL_PUBLISHED`). Le LLM est strictement interdit de réécriture sur les données déterministes.
3. **Simplicité Opérationnelle MVP & Évolutivité** : Refus de la complexité distribuée prématurée d'une constellation de microservices. L'architecture adopte un **Monolithe Modulaire Hexagonal couplé à des Workers Asynchrones Spécialisés**, garantissant une cohérence transactionnelle ACID stricte (PostgreSQL 16+) tout en déchargeant les traitements lourds (audio, ASR, LLM, rendu documentaire).

---

## 2. Invariants Architecturaux & Principes Fondamentaux

L'architecture technique applique les invariants non-négociables suivants :

* **INV-01 (Meeting Record Aggregate)** : Le `Meeting Record` est l'agrégat logique pivot du domaine. La transcription n'est **jamais** la source unique de vérité.
* **INV-02 (Truth Tiering)** : `DRAFT_AI ≠ CONFIRMED_HUMAN ≠ OFFICIAL_PUBLISHED`. Le sous-système IA est non-autoritaire ; aucune suggestion algorithmique ne mute directement une entité métier officielle.
* **INV-03 (Capture Multi-Source)** : L'abstraction est structurellement `1 MeetingSession -> N CaptureSources`. Le système ne se couple pas aux APIs de visioconférence et gère `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH` comme des états légitimes.
* **INV-04 (Intégrité Déterministe Documentaire)** : **`LLM must not rewrite deterministic fields.`** Les présences, quorums, résultats de vote et mentions de bureau sont projetés directement du Meeting Record sans interpolation possible par l'IA.
* **INV-05 (Immutabilité des Publications)** : Un document `OFFICIAL_PUBLISHED` est figé et immuable dans l'historique. L'évolution de la réalité métier s'exprime exclusivement par des relations explicites : *supersedes*, *amends*, *corrects*, *revokes*.
* **INV-06 (Modèle d'Autorisation)** : `Role ≠ Permission`. Le contrôle d'accès repose sur des capacités granulaires (`meeting.create`, `document.approve`, etc.). L'Administrateur Organisation n'a pas accès implicite aux réunions confidentielles.
* **INV-07 (Rule Packs Versionnés & Sandboxés)** : Les vérifications de complétude procédurale (ex: `OHADA_BOARD @ v1.0`) reposent sur un DSL déclaratif sandboxed (sans exécution arbitraire de code) produisant des instantanés d'évaluation immuables (`RuleEvaluation`).
* **INV-08 (Frontière Périphérique n8n)** : n8n est cantonné aux intégrations sortantes (notifications, connecteurs tiers, archivage Drive) et ne détient **jamais** l'état autoritaire du domaine.

---

## 3. Contexte Système (System Context)

```mermaid
C4Context
    title Contexte Système Reunitool (Niveau 1)

    Person(sec, "Secrétaire de Séance", "Capture l'audio, annote en direct, réconcilie les décisions et prépare le PV")
    Person(pres, "Président / Dirigeant", "Examine les anomalies de conformité, approuve et publie les documents officiels")
    Person(act, "Porteur d'Action", "Consulte ses engagements et écoute les extraits audio sources")
    Person(admin, "Administrateur Org", "Gère les membres, modèles de séance et politiques de rétention")

    System(reunitool, "Plateforme Reunitool", "Monolithe Modulaire & Workers Asynchrones assurant la gouvernance du cycle de vie des réunions")

    System_Ext(asr, "Fournisseurs ASR / Diarisation", "OpenAI Whisper / Google Cloud Speech / Azure Speech")
    System_Ext(llm, "Fournisseurs LLM", "Anthropic Claude / OpenAI GPT / Google Gemini")
    System_Ext(storage, "Object Storage S3-Compatible", "MinIO (dev) / AWS S3 / Cloudflare R2")
    System_Ext(n8n, "Orchestrateur Périphérique n8n", "Connecteurs externes, webhooks, relances emails, synchronisation Drive")

    Rel(sec, reunitool, "Enregistre (Mobile), Réconcilie et Génère PV (Web)", "HTTPS / REST / SSE")
    Rel(pres, reunitool, "Contrôle complétude et Approuve (Web)", "HTTPS / REST")
    Rel(act, reunitool, "Met à jour ses actions (Mobile / Web)", "HTTPS / REST")
    Rel(admin, reunitool, "Configure les règles et habilitations (Web)", "HTTPS / REST")

    Rel(reunitool, storage, "Stocke chunks audio chiffrés, pièces jointes et PDF", "S3 API / Pre-signed URLs")
    Rel(reunitool, asr, "Transmet l'audio segmenté pour transcription", "gRPC / HTTPS")
    Rel(reunitool, llm, "Soumet les prompts d'extraction et de synthèse", "HTTPS REST")
    Rel(reunitool, n8n, "Déclenche des événements d'intégration sortants", "Webhooks HMAC")
```

---

## 4. Vue Conteneurs & Composants (Container Architecture)

Le système retient l'**Option B : Monolithe Modulaire avec Workers Asynchrones Spécialisés**.

```mermaid
graph TD
    subgraph Clients ["Surfaces Utilisateurs"]
        MOB["Application Mobile (Flutter / Dart)<br>• Moteur de capture local-first<br>• Base SQLite locale & Chunking<br>• Sync Worker en tâche de fond"]
        WEB["Station Web (React 19 + Vite + Tailwind)<br>• Workspace de Réconciliation 2 volets<br>• Lecteur audio synchronisé bi-directionnel<br>• Console d'approbation officielle"]
    end

    subgraph Ingress ["Point d'Entrée Sécurisé"]
        RP["Reverse Proxy / API Gateway<br>(Nginx / Traefik / Cloudflare)<br>• Terminaison TLS<br>• Rate Limiting & Auth Header Check"]
    end

    subgraph CoreBackend ["Reunitool Core Backend (Monolithe Modulaire TypeScript)"]
        API["API Layer (Fastify)<br>• REST Endpoints<br>• SSE Stream Engine (Progrès temps réel)<br>• Pre-signed URL Dispenser"]
        AUTH_MOD["Auth & Identity Module"]
        MEET_MOD["Meetings & Sessions Module"]
        TRUTH_MOD["Truth Tiering & Reconciliation Module"]
        DOC_MOD["Document Projection Engine"]
        RULE_MOD["Rule Pack Sandbox Evaluator"]
        AUDIT_MOD["Immutable Audit Logger"]
    end

    subgraph AsyncInfra ["Traitement Asynchrone Découplé"]
        REDIS["Message Broker & Queue (Redis / BullMQ)<br>• Files prioritaires : audio, asr, llm, docs"]
        WORKER_AUDIO["Media Worker (FFmpeg)<br>• Validation d'intégrité SHA-256<br>• Assemblage de chunks & normalisation"]
        WORKER_AI["AI Orchestration Worker<br>• Dispatch ASR / Diarisation multi-fournisseurs<br>• Extraction structurée & suggestions"]
        WORKER_DOC["Document Rendering Worker<br>• Assemblage AST 4D<br>• Génération DOCX & PDF déterministe"]
    end

    subgraph Persistence ["Persistance & Données"]
        PG[(Base Principale PostgreSQL 16+)<br>• Données relationnelles ACID<br>• Multi-tenancy RLS (tenant_id)<br>• JSONB pour structures IA & Rule Packs<br>• Tables d'audit append-only]
        S3[(Stockage Objets S3-Compatible)<br>• Buckets compartimentés par tenant<br>• Fichiers audio bruts, segments, documents]
    end

    subgraph External ["Périphérie d'Intégration"]
        N8N_EXT["Instance n8n Dédiée<br>• Relances e-mails / Slack<br>• Export Google Drive / OneDrive"]
    end

    MOB -->|Upload Chunks & Sync Métadonnées| RP
    WEB -->|Navigation, Réconciliation, Approbation| RP
    RP --> API

    API --> AUTH_MOD
    API --> MEET_MOD
    API --> TRUTH_MOD
    API --> DOC_MOD
    API --> RULE_MOD
    API --> AUDIT_MOD

    MEET_MOD --> PG
    TRUTH_MOD --> PG
    RULE_MOD --> PG
    AUDIT_MOD --> PG

    API -->|Enqueue Jobs| REDIS
    REDIS --> WORKER_AUDIO
    REDIS --> WORKER_AI
    REDIS --> WORKER_DOC

    WORKER_AUDIO --> S3
    WORKER_AUDIO --> PG
    WORKER_AI --> PG
    WORKER_DOC --> S3
    WORKER_DOC --> PG

    API -.->|Webhooks d'intégration signés| N8N_EXT
```

---

## 5. Découpage en Domaines & Bounded Contexts

Le système est découpé en **9 contextes délimités (Bounded Contexts)** au sein du monolithe modulaire :

```text
reunitool-backend/
├── src/
│   ├── modules/
│   │   ├── identity-access/       # Bounded Context 1 : Users, Orgs, Memberships, Capability Grants
│   │   ├── meeting-governance/    # Bounded Context 2 : Meeting Types, Meetings, Series, Agendas, Roles
│   │   ├── capture-session/       # Bounded Context 3 : MeetingSessions, CaptureSources, RecordingSegments, Local Manifests
│   │   ├── media-storage/         # Bounded Context 4 : MediaAssets, Object Storage Adapters, Pre-signed URLs, Checksums
│   │   ├── speech-transcript/     # Bounded Context 5 : Transcripts, Segments, SpeakerClusters, Diarization Adapters
│   │   ├── ai-intelligence/       # Bounded Context 6 : AIProcessingRuns, AISuggestions (Decisions/Actions candidates), Prompts
│   │   ├── truth-reconciliation/  # Bounded Context 7 : Decisions, Actions, EvidenceAnchors, Cluster Reassignment
│   │   ├── document-projection/   # Bounded Context 8 : Templates, DocumentProjections, DocumentVersions, Renderers
│   │   ├── compliance-rules/      # Bounded Context 9 : RulePacks, Versions, Evaluator, RuleEvaluations
│   │   └── audit-trail/           # Cross-Cutting : Immutable Audit Log (append-only)
│   └── shared/                    # Kernel partagé (Types de base, Result/Either, TenantContext, Cryptographie)
```

---

## 6. Modèle de Données Conceptuel (Core Domain Model)

```mermaid
erDiagram
    ORGANIZATION ||--o{ MEMBERSHIP : has
    USER ||--o{ MEMBERSHIP : belongs_to
    ORGANIZATION ||--o{ MEETING : owns
    ORGANIZATION ||--o{ RULE_PACK : defines

    MEETING ||--o{ MEETING_SESSION : executes
    MEETING ||--o{ AGENDA_ITEM : structures
    MEETING ||--o{ MEETING_PARTICIPANT : convenes
    MEETING_PARTICIPANT ||--o{ ATTENDANCE : records
    MEETING_PARTICIPANT ||--o{ PROXY_DELEGATION : delegates

    MEETING_SESSION ||--o{ CAPTURE_SOURCE : receives
    CAPTURE_SOURCE ||--o{ RECORDING_SEGMENT : persists
    RECORDING_SEGMENT ||--o{ MEDIA_ASSET : references

    CAPTURE_SOURCE ||--o{ TRANSCRIPT : produces
    TRANSCRIPT ||--o{ TRANSCRIPT_SEGMENT : contains
    TRANSCRIPT_SEGMENT ||--o{ SPEAKER_EVENT : attributes
    SPEAKER_CLUSTER ||--o{ SPEAKER_EVENT : groups

    MEETING_SESSION ||--o{ AI_PROCESSING_RUN : analyzes
    AI_PROCESSING_RUN ||--o{ AI_SUGGESTION : infers

    MEETING ||--o{ DECISION : formalizes
    MEETING ||--o{ ACTION_ITEM : tracks
    DECISION ||--o{ EVIDENCE_ANCHOR : justified_by
    ACTION_ITEM ||--o{ EVIDENCE_ANCHOR : justified_by

    MEETING ||--o{ DOCUMENT : produces
    DOCUMENT ||--o{ DOCUMENT_VERSION : publishes
    DOCUMENT_VERSION ||--o{ EXPECTED_SIGNATURE : requires
    DOCUMENT_VERSION ||--o{ RULE_EVALUATION : verifies

    RULE_PACK ||--o{ RULE_PACK_VERSION : releases
    RULE_PACK_VERSION ||--o{ RULE_EVALUATION : executes

    MEETING ||--o{ AUDIT_ENTRY : tracks_history
```

---

## 7. Modèle Meeting vs MeetingSession vs CaptureSource

L'architecture résout rigoureusement la distinction entre l'entité de gouvernance et l'exécution physique :

1. **`Meeting` (Contexte Métier & de Gouvernance)** :
   * Porte le titre, l'ordre du jour, la liste légale des participants convoqués, le type d'instance (`MeetingType`), le Rule Pack applicable, et les artefacts officiels publiés.
   * Reste unique, même si la réunion physique est suspendue, reprise le lendemain ou menée en mode hybride.
2. **`MeetingSession` (Séance d'Exécution Temporelle Réelle)** :
   * Représente une période continue d'enregistrement effectif sur une plage horaire (`started_at`, `ended_at`).
   * **Multi-sessions autorisé** : Si un conseil est interrompu puis rouvert l'après-midi, le `Meeting` associe $N$ `MeetingSession` successives sans dupliquer le dossier juridique.
   * Lors d'un crash mobile avec reprise immédiate, la session en cours peut être prolongée ou une sous-session rattachée.
3. **`CaptureSource` (Source de Captation Acoustique)** :
   * Abstraction polymorphe représentant un flux d'ingestion (`MOBILE_MIC`, `ROOM_MIC`, `IMPORTED_AUDIO`, `IMPORTED_TRANSCRIPT`, et futurs adaptateurs `ZOOM_RTMS`, `MEET_MEDIA`).
   * Règle structurelle : **`1 MeetingSession -> N CaptureSources`**. Pour le MVP, une session utilise généralement une source principale, mais le modèle supporte nativement l'ajout d'une source de secours ou d'un transcript importé sans rupture de schéma.

---

## 8. Modèle de Timeline Unifiée & Evidence / Provenance

Pour relier sans ambiguïté les décisions humaines aux débats oraux, le système met en œuvre un modèle temporel canonique :

### 8.1 Modèle Temporel
* **Horodatage Relatif Session (`session_time_ms`)** : Temps en millisecondes écoulé depuis le début de la session (`t = 0`). Utilisé comme référentiel universel pour caler l'audio, les segments de transcription et la tête de lecture de l'interface de réconciliation.
* **Horodatage Horloge (`wall_clock_utc`)** : Horodatage ISO-8601 UTC absolu de survenance de l'événement, stocké pour l'audit et la synchronisation multi-appareils.
* **Gestion des Gaps / Interruptions** : Tout intervalle incertain (ex: appel téléphonique ayant suspendu la capture) est modélisé comme une entité explicite `TimelineGap { start_ms, end_ms, reason: "OS_INTERRUPTION" }`. Le système n'interpole jamais de temps fictif.

### 8.2 Entité `EvidenceAnchor`
Une ancre de preuve n'est jamais stockée sous forme de simple chaîne textuelle isolée (`"00:23:14"`). C'est une entité relationnelle navigable :

```typescript
interface EvidenceAnchor {
  id: string; // UUIDv7
  meetingId: string;
  sessionId: string;
  captureSourceId: string;
  timeRange: {
    startMs: number;
    endMs: number;
  };
  transcriptSegmentId?: string; // Référence optionnelle au paragraphe textuel
  sourceExcerptText: string;    // Citation verbatim figée au moment de la liaison
  confidenceScore?: number;     // Indice de confiance d'alignement (0.0 - 1.0)
  attachedBy: "AI_SUGGESTION" | "HUMAN_OPERATOR";
  createdAt: string;            // ISO-8601 UTC
}
```

Une décision ou une action peut agréger plusieurs ancres de preuve (ex: proposition initiale de Mamadou + approbation du Président).

---

## 9. Architecture Mobile Offline-First & Moteur de Capture Résilient

La captation mobile est le maillon physique le plus vulnérable. L'architecture impose une stratégie **Local-First Déterministe** :

### 9.1 Mécanisme de Segmentation Progressive
1. **Écriture Locale Continue par Chunks** : Le flux audio micro est encodé localement en chunks indépendants (durée cible initiale : ~60 secondes, format standard non propriétaire AAC/Opus dans conteneur m4a/ogg).
2. **Manifest Local SQLite** : Chaque chunk est immédiatement persisté sur le stockage flash de l'appareil et enregistré dans une base SQLite locale avec son numéro d'index séquentiel, sa taille en octets, et son empreinte cryptographique `SHA-256`.
3. **Zéro Dépendance Réseau pour la Captation** : Le processus d'enregistrement local s'exécute dans un service de premier plan prioritaire de l'OS (Android Foreground Service avec notification persistante / iOS Audio Background Mode). L'absence de réseau ou le passage en mode avion ne perturbe en rien la boucle d'enregistrement locale.

### 9.2 Machine à États de Capture Mobile

```mermaid
stateDiagram-v2
    [*] --> IDLE : App lancée

    IDLE --> RECORDING_LOCAL : Start Meeting Now (Micro actif t=0)
    
    state RECORDING_LOCAL {
        [*] --> ChunkWriting
        ChunkWriting --> ChunkSealed : Segment ~60s atteint
        ChunkSealed --> ComputeHash : SHA-256 calculé
        ComputeHash --> SaveLocalManifest : Enregistré dans SQLite local
        SaveLocalManifest --> ChunkWriting : Segment suivant
    }

    RECORDING_LOCAL --> SUSPENDED_OS : Interruption OS (Appel entrant / Alerte)
    SUSPENDED_OS --> RECORDING_LOCAL : Fin d'appel / Reprise autorisée (Marque un TimelineGap)
    SUSPENDED_OS --> CLOSING_EMERGENCY : Batterie critique (<5%) / Mémoire saturée

    RECORDING_LOCAL --> SESSION_CLOSING : Action intentionnelle Hold-to-Stop (~2s)
    
    SESSION_CLOSING --> SYNC_PENDING : Manifest local scellé
    
    state SYNC_PENDING {
        [*] --> CheckNetwork
        CheckNetwork --> UploadingChunks : Réseau disponible
        CheckNetwork --> WaitingNetwork : Réseau absent (Reste en local)
        UploadingChunks --> VerifyChecksums : Téléversement par blocs idempotent
        VerifyChecksums --> SyncComplete : Chunks validés serveur
    }

    SyncComplete --> SESSION_SYNCED : Séance prête pour traitement serveur
    SESSION_SYNCED --> [*]
```

### 9.3 Reprise sur Incident (Crash Recovery)
Si l'application est brutalement tuée par l'OS (mémoire système saturée ou extinction imprévue) :
* Au redémarrage, l'application analyse le manifest SQLite local.
* Tous les chunks scellés jusqu'à la dernière minute sont intègres sur le stockage flash.
* L'écran affiche l'état `RECOVERY AVAILABLE` (*« Une séance précédente a été interrompue. 1h42 d'audio sont prêtes à être traitées »*) avec option de reprise ou de clôture directe.

---

## 10. Stratégie de Synchronisation (Media vs Données Structurées)

Pour éviter la complexité ingérable d'un moteur de synchronisation générique bidirectionnel, Reunitool applique une **stratégie scindée selon la nature des données** :

| Type de Flux | Propriété & Autorité | Stratégie de Synchronisation | Résolution de Conflits |
| :--- | :--- | :--- | :--- |
| **Media Audio (Chunks)** | Appareil Mobile émetteur | Téléversement par blocs direct vers Object Storage via Pre-signed URLs. Reprise sur interruption de transfert (*Resumable Upload*). Vérification serveur par hash `SHA-256`. | Idempotence absolue par `(sessionId, chunkIndex)`. Les doublons sont écrasés sans altération. |
| **Marqueurs & Notes Live** | Appareil Mobile émetteur | Envoi groupé par batch d'événements append-only horodatés dès reconnexion réseau. Clés d'idempotence UUIDv7 générées côté client. | Pas de conflit : flux append-only ordonné par `wall_clock_utc` et `session_time_ms`. |
| **Réconciliation & Métadonnées Métier** | Serveur Autoritaire | Mises à jour optimistes sur la station Web avec envoi immédiat à l'API Fastify. Verrouillage optimiste via champ `version` / `updated_at`. | Rejet avec code HTTP `409 Conflict` si la version a changé, obligeant l'interface à recharger l'état frais. |

---

## 11. Stockage Média & Cycle de Vie

Les flux audio et pièces jointes ne sont **jamais** stockés sous forme de BLOBs dans la base relationnelle PostgreSQL :
1. **Stockage Objets (Object Storage S3-Compatible)** :
   * Segregation logique par organisation : `s3://reunitool-media/{tenantId}/{meetingId}/{sessionId}/chunks/chunk_001.m4a`.
   * Chiffrement au repos (*Server-Side Encryption* SSE-S3 / SSE-KMS avec clés dédiées).
   * Accès restreint : Les clients Web et Mobile ne communiquent avec le bucket qu'au travers d'URLs pré-signées éphémères (validité : 15 minutes pour le téléversement, 60 minutes pour l'écoute en réconciliation).
2. **Base de Données de Métadonnées (PostgreSQL)** :
   * La table `media_assets` conserve : URI S3, tenantId, taille en octets, durée en millisecondes, codec, somme de contrôle SHA-256, statut d'intégrité, et horodatage de purge planifiée.
3. **Politique de Rétention & Purge Configurable** :
   * Possibilité pour chaque organisation de définir une durée de conservation des fichiers audio bruts post-approbation du PV officiel (ex: purge audio automatique 90 jours après publication du PV scellé, tout en conservant indéfiniment le PV et les métadonnées).

---

## 12. Pipeline de Traitement IA (Sous-système Non-Autoritaire)

Le sous-système IA est conçu comme un pipeline de suggestion asynchrone strictement délimité :

```mermaid
flowchart TD
    AUDIO_RAW[Chunks Audio Assemblés] --> ASR_DISPATCH[ASR & Diarization Dispatcher]
    ASR_DISPATCH --> ASR_PROV{Adaptateur Fournisseur}
    ASR_PROV -->|OpenAI Whisper| ASR_RUN[Transcription & Timestamps]
    ASR_PROV -->|Google Cloud Speech| ASR_RUN
    ASR_PROV -->|Azure Speech| ASR_RUN

    ASR_RUN --> TRANSCRIPT_STORE[Stockage Transcript & Clusters]
    
    TRANSCRIPT_STORE --> AI_DISPATCH[LLM Extraction Pipeline]
    AI_DISPATCH --> LLM_PROV{Adaptateur LLM}
    LLM_PROV -->|Anthropic Claude| AI_EXTRACTION[Inférence Structurée JSON]
    LLM_PROV -->|OpenAI GPT| AI_EXTRACTION
    LLM_PROV -->|Google Gemini| AI_EXTRACTION

    AI_EXTRACTION --> SUGGESTIONS[AI_SUGGESTION Table<br>Status: DRAFT_AI / UNCERTAIN]

    subgraph HumanReconciliation ["Revue Humaine Obligatoire (SCR-W03)"]
        SUGGESTIONS --> CARD_REVIEW[Revue Carte par Carte]
        CARD_REVIEW -->|Secrétaire Confirme| CONFIRMED_ENTITY[Entité Métier Confirmée<br>Status: CONFIRMED_HUMAN]
        CARD_REVIEW -->|Secrétaire Rejette| DISCARDED_ENTITY[Entité Écartée<br>Status: DISCARDED]
    end

    CONFIRMED_ENTITY --> PROJECTION_ENGINE[Projection Documentaire Déterministe]
```

### Règles d'Intégrité de l'IA :
* **Isolation du Run (`AIProcessingRun`)** : Chaque exécution conserve la trace intégrale de son contexte : version du modèle (ex: `claude-3-5-sonnet-20241022`), version du prompt, empreinte des segments de transcript en entrée, température, coût en tokens et durée.
* **Absence d'Effet de Bord Direct** : Aucune sortie du worker IA n'écrit directement dans les tables `decisions` ou `action_items`. Tout résultat est matérialisé sous forme de `ai_suggestions` étiquetées `DRAFT_AI` ou `UNCERTAIN / NEEDS_REVIEW`.
* **Idempotence des Runs** : Une ré-exécution de l'analyse IA crée un nouveau `AIProcessingRun` horodaté marquant le run précédent comme `SUPERSEDED`, sans écraser les validations humaines déjà opérées par le secrétaire.

---

## 13. Moteur Documentaire & Séparation Déterministe (4D Engine)

Le moteur documentaire applique une scission nette entre les deux natures de contenu d'une séance :

```mermaid
graph LR
    subgraph MeetingRecordSource ["Meeting Record Validé"]
        DET_DATA["Données Déterministes Factuelles<br>• Présences & Quorum calculé<br>• Rôles du Bureau légal<br>• Résultats des Scrutins de vote<br>• Résolutions ratifiées"]
        NARR_DATA["Récit des Débats Assisté par IA<br>• Synthèse narrative des échanges<br>• Éditée et approuvée par le secrétaire"]
    end

    subgraph DocumentEngine ["Moteur Documentaire Reunitool"]
        PROJ["Document Projection Model<br>(Structure Normalisée Intermédiaire)"]
        TEMPL["Document Template (4D)<br>1. Presentation (CSS/Styles)<br>2. Structure (Sections/Ordre)<br>3. Data Mapping (Bindings)<br>4. Generation Rules (Conditions)"]
        RENDERER["Document Renderer<br>(docx-templates / Typst / Weasyprint)"]
    end

    subgraph Artifacts ["Artefacts Officiels Produits"]
        DOCX_OUT["Document Éditables (.docx)"]
        PDF_OUT["Document Officiel (.pdf / PDF/A-2b)<br>Empreinte SHA-256 calculée"]
    end

    DET_DATA -->|Injection Directe Sans LLM| PROJ
    NARR_DATA -->|Injection du Récit Validé| PROJ
    PROJ --> RENDERER
    TEMPL --> RENDERER
    RENDERER --> DOCX_OUT
    RENDERER --> PDF_OUT
```

* **Principe d'Immutabilité des Versions** :
  * La publication officielle crée une entité `DocumentVersion { versionNumber: "v1.0", sha256Hash: "...", status: "OFFICIAL_PUBLISHED" }`.
  * Le fichier PDF généré est scellé dans le stockage objet en lecture seule.
  * Si une rectification ultérieure s'impose, le système interdit la modification sur place et exige la création d'un document rectificatif formel lié par une relation `corrects` ou `supersedes`.

---

## 14. Moteur de Compliance Rule Packs (DSL Déclaratif Sandboxé)

Les exigences légales et procédurales (ex: règles de tenue de conseil selon l'Acte Uniforme OHADA sur les sociétés commerciales) sont implémentées sous forme de **Rule Packs déclaratifs versionnés** :

### 14.1 Spécification du DSL Sandboxed
* Format : JSON-Logic étendu ou YAML structuré.
* **Sécurité absolue** : Aucune exécution arbitraire de code (`eval` proscrit). L'évaluateur est une fonction pure déterministe qui prend en entrée le `Meeting Record Snapshot` et renvoie un arbre de validation.
* Versionnage immuable : `OHADA_BOARD @ v1.0`. Si la loi change ou si une version `v1.1` est publiée, les séances tenues sous `v1.0` conservent leur évaluation historique sans altération.

### 14.2 Structure d'Évaluation
```typescript
interface RuleEvaluation {
  id: string; // UUIDv7
  meetingId: string;
  rulePackName: "OHADA_BOARD";
  rulePackVersion: "v1.0";
  evaluatedAt: string; // ISO-8601 UTC
  evaluatorVersion: string;
  overallStatus: "PASSED" | "WARNINGS" | "FAILED";
  checks: Array<{
    ruleId: "ART_454_QUORUM";
    title: "Vérification du Quorum Statutaire";
    legalReference: "OHADA AUSCGIE Art. 454";
    severity: "BLOCKING" | "WARNING" | "INFO";
    status: "PASSED" | "FAILED" | "NOT_APPLICABLE";
    observedValue: { presentMembers: 6, totalMembers: 8, requiredRatio: 0.5 };
    message: "Quorum atteint : 6 administrateurs présents sur 8 (minimum requis : 50%).";
  }>;
}
```

---

## 15. Architecture d'Autorisation (`Role != Permission`)

Reunitool implémente un système d'autorisation granulaire par capacités (*Capability-Based Scoped Access*) :

```text
User ──(Membership)──> Organization ──(Grants)──> Capabilities
                         │
                         └──(MeetingAssignment)──> Scoped Context
```

### 15.1 Baseline des Capacités Granulaires
* `meeting.create` : Créer et planifier une nouvelle instance de réunion.
* `meeting.manage` : Modifier l'ordre du jour, les pièces jointes et les participants.
* `capture.control` : Démarrer, suspendre ou clôturer l'enregistrement audio.
* `transcript.review` : Accéder à l'espace de réconciliation et corriger les attributions.
* `decision.confirm` : Transformer une suggestion IA en décision ratifiée.
* `document.submit` : Soumettre un projet de procès-verbal pour revue.
* `document.approve` : Approuver et publier la version officielle du document.
* `action.update_own` : Mettre à jour le statut de ses propres actions assignées.
* `action.manage_all` : Réassigner, modifier ou clôturer les actions de l'organisation.
* `rule_pack.manage` : Activer et paramétrer les versions de Rule Packs.
* `audit.read` : Consulter la piste d'audit immuable des événements.

### 15.2 Règle de Sécurité Confidentielle
* **Isolation de l'Administrateur** : Un utilisateur disposant du rôle `Org Admin` possède les droits d'administration de l'organisation (gestion des membres, facturation, modèles globaux), mais **ne dispose pas implicitement de la capacité de lecture sur les réunions confidentielles (CODIR, CA)** pour lesquelles il n'a pas reçu d'assignation explicite.

---

## 16. Stratégie Multi-Tenancy & Isolation des Données

* **Approche Retenue pour le MVP** : **Isolation par Ligne avec Row-Level Security (RLS) PostgreSQL**.
  * Chaque table métier possède une colonne obligatoire non nulle `tenant_id: UUID`.
  * La politique PostgreSQL RLS est activée sur toutes les tables : `CREATE POLICY tenant_isolation_policy ON meetings USING (tenant_id = current_setting('app.current_tenant_id')::uuid)`.
  * La couche API Fastify initialise systématiquement la variable de session PostgreSQL via une transaction enveloppante basée sur le JWT authentifié du membre.
* **Trajectoire d'Évolution Enterprise** :
  * Architecture préparée pour permettre une migration vers des schémas dédiés (`Schema-per-Tenant`) ou des bases isolées pour les déploiements étatiques ou grands comptes bancaires exigeant une ségrégation physique complète des bases.

---

## 17. Audit & Gestion des Versions (Artefacts Historiques vs Évolution Métier)

* **Table `audit_entries` Immuable (Append-Only)** :
  * Toute mutation d'état critique (confirmation d'arbitrage, correction d'orateur, soumission documentaire, approbation de version officielle, changement de statut d'action) génère une entrée d'audit infalsifiable.
  * Structure : `(id, tenant_id, entity_type, entity_id, action, actor_user_id, client_ip, before_payload, after_payload, occurred_at)`.
  * Interdiction stricte de clauses `UPDATE` ou `DELETE` sur la table d'audit via trigger PostgreSQL bloquant.
* **Relations d'Évolution Métier** :
  * Pour refléter l'évolution légale de la réalité sans détruire l'histoire passée, les entités `DocumentVersion` et `Decision` portent des liens sémantiques explicites :
    * `supersedes` : Remplace intégralement l'entité précédente.
    * `amends` : Modifie ponctuellement certaines clauses d'une résolution antérieure.
    * `corrects` : Rectifie une erreur matérielle formelle.
    * `revokes` : Annule avec effet immédiat une décision passée.

---

## 18. Politique de Rétention & Cycle de Vie des Données

Le système formalise un modèle de politique de rétention configurable par organisation :

* **Entité `RetentionPolicy`** :
  * Paramètres distincts :
    * `localMediaRetentionDays` : Durée de maintien des fichiers audio sur le terminal mobile post-synchronisation (cible indicative : 14 jours, ajustable).
    * `serverAudioRetentionDays` : Durée de maintien des fichiers audio maîtres sur l'object storage après publication du PV officiel (ex: 90 jours, 365 jours, ou indéfini).
    * `draftSessionPurgeDays` : Délai de purge des brouillons de séances abandonnés non finalisés (ex: 30 jours).
    * `officialDocumentRetention` : Fixé à `PERMANENT` par défaut (les PV publiés officiels ne sont jamais détruits automatiquement).
* **Moteur de Purge Planifié (Purge Worker)** :
  * Tâche de fond asynchrone quotidienne évaluant les politiques de rétention.
  * Toute purge physique de média audio est consignée dans la piste d'audit avec mention de l'identifiant du fichier, de sa date d'expiration et de son hash SHA-256 d'origine.
  * Support natif du mécanisme de `Legal Hold` (gel juridique suspendant toute purge planifiée sur un dossier en cas de contentieux).

---

## 19. Frontière d'Intégration & Position de l'Orchestrateur n8n

Pour préserver l'intégrité transactionnelle et la cohérence de l'architecture, la frontière entre Reunitool Core et n8n est hermétiquement verrouillée :

```mermaid
graph LR
    subgraph CoreDomain ["Reunitool Core (Source de Vérité)"]
        CORE_API["Core API & Events<br>• Gère l'état autoritaire<br>• PostgreSQL ACID<br>• Émet des Webhooks signés HMAC"]
    end

    subgraph IntegrationGateway ["n8n Integration Engine (Périphérie)"]
        N8N_IN["Webhook Trigger"] --> N8N_ROUTER{Routeur d'Intégration}
        N8N_ROUTER -->|Notification| NOTIF_FLOW["Relances Email / Slack"]
        N8N_ROUTER -->|Archivage Externe| DRIVE_FLOW["Export Google Drive / OneDrive"]
        N8N_ROUTER -->|Calendrier| CAL_FLOW["Sync Convocations Google/Outlook"]
    end

    CORE_API -->|POST /webhooks/meeting-published| N8N_IN
```

### Règle d'Or n8n :
> **« n8n MUST NOT own authoritative state. »**
* n8n n'a jamais d'accès direct en lecture/écriture à la base de données PostgreSQL de Reunitool.
* n8n ne prend aucune décision métier, n'exécute aucune règle de conformité et ne gère aucune session d'enregistrement.
* Il intervient uniquement comme **passerelle périphérique de commodité** pour brancher des connecteurs tiers sans alourdir le noyau produit.

---

## 20. Stratégie d'API & Approche Temps Réel

* **API Principale : REST JSON Structurée** :
  * Conception par ressources orientée cas d'usage (`/api/v1/meetings/{id}/sessions`, `/api/v1/sessions/{id}/chunks`, `/api/v1/reconciliation/{meetingId}/cards`).
  * Enveloppes d'erreurs normalisées RFC-7807 (Problem Details).
  * Clés d'idempotence requises sur les requêtes sensibles (`Idempotency-Key: UUIDv7`).
* **Temps Réel : Server-Sent Events (SSE)** :
  * Pour la diffusion unidirectionnelle du progrès des tâches longues : progression de téléversement des chunks, état d'avancement du processing ASR, statut d'extraction LLM, et disponibilité du document généré (`GET /api/v1/meetings/{id}/events/stream`).
  * Plus simple, plus résilient aux pare-feux d'entreprise et moins coûteux que des connexions WebSocket bidirectionnelles permanentes au stade MVP.

---

## 21. Architecture de Sécurité & Confidentialité

* **Chiffrement de Bout en Bout** :
  * En transit : TLS 1.3 obligatoire sur tous les points d'entrée.
  * Au repos : PostgreSQL chiffré via LUKS / TDE cloud ; Buckets S3 chiffrés avec rotation de clés.
* **Téléchargement & Téléversement Sécurisés** :
  * Aucun flux audio ne transite en clair par le serveur d'API applicatif. L'application mobile téléverse directement vers S3 via des URLs pré-signées éphémères signées avec contrainte sur le hash `SHA-256`.
* **Cloisonnement des Données Fournisseurs IA** :
  * Accords contractuels stricts de non-apprentissage (*Zero Data Retention / Zero Model Training agreements*) imposés sur les APIs cloud LLM (Anthropic / OpenAI / Google Cloud).
  * Masquage ou hachage des métadonnées identifiantes sensibles dans les prompts d'analyse lorsque requis par le profil de sécurité du tenant.

---

## 22. Modes de Défaillance & Dégradation Élégante

| Scénario de Défaillance | Impact Système | Stratégie de Résilience & Dégradation Élégante |
| :--- | :--- | :--- |
| **Coupure réseau complète en réunion** | Téléversement cloud impossible | Capture locale mobile ininterrompue sur disque flash. Chunks scellés avec hash SHA-256. Téléversement automatique dès reconnexion. |
| **Suspension audio par l'OS (Appel entrant)** | Flux audio micro suspendu | Interception de l'interruption, écriture d'un marqueur `TimelineGap` explicite. Notification transparente du secrétaire sans crash. |
| **Indisponibilité du Fournisseur ASR / LLM** | Analyse IA différée | Le Meeting Record et l'audio brut restent accessibles immédiatement. Le job de transcription est mis en file d'attente avec retry exponentiel (backoff). Le secrétaire peut démarrer une revue manuelle sur l'audio brut sans attendre l'IA. |
| **Échec du moteur de rendu documentaire** | PDF indisponible temporairement | Les données de la réunion et la projection structurée sont intactes dans PostgreSQL. Ré-exécution isolée du worker de rendu avec journalisation détaillée. |
| **Panne de l'orchestrateur n8n** | Intégrations externes en pause | Aucun impact sur le cœur Reunitool. Les réunions continuent d'être enregistrées, réconciliées et approuvées normalement. Les webhooks d'intégration sont stockés dans la file d'attente pour replay dès restauration. |

---

## 23. Topologie de Déploiement & Environnements

```mermaid
graph TD
    subgraph CloudVPC ["VPC Privé Sécurisé (Cloud Souverain / Hyperscaler)"]
        subgraph PublicSubnet ["Sous-Réseau Public (DMZ)"]
            LB["Application Load Balancer<br>TLS 1.3 / WAF / DDoS Mitigation"]
        end

        subgraph PrivateAppSubnet ["Sous-Réseau Applicatif Privé"]
            API_INST["API Nodes (Stateless Fastify Containers)<br>Auto-scaling horizontal"]
            WORKER_INST["Async Worker Nodes (BullMQ Task Runners)<br>Auto-scaling basé sur la profondeur des files"]
        end

        subgraph PrivateDataSubnet ["Sous-Réseau Données Privé"]
            PG_CLUSTER["PostgreSQL 16+ Primary & Read Replica<br>Volume chiffré / Backup automatique"]
            REDIS_CLUSTER["Redis Cluster (In-Memory Queue & Cache)"]
        end

        subgraph StorageLayer ["Object Storage Privé"]
            S3_BUCKETS["S3 Bucket Compartimenté<br>Accès direct par Pre-signed URLs"]
        end
    end

    LB --> API_INST
    API_INST --> PG_CLUSTER
    API_INST --> REDIS_CLUSTER
    WORKER_INST --> REDIS_CLUSTER
    WORKER_INST --> PG_CLUSTER
    WORKER_INST --> S3_BUCKETS
```

### Matrice des Environnements
1. **Local Dev** : Docker Compose orchestrant PostgreSQL 16, Redis, MinIO (S3 mock), et le mock n8n.
2. **Test / CI** : Environnement éphémère exécutant les tests unitaires de domaine, les tests de Rule Packs et les tests d'intégration avec base PostgreSQL isolée.
3. **Staging** : Miroir exact de production avec données anonymisées, permettant la validation des POCs et des tests de performance.
4. **Production** : Cluster conteneurisé haute disponibilité avec base PostgreSQL répliquée, chiffrement des volumes et sauvegardes horaires.

---

## 24. Stratégie d'Observabilité & Métriques

L'architecture sépare nettement l'**audit métier institutionnel** de l'**observabilité technique** :

* **Traces & Logs Techniques Structurés** :
  * Format JSON structuré (`Pino` / `OpenTelemetry`).
  * Propagation systématique d'un `Trace-Id` / `Correlation-Id` entre l'API, les files BullMQ et les Workers asynchrones.
* **Métriques Métier & Performance Système** :
  * Taux de succès des téléversements de chunks audio par type d'appareil.
  * Latence de bout en bout du pipeline ASR / Diarisation (durée audio traitée vs temps de calcul).
  * Consommation de tokens LLM et coût estimé par heure de réunion.
  * Taux d'acceptation humaine des suggestions IA dans l'espace de réconciliation (indicateur de qualité du prompt).

---

## 25. Stratégie de Test & Portes de Qualité (Test Strategy)

1. **Tests Déterministes des Rule Packs (Golden Suite)** :
   * Chaque règle du pack `OHADA_BOARD @ v1.0` (quorum, calcul de majorité, mentions de bureau) dispose d'un jeu de tests unitaires purs couvrant 100% des cas limites (quorum tout juste atteint, voix prépondérante du président en cas de partage, procurations multiples).
2. **Tests de Non-Régression Documentaire (Document Golden Tests)** :
   * Comparaison visuelle et structurelle des rendus DOCX et PDF générés à partir de fixtures de Meeting Records de référence pour interdire toute dérive de mise en page.
3. **Tests de Résilience Mobile & Capture** :
   * Tests automatisés sur émulateurs simulant la perte brutale de réseau en cours de réunion et la reprise sur incident après redémarrage forcé de l'application.
4. **Tests d'Isolation Multi-Tenant** :
   * Suite de tests de sécurité automatisés tentant d'accéder aux données d'un tenant B à partir d'un contexte de session du tenant A (vérification de l'étanchéité des politiques RLS PostgreSQL).

---

## 26. Dépendances des Portes de Validation (POC Gates)

L'architecture intègre les trois POCs identifiés comme des jalons réels de levée d'incertitude :

* **POC-1 : Capture Mobile Résiliente en Arrière-Plan** :
  * *Objectif* : Valider le maintien de l'enregistrement audio en arrière-plan écran verrouillé sur Android et iOS, mesurer le comportement réel lors d'un appel entrant, et calibrer la durée optimale de découpage des chunks (~60s).
  * *Statut architectural* : `PENDING POC-1 RESULTS`.
* **POC-2 : Moteur de Génération Documentaire Hybride** :
  * *Objectif* : Comparer expérimentalement la robustesse de templating DOCX (`docx-templates` vs Python `python-docx`) et la conversion PDF/A haute fidélité (`Typst` vs `Weasyprint`).
  * *Statut architectural* : `PENDING POC-2 RESULTS`.
* **POC-3 : Extraction Structurée & Taux d'Abstention IA** :
  * *Objectif* : Mesurer la précision de détection des décisions et actions sur des réunions orales réelles avec bruits de fond, et tester la capacité du modèle à s'abstenir plutôt que d'halluciner des consensus inexistants.
  * *Statut architectural* : `PENDING POC-3 RESULTS`.

---

## 27. Évaluation Comparative des Technologies

| Domaine | Options Analysées | Option Retenue | Justification Technique & Rationale Reunitool |
| :--- | :--- | :--- | :--- |
| **Backend Core** | • Python (FastAPI)<br>• Go<br>• TypeScript (Node.js/Fastify) | **TypeScript (Fastify)** | Type safety de bout en bout unifiée avec le Web, excellentes performances I/O asynchrones, écosystème riche pour la manipulation d'AST documentaire et l'orchestration JSON. |
| **Base Principale** | • PostgreSQL 16+<br>• MongoDB<br>• DynamoDB | **PostgreSQL 16+** | Cohérence transactionnelle ACID absolue, support natif de Row-Level Security (RLS) pour le multi-tenancy, flexibilité JSONB pour les structures semi-ouvertes de Rule Packs. |
| **Moteur Mobile** | • React Native<br>• Natif (Kotlin/Swift)<br>• Flutter (Dart) | **Flutter (Dart)** | Contrôle absolu sur le canvas de rendu d'onde audio, gestion supérieure des services d'arrière-plan (`audio_service`), robustesse du stockage SQLite local. |
| **File Asynchrone** | • RabbitMQ<br>• Apache Kafka<br>• Redis + BullMQ | **Redis + BullMQ** | Légèreté opérationnelle maximale pour le MVP, support natif des retries, backoff exponentiel, limitation de débit et ordonnancement sans complexité d'infrastructure Kafka. |
| **Rendu Docx/PDF** | • Pandoc<br>• LibreOffice headless<br>• docx-templates + Typst | **docx-templates + Typst/Weasyprint** | Rendu déterministe haute fidélité sans dépendance envers une suite bureautique lourde et instable en conteneur. |

---

## 28. Stack Technologique Recommandée

| Couche Système | Composant / Framework | Version Recommandée | Rôle dans l'Architecture |
| :--- | :--- | :--- | :--- |
| **Mobile Runtime** | Flutter / Dart | `Flutter 3.24+ / Dart 3.5+` | Application de capture terrain, console assistée, base SQLite locale |
| **Web Runtime** | React / Vite | `React 19 / Vite 5+` | Station de travail de gouvernance, réconciliation bi-directionnelle, Tailwind + shadcn |
| **Backend Core** | Node.js / Fastify / TS | `Node.js 22 LTS / Fastify 5+` | API métier modulaire, isolation RLS, streaming SSE, validation Zod |
| **ORM / Query Builder**| Prisma ou Kysely | `Kysely 0.27+ / Prisma 5+` | Accès typé à PostgreSQL avec support direct de l'injection RLS |
| **Base de Données** | PostgreSQL | `PostgreSQL 16.4+` | Entrepôt transactionnel central, JSONB, triggers d'audit, RLS |
| **Queue & Cache** | Redis / BullMQ | `Redis 7.2+ / BullMQ 5+` | Orchestration des tâches longues de transcription, IA et rendu PDF |
| **Stockage Média** | Object Storage (S3 API) | MinIO (Dev) / AWS S3 (Prod) | Stockage des segments audio chiffrés, pièces jointes et PDF officiels |
| **Traitement Audio** | FFmpeg | `FFmpeg 6.1+` | Concaténation des chunks, vérification des en-têtes et normalisation |
| **Intégrations** | n8n | `n8n 1.60+` | Passerelle périphérique de connecteurs (Drive, Gmail, Slack, Webhooks) |

---

## 29. Registre des Décisions d'Architecture (ADRs)

### ADR-01 — Style Architectural du Système
* **Contexte** : Reunitool doit gérer à la fois une logique métier relationnelle transactionnelle dense et des flux lourds de traitement de signaux audio et d'inférences IA.
* **Options évaluées** : A. Monolithe pur synchrone ; B. Monolithe Modulaire + Workers Asynchrones ; C. Microservices distribués.
* **Décision** : Retenir l'**Option B (Monolithe Modulaire + Workers Asynchrones BullMQ)**.
* **Conséquences** : Cohérence transactionnelle ACID préservée au sein d'une seule base relationnelle pour le cœur métier ; protection totale des threads d'API contre les saturations CPU/IO.
* **Alternatives rejetées** : Microservices rejetés en raison de la surcharge opérationnelle disproportionnée au stade MVP (gestion de transactions distribuées sagas, réseau instable, complexité de monitoring).

### ADR-02 — Stratégie de Persistance & Multi-Tenancy
* **Contexte** : Garantir l'étanchéité stricte des données entre organisations clientes sans multiplier les coûts d'infrastructure à l'amorçage.
* **Options évaluées** : A. Multi-tenancy par base distincte ; B. Multi-tenancy par schéma PostgreSQL ; C. Isolation par ligne (`tenant_id`) avec PostgreSQL Row-Level Security (RLS).
* **Décision** : Retenir l'**Option C (Isolation par ligne renforcée par RLS)**.
* **Conséquences** : Déploiement et migrations unifiés, garantissant une étanchéité au niveau du moteur SQL qui bloque toute fuite de données même en cas de bug applicatif dans une clause `WHERE`.
* **Réversibilité** : Les tables possédant nativement `tenant_id`, une migration ultérieure vers des schémas dédiés pour les comptes Enterprise reste aisée.

### ADR-03 — Gestion de la Captation Mobile Offline
* **Contexte** : Les réunions peuvent se dérouler en sous-sol, en zone blanche ou subir des coupures Wi-Fi inattendues.
* **Options évaluées** : A. Streaming WebRTC en continu vers le serveur ; B. Enregistrement d'un seul fichier continu uploadé à la fin ; C. Segmentation locale progressive en chunks (~60s) indexés en base SQLite locale.
* **Décision** : Retenir l'**Option C (Segmentation locale progressive & manifest SQLite)**.
* **Conséquences** : Tolérance intégrale aux pannes réseau ; en cas de décharge batterie ou de crash, seuls les derniers segments non scellés (< 60s) sont exposés.

### ADR-04 — Modèle d'Intégrité Déterministe Documentaire
* **Contexte** : Les procès-verbaux de comités de direction engagent la responsabilité juridique des administrateurs.
* **Options évaluées** : A. Génération du PV intégral par prompt LLM de bout en bout ; B. Séparation étanche : Projection Déterministe pour les faits légaux (présences, quorum, votes) + Récit assisté pour les débats.
* **Décision** : Retenir l'**Option B (Séparation Déterministe / Récit éditée)**.
* **Conséquences** : Élimination absolue du risque d'hallucination de l'IA sur les délibérations officielles et la composition du bureau.

### ADR-05 — Conception du Moteur de Rule Packs
* **Contexte** : Vérifier la complétude procédurale (ex: OHADA) sans introduire de vulnérabilités d'injection de code.
* **Options évaluées** : A. Code juridique codé en dur en TypeScript dans le backend ; B. Scripts dynamiques Python/JS interprétés côté serveur ; C. DSL déclaratif versionné sandboxed (JSON-Logic étendu).
* **Décision** : Retenir l'**Option C (DSL Déclaratif Sandboxé)**.
* **Conséquences** : Exécution purement déterministe et isolée sans aucun risque d'exécution de code arbitraire (`eval` proscrit) ; immutabilité absolue des audits d'évaluation.

### ADR-06 — Frontière Système de l'Orchestrateur n8n
* **Contexte** : Un prototype historique fonctionnait sur n8n, mais le produit final exige une rigueur transactionnelle et des garanties d'intégrité strictes.
* **Options évaluées** : A. Réutiliser n8n comme moteur de base de données et de workflow central ; B. Supprimer totalement n8n ; C. Cantoner n8n à la périphérie d'intégration sortante.
* **Décision** : Retenir l'**Option C (Passerelle périphérique n8n sans état autoritaire)**.
* **Conséquences** : Le cœur de domaine reste souverain et protégé, tout en capitalisant sur l'agilité de n8n pour les connecteurs tiers et notifications.

---

## 30. Gestion des Risques & Dette Technique

1. **Risque d'Agression par l'OS Mobile (Tueur de processus en arrière-plan)** :
   * *Mitigation* : Utilisation d'un Foreground Service natif sous Android et du mode AVAudioSession approprié sous iOS, couplés à des tests automatisés sur terminaux physiques lors du POC-1.
2. **Dérive de Latence sur les Traitements IA** :
   * *Mitigation* : Traitement asynchrone par BullMQ ; retour immédiat vers l'utilisateur via SSE ; découpage des gros audios en segments parallèles de transcription.
3. **Complexité du Moteur Documentaire DOCX/PDF** :
   * *Mitigation* : Validation impérative par le POC-2 avant de stabiliser les gabarits officiels ; utilisation d'un modèle de données intermédiaire (AST) agnostique du format final.

---

## 31. Décisions Ouvertes Soumises à Arbitrage

1. **Périmètre du Reporting Consolidé des Actions (`SCR-W06`)** : L'architecture supporte le modèle, mais son intégration dans le périmètre actif du MVP dépend de la décision Product Owner (MVP MUST vs MVP SHOULD).
2. **Durée de Rétention Mobile par Défaut** : Déterminer la durée exacte de maintien des segments audio sur la mémoire locale du smartphone après validation de la synchronisation serveur (proposition initiale : 14 jours).
3. **Plafonds de Procuration dans le Rule Pack OHADA** : Définir si la limitation statutaire (ex: 2 délégations maximum par mandataire) doit constituer une alerte bloquante ou un simple avertissement informatif lors du contrôle de quorum.

---

## 32. Critères d'Aptitude Architecturale (Fitness Functions)

Toute implémentation future devra respecter les tests d'aptitude automatisés suivants :

* **FIT-01 (Isolation des Sorties IA)** : Aucun appel SQL ne doit insérer directement dans les tables `decisions` ou `action_items` à partir du contexte d'un worker IA sans passer par la transition d'état `CONFIRMED_HUMAN` exécutée par une commande utilisateur authentifiée.
* **FIT-02 (Étanchéité Multi-Tenancy)** : 100% des tables applicatives métier doivent disposer de la colonne `tenant_id` et avoir la politique PostgreSQL RLS activée. Tout test unitaire d'accès inter-organisations doit échouer avec zéro résultat retourné.
* **FIT-03 (Immutabilité des Versions Publiées)** : Aucune requête SQL `UPDATE` ne doit être autorisée sur les enregistrements de la table `document_versions` dont le statut est `OFFICIAL_PUBLISHED` (protégé par trigger PostgreSQL).
* **FIT-04 (Autonomie du Mode Passif)** : La simulation d'un enregistrement complet de 2 heures en mode passif hors-ligne doit pouvoir être exécutée avec succès sans générer la moindre erreur d'interruption système.
