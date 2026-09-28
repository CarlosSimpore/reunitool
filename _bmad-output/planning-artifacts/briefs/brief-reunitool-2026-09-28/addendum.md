# Addendum au Product Brief: Reunitool

Ce document consigne les réflexions approfondies, contraintes de modélisation, enseignements du prototype n8n et arbitrages structurants consolidés post-Deep Recon.

---

## 1. Distinction Fondamentale : `Initial ICP != Domain Boundary`

* **ICP Initial (MVP)** : Organes formels de gouvernance et de direction (CODIR, Conseils, Comités de projet, réunions administratives). Ce choix impose une rigueur maximale sur l'ordre du jour, les rôles, les présences, le formalisme des décisions et la traçabilité documentaire.
* **Domaine Produit Global** : Gestion et mémoire de **toute séance structurée**. Le domaine est conçu dès le départ pour accueillir sans rupture de modèle d'autres formats de séances (panels, conférences d'experts, consultations publiques, ateliers de travail collaboratifs).
* **Conséquence de conception** : Le concept de `Meeting Type` combiné aux `Compliance / Governance Rule Packs` permet d'activer sélectivement des modules comportementaux (ex: contrôle de complétude du quorum pour un conseil, ou modération de questions pour un panel) sans démultiplier les produits ou fragmenter la base de code.

---

## 2. Invariances Conceptuelles du Modèle Métier

### 2.1 Le *Meeting Record* comme Pivot Métier
Le *Meeting Record* est l'entité centrale qui agrège l'ensemble des éléments probants d'une réunion. Il n'est délibérément pas qualifié de "relationnel" ou "NoSQL" à ce stade : le choix de la technologie de persistance relève de l'architecture technique ultérieure.

### 2.2 Multi-Sources : `1 MeetingSession -> N CaptureSources`
Une session de réunion (`MeetingSession`) est une abstraction indépendante des canaux physiques ou virtuels qui l'alimentent.
* **MVP** : Une seule source audio active principale par espace physique. Possibilité d'importer plusieurs artefacts (fichiers audio, vidéo, transcripts) sur une timeline unifiée.
* **Post-MVP** : Gestion d'une source principale et d'une source de secours.
* **R&D Future** : Fusion acoustique simultanée de plusieurs smartphones (Swarm / beamforming), différée en raison de la dérive d'horloge physique (*clock drift*).

### 2.3 Continuum d'Intervention en Séance
Pour concilier les impératifs des réunions réelles où le secrétaire est parfois débordé ou absent, Reunitool refuse le clivage binaire "passif vs directif" et formalise un continuum :

```text
[PASSIVE]                               [ASSISTED]                                 [FACILITATED]
Enregistrement pur               Marqueurs facultatifs                     Orchestration dynamique
Post-traitement asynchrone       Notes, orateurs, décisions               Demandes de parole, file d'attente
(Zéro friction en séance)        (Aide au traitement sans blocage)         (Modération & grands groupes)
```

**Règle d'or de conception** :
> *« In-session assistance must enhance capture, never become a prerequisite for successful capture. »*
Le traitement et la production de documents doivent réussir même si aucune interaction n'a eu lieu pendant l'enregistrement.

### 2.4 Stratégie d'Identification Hybride Contextuelle des Locuteurs
La biométrie vocale étant exclue en raison des contraintes réglementaires (données biométriques) et de son coût d'intégration disproportionné au MVP, le système repose sur une combinaison de signaux pragmatiques :
1. **Tolérance native des inconnus** : `SPEAKER_UNKNOWN` est un état sain et normal.
2. **Gestion des chevauchements** : `OVERLAPPING_SPEECH` est horodaté et préservé pour arbitrage humain ultérieur, sans halluciner de faux dialogues.
3. **Diarisation acoustique non nominative** : Regroupement automatique par locuteur anonyme (`SPEAKER_01`, etc.).
4. **Métadonnées de session** : Rapprochement automatique avec la liste des participants convoqués.
5. **Pointage manuel en direct (Optionnel)** : Le secrétaire clique sur un participant pour associer l'orateur du moment.
6. **Heuristique d'auto-présentation** : Détection des formules d'introduction ("Bonjour, je suis X...") proposant la création ou l'association d'un intervenant.
7. **Correction a posteriori** : Réconciliation rapide sur la console web après la réunion.

---

## 3. Positionnement des Modules Post-MVP & Extensions Futures

### 3.1 Adaptateurs & Plugins Externes (Zoom, Teams, Meet)
* **Au MVP** : Aucune dépendance à un bot de réunion distant ou à un fournisseur d'API payant (Recall.ai). L'audio est ingéré par import de fichier/transcript ou capture locale du son de l'ordinateur.
* **Post-MVP** : Les connecteurs directs aux plateformes de visioconférence (Zoom RTMS, Meet Media API, Teams Graph) sont développés comme des adaptateurs d'entrée (`CaptureSourceAdapter`) distincts et modulaires.

### 3.2 Module Panels & Conférences (Extension Spécialisée)
La collecte, le regroupement thématique par IA et la modération de questions du public constituent une extension naturelle du moteur de séance.
* Ce module n'est pas un outil distinct, mais une déclinaison facilitée du cycle de séance.
* Il est expressément exclu du MVP pour préserver le focus opérationnel sur l'ICP de gouvernance.
* Les fonctionnalités de billetterie, de gestion de stands ou de streaming vidéo propriétaire sont classées définitivement **Hors Périmètre (Out of Scope)**.

---

## 4. Capitalisation sur l'Ancien Prototype n8n

| Domaine | Enseignement du Prototype | Décision Produit Reunitool |
| :--- | :--- | :--- |
| **Canaux de messagerie** | Tentative WhatsApp/Telegram inadaptée aux contextes formels. | Abandon confirmé : interfaces dédiées Web & Mobile sécurisées. |
| **Rôle de n8n** | Utile pour tester des enchaînements d'API et la transcription. | Rétrogradé au rang d'orchestrateur secondaire (webhooks, notifications, archivage). Le cœur métier aura son propre backend. |
| **Gestion d'état** | Manque de granularité sur les workflows de validation. | Implémentation native de la chaîne de confiance `DRAFT_AI` $\rightarrow$ `CONFIRMED_HUMAN` $\rightarrow$ `OFFICIAL / APPROVED`. |

---

## 5. Cadre Métrique & Hypothèses de Recherche

Les métriques produit sont posées comme des hypothèses d'apprentissage à mesurer dès le pilote MVP :

1. **Vitesse de publication utile** : Réduction constatée du délai moyen entre la fin d'une réunion et l'émission du premier document exploitable.
2. **Taux de fidélité des inférences** : Pourcentage de décisions et d'actions extraites par l'IA validées sans réécriture majeure par le secrétaire.
3. **Taux de faux positifs et abstention** : Capacité démontrée de l'IA à s'abstenir ou signaler une incertitude plutôt que d'inventer une décision en cas de débat ambigu.
4. **Persistance des actions** : Proportion d'actions issues d'une séance activement suivies, mises à jour ou clôturées avant ou pendant la séance suivante.
5. **Intégrité de capture terrain** : Une interruption réseau ne doit causer aucune perte de l'enregistrement audio capturé localement sur les terminaux mobiles supportés.
6. **Indice de charge mentale** : Mesure de l'effort perçu par le secrétaire lors de l'utilisation de la console en séance (mode *Assisted*).
