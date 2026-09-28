# Addendum au PRD: Reunitool

Ce document consigne les détails techniques d'accompagnement, les options architecturales écartées et les éléments de cadrage destinés aux phases ultérieures d'**Architecture Technique** et de **Conception UX**.

---

## 1. Détails Techniques & Recommandations pour l'Architecture

### 1.1 Protocole de Résilience Audio Mobile
Pour satisfaire l'exigence `NFR-101` (*« Une coupure réseau ne doit pas provoquer de perte de l'enregistrement audio capturé localement sur un appareil supporté »*) :
* **Format d'enregistrement local** : Chunks de 60 secondes encodés en Opus ou AAC-LC (16 kHz ou 48 kHz mono), conteneurisés de façon autonome (chaque chunk doit être lisible indépendamment sans dépendre du header global d'un conteneur parent).
* **Base locale de synchronisation** : Table SQLite locale (`chunks`) contenant :
  * `chunk_id` (UUID)
  * `session_id` (UUID)
  * `sequence_index` (entier incrémental)
  * `file_path` (chemin sécurisé sandbox)
  * `duration_ms` (60 000 ms typique)
  * `upload_status` (`PENDING`, `UPLOADING`, `COMPLETED`, `FAILED`)
  * `retry_count` (entier)
* **Algorithme d'upload** : File d'attente d'arrière-plan utilisant `WorkManager` (Android) et `NSURLSessionUploadTask` en mode arrière-plan (iOS).

### 1.2 Structure Conceptuelle d'un Rule Pack
Un Rule Pack (ex: `OHADA_BOARD`) doit être structuré de manière déclarative pour permettre l'ajout futur de règles spécifiques sans recoder le moteur :

```yaml
rule_pack_id: OHADA_BOARD
version: "1.0"
governing_standard: "OHADA AUSCGIE (Articles 454, 458, 459)"
statutory_checks:
  quorum:
    type: "RATIO_PRESENT_MEMBERS"
    legal_basis: "AUSCGIE Article 454"
    minimum_ratio: 0.50 # Au moins la moitié des administrateurs présents
    warning_message: "Quorum non atteint : la présence d'au moins la moitié des membres est requise."
  bureau:
    required_roles:
      - "PRESIDENT"
      - "SECRETARY"
    legal_basis: "AUSCGIE Article 458"
  attendance_recording:
    mandatory_fields:
      - "present_members"
      - "represented_members"
      - "absent_members"
      - "other_participants"
      - "telecom_incident_log" # Consignation des éventuels incidents techniques
    legal_basis: "AUSCGIE Article 458"
  signatures:
    minimum_signers: 2
    required_roles:
      - "PRESIDENT"
      - "DIRECTOR" # Au moins un administrateur
    substitute_rule: "En cas d'empêchement du président, au moins deux administrateurs."
    legal_basis: "AUSCGIE Article 459"
```

---

## 2. Options Considérées et Justifications des Rejets

| Option Envisagée | Décision | Justification Documentée |
| :--- | :--- | :--- |
| **Bots Meet/Zoom/Teams en MVP** | **Rejetée** | Coût d'infrastructure disproportionné (machines virtuelles Windows pour Teams), instabilité de l'API Meet en Preview, risque de blocage par les administrateurs IT d'entreprises. Remplacé par l'import audio/transcript et la capture autonome. |
| **Intégrateur tiers Recall.ai** | **Rejetée** | Coût variable par minute rendant le modèle économique instable dès la phase pilote, et création d'une dépendance externe critique sur le cœur du service. |
| **Microphones distribués en swarm** | **Rejetée (R&D Future)** | La dérive d'horloge physique (*clock drift* de 5 à 50 ppm) désynchronise les flux audio de smartphones grand public, générant des artefacts destructeurs pour l'ASR sans algorithme lourd de compensation de phase. |
| **Biométrie vocale pour identification** | **Rejetée** | Donnée biométrique sensible soumise à des exigences réglementaires lourdes (RGPD Art. 9, Convention de Malabo Art. 14, CIL). Complexité non rentabilisée au MVP. |
| **Gestion de tâches type Jira/Gantt** | **Rejetée** | Reunitool s'arrête aux engagements de séance et à la boucle de continuité N $\rightarrow$ N+1. La gestion de projet opérationnelle relève d'outils spécialisés. |

---

## 3. Matrice de Traçabilité des Exigences

| Besoin Cadré (Product Brief / Recon) | Exigence Fonctionnelle PRD | Matrice d'États / Règle Associée |
| :--- | :--- | :--- |
| Entité pivot unifiée de gouvernance | **FR-101**, **FR-103** | Cycle de vie `Meeting Lifecycle` |
| Zéro perte audio en mobilité hors-ligne | **FR-201**, **FR-202**, **FR-203** | `NFR-101`, `NFR-102`, `NFR-103`, `POC-1` |
| Importation visio sans bot distant | **FR-204** | Ingestion audio / alignement transcript |
| Vérité et intégrité des décisions | **FR-302**, **FR-401** | `Truth Tiering` (`DRAFT_AI` $\rightarrow$ `CONFIRMED` $\rightarrow$ `OFFICIAL`) |
| Ancrage probant et lecteur synchronisé | **FR-402** | `NFR-301` (< 250 ms latence calage) |
| Tolérance d'attribution locuteurs | **FR-301**, **FR-403** | États `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH` |
| Documents statutaires 4D | **FR-501**, **FR-502** | Séparation Déterministe vs Narratif |
| Assistance à la conformité procédurale | **FR-503** | Modèle `Rule Pack` (OHADA / CODIR) |
| Verrouillage officiel et versions | **FR-601**, **FR-602** | Audit trail & immuabilité v1.0 |
| Continuité des décisions en séance | **FR-701**, **FR-702** | Boucle N $\rightarrow$ N+1 |
