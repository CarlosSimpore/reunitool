# Addendum au PRD: Reunitool

Ce document consigne les pistes d'implémentation exploratoires, les options architecturales écartées et les éléments de cadrage technique destinés aux phases d'**Architecture Technique** et de **Conception UX**.

---

## 1. Pistes d'Architecture Mobile (NON-NORMATIVE ARCHITECTURE CANDIDATE)

*Les technologies et paramètres ci-dessous constituent des options d'architecture candidates issues du Deep Recon. Ils ne sont pas des exigences normatives du PRD et seront arbitrés lors de la phase d'Architecture.*

### 1.1 Persistance Progressive Locale & Synchronisation
* **Segmentation Audio Candidate** : Découpage progressif en blocs autonomes de durée paramétrable (ex: 60 secondes) encodés dans un format compressé efficace (ex: Opus ou AAC-LC), assurant qu'un crash ou une interruption n'altère pas les données antérieures.
* **Moteur de Stockage Local Candidat** : Utilisation d'une base relationnelle embarquée (ex: SQLite avec abstraction Room sur Android / CoreData sur iOS) pour indexer les métadonnées de synchronisation (`chunk_id`, `session_id`, `index_sequence`, `statut_upload`, `tentatives`).
* **Gestionnaire d'Arrière-Plan Candidat** : Recours aux mécanismes de tâches différées de l'OS (`WorkManager` sur Android avec `ForegroundService`, `NSURLSessionUploadTask` en mode background sur iOS).

---

## 2. Modèle Déclaratif de Rule Pack (NON-NORMATIVE ARCHITECTURE CANDIDATE)

Exemple de structure déclarative pour un Rule Pack tel que `OHADA_BOARD` (liant les exigences des articles 454, 458 et 459 de l'AUSCGIE) :

```yaml
rule_pack_id: OHADA_BOARD
logical_version: "1.0"
governing_standard: "OHADA AUSCGIE (Articles 454, 458, 459)"
evaluation_checks:
  quorum:
    type: "RATIO_PRESENT_MEMBERS"
    legal_basis: "AUSCGIE Article 454"
    minimum_ratio: 0.50
    alert_message: "Quorum non atteint : la présence d'au moins la moitié des membres est requise pour délibérer valablement."
  bureau:
    required_roles:
      - "PRESIDENT"
      - "SECRETARY"
    legal_basis: "AUSCGIE Article 458"
  attendance_mentions:
    mandatory_fields:
      - "present_members"
      - "represented_members"
      - "absent_members"
      - "other_participants"
      - "telecom_incident_log"
    legal_basis: "AUSCGIE Article 458"
  signatures:
    minimum_signers: 2
    required_roles:
      - "PRESIDENT"
      - "DIRECTOR"
    substitute_rule: "En cas d'empêchement du président, signature par au moins deux administrateurs."
    legal_basis: "AUSCGIE Article 459"
```

---

## 3. Matrice des Capacités Découplées (`Role != Permission`)

Pour éviter de figer les autorisations dans les titres de postes, l'architecture implémentera une gestion par capacités discrètes :

```text
[Utilisateur] ──(appartient à)──> [Organisation]
     │
     └──(reçoit dans une Séance)──> [Rôle de Séance : ex. Secrétaire]
                                            │
                                            └──(octroie un Bundle par défaut)
                                                    ├── meeting.manage
                                                    ├── capture.control
                                                    ├── transcript.review
                                                    ├── decision.confirm
                                                    └── document.submit
```

---

## 4. Relations d'Évolution Métier

Pour concilier l'immutabilité d'un document officiel publié et l'évolution dynamique des décisions d'une organisation :

```mermaid
graph TD
    M1["Meeting Record 1 (PV v1.0 - Officiel Immuable)"]
    D1["Décision #1 : Budget projet X validé à 50M"]
    M1 --> D1
    
    M2["Meeting Record 2 (PV v1.0 - Séance ultérieure)"]
    D2["Décision #4 : Budget projet X porté à 70M"]
    M2 --> D2
    
    D2 -. "amends / supersedes" .-> D1
```

* Chaque artefact officiel reste figé dans son état historique certifié.
* Le graphe relationnel métier permet de reconstituer l'état de droit ou d'arbitrage à un instant $T$ sans jamais altérer rétroactivement le compte rendu de la réunion passée.
