---
title: "Product Brief: Reunitool"
status: draft
created: 2026-09-28
updated: 2026-09-28
author: Mary (Business Analyst) & Product Team
---

# Product Brief: Reunitool

## 1. Executive Summary

Reunitool est une plateforme unifiée de gestion du cycle de vie des réunions et séances structurées (physiques, virtuelles et hybrides). Le produit ne se positionne ni comme un simple générateur automatique de comptes rendus par IA, ni comme un substitut aux outils de visioconférence (Zoom, Teams, Google Meet). Il constitue la couche d'orchestration, de mémoire vérifiable et de suivi d'exécution située autour des séances.

Le cœur de la plateforme repose sur une entité métier pivot : le **Meeting Record**. Celui-ci formalise l'intégralité du cycle opérationnel :
$$\text{PLAN} \rightarrow \text{MEET} \rightarrow \text{CAPTURE} \rightarrow \text{STRUCTURE} \rightarrow \text{VALIDATE} \rightarrow \text{DOCUMENT} \rightarrow \text{EXECUTE} \rightarrow \text{REMEMBER} \rightarrow \text{PREPARE NEXT}$$

En appliquant une chaîne de confiance stricte — **DETECTED BY AI $\neq$ CONFIRMED BY HUMAN $\neq$ OFFICIAL / APPROVED** —, Reunitool garantit qu'aucune inférence algorithmique ne soit promue silencieusement en fait officiel, tout en fournissant une traçabilité probante reliant chaque décision et action à sa source d'origine.

---

## 2. Le Problème & La Réalité du Terrain

### 2.1 Le Problème Fondamental
Les organisations souffrent d'une rupture critique entre ce qui se discute en réunion, ce qui est formellement acté et ce qui est réellement exécuté :
1. **Lenteur et pénibilité de restitution** : La transcription brute et la rédaction de comptes rendus ou de procès-verbaux restent chronophages pour les secrétaires de séance.
2. **Laxisme de l'IA générative non supervisée** : Les outils d'enregistrement IA actuels résument sans discernement, gomment les réserves statutaires et peuvent inférer à tort des décisions non arrêtées.
3. **Mort des décisions dans les PV statiques** : Une fois exportés en PDF ou envoyés par courriel, les engagements et actions tombent dans l'oubli jusqu'à la séance suivante.
4. **Fragilité face aux conditions réelles** : Les outils existants supposent une connectivité permanente et un environnement acoustique idéal. Sur le terrain, les coupures réseau, les bruits de fond, la superposition des voix (*overlapping speech*) et l'impossibilité d'identifier formellement chaque voix avec un micro central font échouer les solutions naïves.

### 2.2 Alignement Stratégique : `Initial ICP != Domain Boundary`
* **ICP Initial (Terrain MVP)** : Les instances formelles de gouvernance et de pilotage opérationnel — Comités de Direction (CODIR), Conseils d'Administration, Comités de Projet, réunions administratives structurées et ateliers formels.
* **Frontière du Domaine Produit** : Le domaine s'étend à toute **séance structurée**. À terme, il englobe les panels, les conférences, les assemblées et les réunions publiques sans nécessiter de refonte du modèle fondamental.

---

## 3. Principes Fondateurs & Modèle de Domaine

### 3.1 Cœur Métier : Le *Meeting Record*
La transcription n'est pas le produit : elle n'est qu'un flux d'entrée parmi d'autres. Le *Meeting Record* regroupe les métadonnées de la séance, les présences, l'ordre du jour, les rôles, les sources de capture, les interventions horodatées, les notes humaines, ainsi que les décisions et actions rattachées à leur preuve (audio, timestamp, intervenant, document).

### 3.2 Invariance de Capture : `1 MeetingSession -> N CaptureSources`
Une session de réunion peut être alimentée par plusieurs sources : smartphone du secrétaire, micro de salle, ordinateur, ou fichiers importés.
* **Au MVP** : Une source active principale par espace physique. Possibilité d'importer des fichiers audio/vidéo ou des transcripts préexistants sur une timeline unifiée.
* **Arbitrage Visioconférence MVP** : Reunitool ne déploie aucun bot distant natif ni dépendance tierce type Recall.ai. La visio est gérée par import de fichier/transcript ou capture locale de l'audio système. Les passerelles temps réel (Zoom RTMS, Meet Media API, Teams Graph) restent des adaptateurs spécifiques (`CaptureSourceAdapter`) pour les versions ultérieures.

### 3.3 Continuum de Fonctionnement en Séance
Reunitool applique un principe cardinal :
> **« L'assistance en séance doit enrichir la capture, mais ne doit jamais devenir un prérequis à la réussite de celle-ci. »**

Le produit supporte trois modes opératoires continus :
* **PASSIVE** : Enregistrement pur (fail-safe offline sur mobile). La réunion est capturée sans aucune manipulation obligatoire en séance, et le traitement s'effectue a posteriori.
* **ASSISTED** : Le secrétaire ou gestionnaire de séance peut, à sa convenance et sans contrainte bloquante, poser des marqueurs, signaler une décision/action, changer le point d'ordre du jour actif ou noter une intervention.
* **FACILITATED** : Pour les séances nécessitant une forte orchestration (panels, grandes assemblées), la plateforme pourra gérer à terme les demandes de parole, files d'attente d'intervenants, votes ou modération de questions.

### 3.4 Attribution Hybride Contextuelle des Locuteurs
Le système exclut la biométrie vocale (dont les contraintes réglementaires de consentement et d'analyse d'impact ne sont pas justifiées au MVP) et s'appuie sur une attribution pragmatique :
* `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH` sont des états natifs et acceptés.
* L'attribution combine : proposition IA par diarisation acoustique non nominative, métadonnées de session, sélection manuelle en direct par le secrétaire, auto-présentation dans le flux audio, ou réattribution post-séance.

### 3.5 Concept de *Meeting Type* & *Rule Packs*
Le comportement d'une séance est paramétré par son `Meeting Type` (CODIR, BOARD, PROJECT_COMMITTEE, WORKSHOP, PANEL, CONFERENCE_SESSION) et peut être enrichi par des **Compliance / Governance Rule Packs** (ex: `OHADA_BOARD`, `INTERNAL_CODIR`, `PROJECT_COMMITTEE`) :
* Les Rule Packs définissent les mentions obligatoires, les règles de calcul de quorum, les modalités de scrutin et les contrôles de complétude requis.
* Le système assiste la préparation du document pour approbation et signature sans jamais se substituer à la validation juridique humaine.

---

## 4. Personas Cibles

### 4.1 Secrétaire / Gestionnaire de Séance (*Garant du Registre*)
* **Rôle** : Assistant(e) de direction, secrétaire général(e), PMO, chef de cabinet.
* **Objectif** : Capter fidèlement les débats, certifier les décisions sans stress, générer les documents officiels et auditables sans ressaisir l'intégralité des échanges.

### 4.2 Président / Autorité de Validation (*Le Décideur*)
* **Rôle** : Directeur Général, Président de séance, Directeur de département.
* **Objectif** : Arbitrer les décisions officielles, garantir la conformité des résolutions aux statuts, disposer d'une visibilité directe sur les arbitrages passés et les retards d'actions.

### 4.3 Porteur d'Action (*L'Exécutant*)
* **Rôle** : Responsable métier, cadre, chef de projet.
* **Objectif** : Recevoir des actions claires avec date d'échéance et accès immédiat au contexte dans lequel l'engagement a été pris ; mettre à jour son avancement sans friction.

### 4.4 Participant / Contributeur (*Le Membre Actif*)
* **Rôle** : Participant convoqué, intervenant ou invité.
* **Objectif** : Consulter l'ordre du jour et les pièces jointes préparatoires, être identifié correctement lors de ses interventions, accéder aux décisions validées et participer aux phases de consultation ou de relecture autorisées.

*(Note : Le modérateur/facilitateur de conférence constitue un persona secondaire rattaché aux extensions futures).*

---

## 5. Découpage du Périmètre (Scope Shielding)

### 5.1 Cœur de Domaine (Core Domain Invariants)
* Modèle d'état immuable du *Meeting Record*.
* Relation `1 MeetingSession -> N CaptureSources`.
* Chaîne de confiance stricte : `DRAFT_AI` $\rightarrow$ `CONFIRMED_HUMAN` $\rightarrow$ `OFFICIAL / APPROVED`.
* États réalistes `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH`.
* Continuum en séance : *Passive $\rightarrow$ Assisted $\rightarrow$ Facilitated*.
* Abstraction paramétrable `Meeting Type` et modularité des `Rule Packs`.
* Boucle de liaison inter-séances N $\rightarrow$ N+1.

### 5.2 Périmètre MVP (Focalisé sur l'ICP Gouvernance & Projets)
1. **Préparation** : Création de réunion, ordre du jour structuré, gestion des présences et rôles, types de réunion initiaux (CODIR, Comités projets, Réunions administratives).
2. **Capture & Session (Modes Passive & Assisted)** :
   * Enregistrement local sécurisé sur mobile (fail-safe offline, upload résilient par blocs, garantie : *une interruption réseau ne doit pas causer la perte de l'audio local sur un appareil supporté*).
   * Console web/mobile non-bloquante : horodatage, prise de notes, marquage facultatif en direct.
   * Importation d'enregistrements audio/vidéo et de transcripts externes.
3. **Ingestion & Assistance IA** :
   * Ingestion et transcription avec conservation des timestamps.
   * Détection et suggestion de décisions et d'actions (statut `DRAFT_AI`) avec possibilité explicite pour l'IA de s'abstenir en cas d'ambiguïté.
4. **Revue, Validation & Attribution Hybride** :
   * Interface de réconciliation pour le secrétaire : confirmation manuelle ou correction des suggestions IA (`CONFIRMED_HUMAN`).
   * Réattribution simple des locuteurs sur les passages clés (avec tolérance `SPEAKER_UNKNOWN`).
5. **Génération Documentaire 4D** :
   * 2 templates initiaux (Relevé de décisions synthétique et Compte Rendu / PV formel).
   * Séparation stricte : injection déterministe des données validées (présences, quorum, votes, dates) et génération supervisée du récit des débats.
   * Workflow d'approbation menant au statut `OFFICIAL / APPROVED` avec export PDF/DOCX propre.
6. **Registre d'Actions Focale Engagements de Séance** :
   * Champs d'action : responsable, description, échéance éventuelle, statut initial (`OPEN`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `CANCELLED`), contexte source, réunion d'origine.
   * Import automatique des actions ouvertes de la séance N à l'ordre du jour de la séance N+1.
   * *Exclusions MVP* : Sous-tâches, diagrammes de Gantt, dépendances complexes, kanbans de développement.

### 5.3 Post-MVP (V1.5 - V2)
* Source de secours et synchronisation de pistes audio multiples sans mixage destructif.
* Adaptateurs et plugins dédiés pour plateformes distantes (Meet, Teams, Zoom).
* Modes de facilitation avancés (demandes de parole, file d'attente d'intervenants).
* Recherche transversale assistée dans la mémoire organisationnelle (sur données structurées et sources vérifiées).
* Gestion fine de la confidentialité par point d'ordre du jour ou par document.

### 5.4 Extensions Futures (Modules Spécialisés)
* **Module Événements & Conférences** : Collecte des questions du public, modération, clustering IA de questions similaires, attribution aux panelistes.
* Réseau de microphones distribués avec beamforming logiciel (Swarm - sujet à R&D préalable).
* Vote électronique sécurisé et gestion automatisée du quorum statutaire complexe.
* Signature électronique certifiée (eIDAS / cadres légaux spécialisés).

### 5.5 Hors Périmètre (Out of Scope)
* Remplacement d'outils de visioconférence (aucun moteur WebRTC/streaming vidéo propriétaire).
* Outil de billetterie ou gestion logistique événementielle grand public.
* Remplacement de systèmes de GED d'entreprise ou de gestionnaires de tickets complexes (Jira/Asana).

---

## 6. Métriques Produit & Hypothèses à Valider

Les cibles opérationnelles sont formulées comme des **hypothèses à tester sur le terrain** :
1. **Gain de Temps Global** : *Hypothèse* — L'assistance Reunitool divise par au moins 2 le temps total consacré par le secrétaire entre la fin de séance et la publication de la première version diffusable.
2. **Précision d'Extraction IA** : *Hypothèse* — Au moins 70% des décisions et actions suggérées par l'IA sont jugées pertinentes et validées (avec ou sans ajustement mineur) par le secrétaire, avec un taux de faux positifs maîtrisé.
3. **Friction d'Usage en Séance** : *Hypothèse* — En mode *Assisted*, le secrétaire effectue moins de 10 interactions manuelles par heure sans que cela n'interrompe son écoute des débats.
4. **Continuité d'Exécution** : *Hypothèse* — Le rappel automatique des actions pendantes lors de la séance suivante augmente significativement le taux de traitement des engagements pris.
5. **Résilience Réseau** : *Exigence stricte* — Une coupure réseau ne doit provoquer aucune perte de l'enregistrement audio capturé localement sur les appareils supportés.
