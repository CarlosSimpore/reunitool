# Addendum au Product Brief: Reunitool

Ce document consigne les réflexions approfondies, contraintes techniques, enseignements du prototype n8n et arbitrages structurants issus de la phase initiale de Discovery.

---

## 1. Enseignements & Capitalisation sur le Prototype n8n

Le prototype basé sur n8n a permis de valider la faisabilité technique de plusieurs briques :
- Extraction audio $\rightarrow$ transcription IA.
- Génération automatisée de synthèses et comptes rendus par LLM.
- Intégration Google Drive et expédition de documents.
- Abandon lucide des canaux WhatsApp/Telegram pour les réunions formelles (inadéquation de sécurité, ergonomie de relecture inadaptée).

### Ce que n8n a révélé et ses limites en tant que backend :
1. **Absence d'état transactionnel fin** : n8n excelle dans le passage de payload de webhook en webhook, mais n'est pas conçu pour gérer les permissions dynamiques, les statuts de validation granulaires (`DRAFT_AI` $\rightarrow$ `CONFIRMED` $\rightarrow$ `APPROVED`), les locks de session concurrente ou les modifications en temps réel.
2. **Absence de modèle de données relationnel auditable** : Le *Meeting Record* requiert un modèle robuste avec intégrité référentielle (liens stricts entre interventions, décisions, actions, participants et pièces jointes).
3. **Expérience Offline impossible via simple webhook** : La résilience réseau sur le terminal mobile nécessite un stockage local embarqué (IndexedDB / SQLite local) avec synchronisation bidirectionnelle résiliente.
4. **Positionnement cible de n8n** : n8n doit être cantonné à un rôle de **moteur d'orchestration secondaire et de connecteurs asynchrones** (ex : déclenchement de webhooks externes, archivage batch sur Google Drive, synchronisations avec des outils tiers, notifications email), tandis que le cœur métier et la logique d'état doivent résider dans une API dédiée et sécurisée.

---

## 2. Analyse Approfondie du Modèle "Meeting Record" & Vérité Hybride

### 2.1 La Chaîne de Confiance (Truth Tiering)
Le principal risque d'un produit IA en réunion est l'adoption passive de fausses inférences.
Reunitool impose un modèle d'état immuable pour chaque affirmation :

```text
[OBSERVATION BRUTE] (Audio, Timestamp, Note brute)
        │
        ▼
[INFÉRENCE IA : DRAFT_AI] (ex: "Action possible pour M. X")
        │
        ├── (Rejet / Correction humaine)
        ▼
[CONFIRMATION : CONFIRMED_HUMAN] (Validé par le Secrétaire)
        │
        ▼
[OFFICIALISATION : APPROVED_OFFICIAL] (Signé/Approuvé par le Président / Instance)
```

### 2.2 Gestion Réaliste des Locuteurs en Milieu Réel
Les environnements réels interdisent les hypothèses simplistes :
- **Appareil $\neq$ Locuteur** : Dans une réunion, un participant peut passer son téléphone à son voisin pour qu'il s'exprime. L'identifiant de capture ne doit jamais être verrouillé rigidement à l'identité de l'orateur.
- **Support explicite des états ambigus** :
  - `SPEAKER_UNKNOWN` : Privilégier l'honnêteté du système plutôt qu'une attribution hasardeuse.
  - `OVERLAPPING_SPEECH` : Marquer les segments de cacophonie ou d'interruptions pour permettre au secrétaire d'arbitrer manuellement plutôt que de forcer une transcription hallucinée.
  - `SELF_INTRODUCTION` : Détection heuristique / IA des formules d'auto-présentation en conférence ("Je suis le Dr X...") pour suggérer la création dynamique d'une fiche intervenant, soumise à validation humaine.

---

## 3. Matrice des Capacités : Core MVP vs Post-MVP vs Futurs Modules

### Phase A : Core MVP (Focus Gouvernance & Réunions Standards)
- **Préparation** : Ordre du jour hiérarchique, convocations, attribution des rôles statutaires.
- **Séance Live** : Console secrétaire (marquage d'actions en direct, pointage de l'ordre du jour).
- **Audio & Offline** : Enregistrement local fail-safe sur application mobile, buffering local en cas de coupure, synchronisation automatique dès reconnexion.
- **Traitement & Validation** : Transcription horodatée, extraction assistée de décisions et d'actions, réconciliation visuelle par le secrétaire (`DRAFT_AI` $\rightarrow$ `CONFIRMED`).
- **Génération & Suivi** : Production de 2 gabarits officiels (Relevé de décisions court + Compte Rendu développé), registre des actions persistant, report des actions en retard sur la séance N+1.

### Phase B : Post-MVP (Collaboration Avancée & Hybridation)
- **Microphone Distribué & Demande de Parole** : File d'attente de prise de parole via l'application mobile, levée de main numérique, smartphone devenant micro actif temporaire.
- **Sources de Capture Multiples** : Consolidation d'une réunion unique alimentée simultanément par un micro de salle physique et un bot distant (Meet/Teams).
- **Permissions Fines & Confidentialité Granulaire** : Masquage de sections confidentielles d'ordre du jour ou de transcriptions selon le profil de l'utilisateur (droit d'en connaître).
- **Recherche RAG / Sémantique Hybride** : Recherche croisée sur la mémoire organisationnelle appuyée sur la base de données structurée (citations exactes et métadonnées) et non sur une recherche vectorielle aveugle.

### Phase C : Module Événementiel & Conférences (Optionnel / Découplé)
- Moteur de questions du public (soumission mobile, modération, clustering de questions similaires par IA, assignation à un paneliste).
- Ce module doit impérativement être conçu comme une extension optionnelle du moteur de séance pour ne pas alourdir l'application principale de gouvernance d'entreprise.

---

## 4. Analyse des Risques & Stratégies d'Atténuation

| Risque Identifié | Impact | Probabilité | Stratégie d'Atténuation |
| :--- | :--- | :--- | :--- |
| **Perte d'enregistrement par panne réseau** | Critique | Élevée | Enregistrement audio écrit directement sur le stockage local du périphérique avant tout streaming ; protocole de reprise sur coupure (*chunked local upload*). |
| **Hallucination de décisions critiques par l'IA** | Critique | Moyenne | Aucune décision ne peut devenir `CONFIRMED` ou `APPROVED` sans validation manuelle explicite du secrétaire ou de l'autorité compétente. |
| **Rejet par lourdeur d'usage en séance** | Élevé | Élevée | La console de séance doit pouvoir fonctionner en mode "zéro clic" (simple enregistrement passif) ou en mode "supervisé" selon la disponibilité du secrétaire. |
| **Complexité de sur-conception (Scope Creep)** | Élevé | Élevée | Isolation stricte du MVP : reporter les fonctionnalités de micro partagé, swarm audio et conférences en Post-MVP. |
| **Sensibilité et fuite de données confidentielles** | Critique | Faible à Moyenne | Chiffrement au repos et en transit, étanchéité multi-tenant par organisation, absence d'entraînement des modèles IA publics sur les données de réunion. |
