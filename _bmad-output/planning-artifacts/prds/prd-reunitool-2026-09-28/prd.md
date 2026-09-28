---
title: "Product Requirements Document (PRD): Reunitool"
created: 2026-09-28
updated: 2026-09-28
status: draft
author: John (Product Manager)
---

# Product Requirements Document (PRD): Reunitool

## 0. Document Purpose

Le présent document de spécification des exigences produit (PRD) définit les capacités fonctionnelles, les parcours utilisateurs, les règles de gouvernance et les exigences non fonctionnelles de la plateforme **Reunitool**.

Ce document est rédigé du point de vue **produit et métier** : il exprime les résultats attendus, les garanties opérationnelles et les contraintes de domaine sans préempter les choix technologiques d'implémentation (qui relèvent de la phase d'Architecture). Il s'appuie sur le **Product Brief** et le **Deep Recon** validés, en intégrant les arbitrages du Product Owner.

Chaque exigence dispose d'un identifiant stable (`FR-xxx`, `NFR-xxx`), d'une priorité (`MVP MUST`, `MVP SHOULD`, `POST-MVP`, `FUTURE`), de critères d'acceptation testables et de liens de traçabilité.

---

## 1. Vision & Invariants Produit

Reunitool est une plateforme unifiée d'orchestration, de documentation et de continuité opérationnelle des réunions et séances structurées (physiques, virtuelles et hybrides).

Reunitool ne cherche pas à remplacer les plateformes de communication (Zoom, Teams, Meet), ni les gestionnaires de projet généralistes (Jira, Asana), ni les GED d'entreprise. Il constitue la **couche de gouvernance, d'intégrité probante et de suivi d'exécution située autour des séances**, selon le cycle complet en 9 étapes :

$$\text{PLAN} \rightarrow \text{MEET} \rightarrow \text{CAPTURE} \rightarrow \text{STRUCTURE} \rightarrow \text{VALIDATE} \rightarrow \text{DOCUMENT} \rightarrow \text{EXECUTE} \rightarrow \text{REMEMBER} \rightarrow \text{PREPARE NEXT}$$

### Invariants Non Négociables
1. **Le *Meeting Record* comme Entité Pivot** : La transcription n'est qu'un flux d'entrée. Le Meeting Record unifie l'ordre du jour, les présences, les rôles, les flux de capture, les délibérations, les preuves audio/textuelles, les décisions, les actions et l'audit.
2. **Chaîne de Confiance Tripartite (*Truth Tiering*)** : $\text{DRAFT\_AI} \neq \text{CONFIRMED\_HUMAN} \neq \text{OFFICIAL / APPROVED}$. Aucune inférence IA ne devient silencieusement un fait confirmé ou officiel.
3. **Traçabilité et Ancrage Probant** : Chaque décision ou action rattachée au Meeting Record conserve un lien vérifiable vers son ancrage probant (segment audio, horodatage, citation textuelle brute, note humaine, marqueur de séance).
4. **Invariant de Capture Multi-Sources** : `1 MeetingSession -> N CaptureSources`.
5. **Règle d'Or d'Assistance en Séance** : *« L'assistance en séance doit enrichir la capture, mais ne doit jamais devenir un prérequis à la réussite de celle-ci. »* Le continuum opérationnel (*Passive $\rightarrow$ Assisted $\rightarrow$ Facilitated*) garantit un fonctionnement 100% autonome en mode passif.
6. **Frontière de Domaine** : `Initial ICP != Domain Boundary`. Le MVP se concentre sur les instances formelles de gouvernance et de gestion de projet (CODIR, Conseils, Comités de projet, ateliers formels), tout en conservant un modèle de domaine ouvert aux panels, conférences et assemblées.
7. **Immutabilité Historique vs Évolution Métier** : Une version officielle publiée d'un document ou d'un Meeting Record est immuable en tant qu'artefact historique (interdiction de modification silencieuse). En revanche, la réalité métier autorise les amendements et corrections via des relations explicites (`supersedes`, `amends`, `revokes`, `corrects`).
8. **Séparation Rôle vs Permission** : Le principe `Role != Permission` régit les droits. Un rôle administratif (ex: Org Admin) ne confère pas automatiquement de droits de lecture ou de modification sur le contenu des délibérations confidentielles.

---

## 2. Personas & Règles d'Accès par Défaut

### 2.1 Personas Principaux

#### P-1 : Secrétaire / Gestionnaire de Séance (« Le Garant du Registre »)
* **Profil type** : Mariam, assistante de direction et secrétaire de séance.
* **JTBD** : Capter les débats en salle ou à distance sans angoisse technique, réconcilier les suggestions IA avec les extraits audio, et produire des documents officiels vérifiés et soignés sans ressaisie intégrale.

#### P-2 : Président / Autorité de Validation (« Le Décideur »)
* **Profil type** : Idrissa, Directeur Général et Président d'instance.
* **JTBD** : S'assurer du respect des règles statutaires (quorum, ordre du jour), arbitrer les décisions finales, approuver formellement les livrables officiels, et suivre la résorption des engagements d'une séance à l'autre.

#### P-3 : Porteur d'Action (« L'Exécutant »)
* **Profil type** : Patrick, chef de projet.
* **JTBD** : Consulter ses engagements clairement contextualisés (avec accès au segment audio d'origine) et mettre à jour leur avancement sans friction administrative.

#### P-4 : Participant / Contributeur (« Le Membre Actif »)
* **Profil type** : Aïcha, directrice de département, membre de comité.
* **JTBD** : Consulter les dossiers préparatoires avant la réunion, intervenir lors des débats en étant correctement identifiée, et consulter les décisions et documents officiellement publiés.

### 2.2 Règle d'Accès par Défaut aux Brouillons
* **Comportement MVP** : Un Participant simple (P-4) n'accède **pas** automatiquement aux données brutes `DRAFT_AI` ni à l'espace de travail de réconciliation du secrétaire.
* Il accède :
  1. Aux contenus et documents préparatoires qui lui ont été explicitement partagés.
  2. Aux documents officiellement validés et publiés selon ses autorisations.
  3. Le cas échéant, à une phase de revue collaborative intermédiaire uniquement sur invitation expresse du secrétaire ou du président.

---

## 3. Glossaire & Modèle Métier

* **Meeting Record** : Objet métier pivot persistant unifiant l'ensemble des données et preuves d'une séance.
* **Meeting Session** : Instance temporelle d'exécution d'une réunion, alimentée par une ou plusieurs `CaptureSources`.
* **Capture Source** : Source de données alimentant la session (enregistrement mobile local, flux micro salle, fichier importé, transcript importé).
* **Meeting Type** : Profil de configuration fonctionnelle déterminant la structure et le comportement d'une réunion (`CODIR`, `BOARD`, `PROJECT_COMMITTEE`, `WORKSHOP`).
* **Compliance / Governance Rule Pack** : Module déclaratif de règles procédurales (ex: `OHADA_BOARD`, `INTERNAL_CODIR`) spécifiant les contrôles de complétude (présences, quorum, règles de majorité, signatures attendues).
* **Rule Pack Version** : Identifiant de version logique immuable rattaché au Meeting Record au moment du contrôle (ex: `OHADA_BOARD @ v1.0`), garantissant qu'une modification ultérieure du pack n'altère pas l'évaluation historique d'une réunion passée.
* **Truth Tiering** : États de confiance étanches :
  * *Sur l'extraction brute* : `DRAFT_AI` $\rightarrow$ `CONFIRMED_HUMAN` (ou `DISCARDED`).
  * *Sur la décision métier* : `PROPOSED` $\rightarrow$ `RATIFIED` $\rightarrow$ `OFFICIAL`.
  * *Sur le document* : `DRAFT` $\rightarrow$ `REVIEWED` $\rightarrow$ `OFFICIAL_PUBLISHED`.
* **Relations d'Évolution Documentaire** : Liens formels reliant deux artefacts décisionnels :
  * `supersedes` : Le nouvel élément remplace intégralement le précédent.
  * `amends` : Le nouvel élément modifie partiellement un point antérieur.
  * `revokes` : Le nouvel élément annule rétroactivement une résolution.
  * `corrects` : Rectification matérielle d'une erreur de transcription ou cléricale.
* **Provenance Anchor (Ancre de Preuve)** : Référence reliant une décision ou action à son support probant (intervalle d'horodatage, citation textuelle brute, note humaine).
* **Action Engagement** : Tâche unitaire issue d'une réunion (responsable, description, échéance éventuelle, statut, réunion source).
* **N $\rightarrow$ N+1 Loop** : Continuité réinjectant automatiquement les actions pendantes d'une séance dans l'ordre du jour de la séance suivante.
* **Retention Policy** : Politique organisationnelle définissant le cycle de vie, la durée de conservation locale/serveur et les modalités de purge des données audio et textuelles.

---

## 4. Parcours Utilisateurs Détaillés (User Journeys)

*Les 12 parcours utilisateurs narrés du PRD conservent leur substance tout en intégrant les normalisations :*

* **UJ-1 (Préparation formelle)** : Mariam (P-1) configure un Conseil avec Rule Pack `OHADA_BOARD`. Le système assiste la préparation en rappelant les règles de quorum issues de l'Art. 454 AUSCGIE sans prétendre délivrer un brevet d'avocat.
* **UJ-2 (Séance en mode Passive)** : Mariam démarre l'enregistrement sur mobile. Le système persiste localement de façon progressive. Mariam pose le téléphone et écoute la réunion sans jamais toucher l'écran.
* **UJ-3 (Séance en mode Assisted)** : Mariam utilise la console web pour marquer facultativement les points d'ordre du jour et poser des jalons de décision en direct, sans que cela ne soit requis pour la suite.
* **UJ-4 (Capture en zone blanche / Offline)** : Mariam enregistre en milieu isolé. Le système persiste localement l'audio. Face à un appel entrant, le système suspend proprement la capture, alerte l'utilisatrice et reprend sans altérer le segment antérieur. Les données sont téléversées ultérieurement dès retour de connectivité.
* **UJ-5 (Importation externe)** : Patrick (P-3) importe un fichier audio/vidéo et un transcript d'une réunion virtuelle. Le système crée le Meeting Record et génère les suggestions `DRAFT_AI`.
* **UJ-6 (Réconciliation post-séance)** : Mariam revoit les propositions IA. Elle clique sur une suggestion : l'audio se cale immédiatement sur le passage probant. Elle confirme les décisions avérées et rejette les débats sans arbitrage.
* **UJ-7 (Correction de locuteurs)** : Mariam réattribue un passage étiqueté `SPEAKER_UNKNOWN` au participant réel, avec option de propagation à tous les segments similaires de la session.
* **UJ-8 (Approbation officielle)** : Idrissa (P-2) contrôle le relevé de décisions, vérifie la complétude formelle du Rule Pack et approuve le document. Le document devient un artefact historique officiel immuable (v1.0).
* **UJ-9 (Suivi des engagements)** : Patrick (P-3) consulte ses actions assignées avec leur contexte probant et passe son statut à `DONE` avec une note textuelle contextuelle d'avancement.
* **UJ-10 (Continuité N $\rightarrow$ N+1)** : Lors de la création de la séance suivante, le système propose d'inscrire à l'ordre du jour la revue des actions ouvertes et bloquées de la séance passée.
* **UJ-11 (Évaluation par Rule Pack)** : Mariam utilise le contrôle de complétude d'un Rule Pack ministériel. Le système évalue et signale l'absence d'une mention obligatoire de présence.
* **UJ-12 (Multi-documents)** : Mariam génère depuis le même Meeting Record un Relevé de Décisions court pour diffusion et un Procès-Verbal formel pour les archives, avec application de règles de masquage sélectives.

---

## 5. Exigences Fonctionnelles Normalisées (Functional Requirements)

### 5.1 Module 1 : Préparation & Organisation de Séance

#### FR-101 : Création et configuration d'une réunion
* **Description** : L'utilisateur disposant de la capacité `meeting.create` peut initialiser une réunion (titre, `Meeting Type`, date/heure, lieu/lien distant, niveau de confidentialité). Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Le système crée un Meeting Record rattaché à l'organisation de l'utilisateur avec statut initial `DRAFT`.
  * Le type de réunion sélectionné active la structure d'ordre du jour et les modèles associés.

#### FR-102 : Démarrage rapide (« Start Meeting Now »)
* **Description** : L'utilisateur peut déclencher immédiatement une séance non planifiée en un geste d'interaction unique. Realizes UJ-2.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Création instantanée d'un Meeting Record avec horodatage courant et activation immédiate de la capture.

#### FR-103 : Structuration de l'ordre du jour
* **Description** : L'organisateur peut créer, hiérarchiser et réordonner les points de l'ordre du jour. Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Support d'au moins deux niveaux hiérarchiques et réorganisation fluide des sections.

#### FR-104 : Gestion des participants et affectation des rôles
* **Description** : L'organisateur associe des participants et leur attribue un rôle de séance (`PRESIDENT`, `SECRETARY`, `CONTRIBUTOR`, `GUEST`). Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Présence obligatoire d'au moins un Secrétaire et un Président désignés pour les réunions formelles.

---

### 5.2 Module 2 : Capture de Séance & Résilience

#### FR-201 : Persistance progressive locale sur mobile
* **Description** : L'application mobile doit persister progressivement l'enregistrement audio sur le stockage local persistant de manière à limiter la perte potentielle lors d'une interruption brutale et permettre une reprise fiable. Realizes UJ-2, UJ-4.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * *Garantie produit* : Une interruption de réseau ne doit pas provoquer de perte de l'enregistrement audio capturé localement sur un appareil supporté.
  * L'enregistrement continue lorsque l'appareil passe en arrière-plan ou que l'écran est verrouillé.

#### FR-202 : Gestion des interruptions du système d'exploitation
* **Description** : L'application mobile doit intercepter les événements d'interruption système (appels téléphoniques, alarmes) pour préserver l'audio déjà enregistré, suspendre le flux et notifier l'utilisateur pour la reprise. Realizes UJ-4.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Enregistrement d'un marqueur d'interruption sur la timeline sans altération des données audio antérieures.

#### FR-203 : Synchronisation différée résiliente
* **Description** : L'application mobile doit synchroniser les données d'enregistrement avec le serveur de façon asynchrone dès que le réseau est disponible, avec reprise sur incident. Realizes UJ-4.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * La transmission reprend là où elle s'est arrêtée sans retransmettre l'intégralité du flux.
  * Les données locales restent disponibles selon la politique de rétention en vigueur.

#### FR-204 : Importation de médias et transcripts externes
* **Description** : L'utilisateur peut importer un fichier audio, vidéo ou un transcript textuel externe pour alimenter un Meeting Record. Realizes UJ-5.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Extraction automatique de la piste audio sur les conteneurs vidéo.
  * Alignement des horodatages textuels sur la timeline de séance.

#### FR-205 : Console d'assistance en séance (Facultative)
* **Description** : Pendant la séance, le secrétaire peut facultativement poser des marqueurs de décision/action, annoter les échanges ou pointer l'ordre du jour. Realizes UJ-3.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * *Règle d'or* : Zéro obligation d'interaction pour la réussite du traitement post-séance.

---

### 5.3 Module 3 : Ingestion, Transcription & Assistance IA

#### FR-301 : Transcription horodatée & Diarisation non nominative
* **Description** : Le moteur d'ingestion transcrit l'audio avec horodatage et regroupe les voix par clusters anonymes (`SPEAKER_01`, etc.), en admettant nativement `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH`. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Tout bloc transcrit dispose d'un horodatage exploitable pour la navigation audio.

#### FR-302 : Extraction assistée de décisions et résolutions
* **Description** : L'IA identifie les décisions potentielles et génère des entités `DRAFT_AI` rattachées à leur ancre de preuve (horodatage, citation brute). Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * *Comportement face à l'ambiguïté* : Lorsque les preuves disponibles ne permettent pas d'établir clairement qu'un arbitrage a été arrêté, le système s'abstient ou génère une suggestion étiquetée `UNCERTAIN / NEEDS_REVIEW` plutôt que de forcer une décision inventée.

#### FR-303 : Extraction assistée d'engagements d'actions
* **Description** : L'IA extrait les actions évoquées (description, responsable suggéré, échéance évoquée) sous statut `DRAFT_AI`. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Si le responsable ou l'échéance ne ressortent pas explicitement des débats, les champs correspondants sont laissés non renseignés (`UNASSIGNED`, `NO_DUE_DATE`).

#### FR-304 : Synthèse narrative des échanges
* **Description** : L'IA produit une synthèse rédigée des discussions pour chaque point d'ordre du jour, soumise à relecture humaine. Realizes UJ-6.
* **Criticité** : `MVP MUST`

---

### 5.4 Module 4 : Revue Humaine & Attribution des Locuteurs

#### FR-401 : Console de réconciliation post-séance
* **Description** : Interface permettant au secrétaire de revoir les suggestions IA, de confirmer (`CONFIRMED_HUMAN`), modifier ou écarter les éléments extraits. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Aucune décision n'est promue sans confirmation explicite d'un utilisateur habilité.

#### FR-402 : Navigation synchronisée audio/transcript
* **Description** : Le clic sur un segment du transcript positionne la lecture audio sur le passage correspondant avec une latence perçue comme immédiate. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * La fluidité de calage respecte le budget de performance UX validé.

#### FR-403 : Attribution contextuelle des locuteurs
* **Description** : Réattribution manuelle ou assistée d'un segment à un participant réel avec propagation optionnelle aux segments acoustiquement similaires. Realizes UJ-7.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Mise à jour cohérente du transcript et traçabilité de la correction manuelle dans l'audit.

---

### 5.5 Module 5 : Moteur Documentaire & Rule Packs

#### FR-501 : Génération documentaire (Relevé & Procès-Verbal)
* **Description** : Production de documents officiels au format DOCX (éditable) et PDF (figé) basés sur les données certifiées du Meeting Record. Realizes UJ-12.
* **Criticité** : `MVP MUST`

#### FR-502 : Séparation Déterministe vs Narratif
* **Description** : Les champs déterministes (présences, quorum, résultats de vote, dates, porteurs d'action) sont injectés directement sans reformulation possible par un modèle IA. Les sections narratives sont générées avec assistance sous supervision humaine. Realizes UJ-8, UJ-12.
* **Criticité** : `MVP MUST`

#### FR-503 : Contrôle de complétude par Rule Pack versionné
* **Description** : Le système évalue et contrôle la complétude selon les règles configurées dans le Rule Pack associé à la réunion (ex: `OHADA_BOARD @ v1.0`), et consigne la version logique du pack au Meeting Record. Realizes UJ-8, UJ-11.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Signalement des manquements procéduraux (quorum Art. 454 AUSCGIE, mentions de bureau Art. 458, signatures attendues Art. 459).
  * La réunion fige l'identifiant et la version du Rule Pack utilisé lors de la validation.

---

### 5.6 Module 6 : Approbation, Versioning & Audit

#### FR-601 : Approbation officielle et relations d'évolution
* **Description** : L'approbation par le Président fige le document comme version officielle publiée immuable. Les modifications ultérieures s'effectuent par création d'une nouvelle version documentant explicitement la relation métier (`supersedes`, `amends`, `revokes`, `corrects`). Realizes UJ-8.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * Impossibilité de modifier silencieusement un artefact officiel publié.
  * Historique d'évolution consultable et vérifiable.

#### FR-602 : Piste d'audit (Audit Log)
* **Description** : Enregistrement structuré des événements significatifs : acteur, action, horodatage UTC, cible, nature de la modification et contexte pertinent. Realizes UJ-8.
* **Criticité** : `MVP MUST`

---

### 5.7 Module 7 : Registre d'Actions & Continuité N $\rightarrow$ N+1

#### FR-701 : Registre des engagements de séance
* **Description** : Suivi des actions issues des réunions avec responsable, description, échéance éventuelle, statut (`OPEN`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `CANCELLED`) et contexte source. Realizes UJ-9.
* **Criticité** : `MVP MUST`

#### FR-702 : Note textuelle d'avancement
* **Description** : Le porteur d'action peut adjoindre une note textuelle simple pour contextualiser l'évolution du statut de son engagement. Realizes UJ-9.
* **Criticité** : `MVP SHOULD`
* **Critères d'acceptation** :
  * Champ texte borné à la contextualisation de l'avancement. Pas de gestion de fils de discussion, de sous-tâches ou de pièces jointes complexes.

#### FR-703 : Continuité inter-séances (Boucle N $\rightarrow$ N+1)
* **Description** : Proposition automatique d'intégration des actions non soldées d'une séance dans l'ordre du jour de la séance suivante de la même série. Realizes UJ-10.
* **Criticité** : `MVP MUST`

---

### 5.8 Module 8 : Politiques de Rétention Organisationnelle

#### FR-801 : Gestion de la politique de rétention
* **Description** : L'organisation peut paramétrer des règles encadrant la durée de conservation et les conditions de purge des enregistrements audio locaux, serveurs et des transcripts. Realizes UJ-4.
* **Criticité** : `MVP MUST`
* **Critères d'acceptation** :
  * L'utilisateur est informé de la présence de copies locales sur son terminal et de leur calendrier de purge.
  * Possibilité pour un utilisateur habilité de déclencher une purge anticipée des médias locaux après confirmation de synchronisation serveur.

---

## 6. Modèle de Droits, Permissions & Machines d'États

### 6.1 Modèle de Permissions : `Role != Permission`

Le système dissocie les rôles organisationnels des capacités d'autorisation unitaires :

#### Référentiel des Capacités (Permissions)
* `meeting.create` : Créer une nouvelle séance.
* `meeting.manage` : Modifier les paramètres, l'ordre du jour et les participants.
* `capture.control` : Démarrer, suspendre ou clôturer l'enregistrement audio.
* `transcript.review` : Accéder à la console de revue post-séance et réconcilier les inférences.
* `decision.confirm` : Valider formellement une décision au statut `CONFIRMED_HUMAN`.
* `document.submit` : Soumettre le document révisé pour approbation officielle.
* `document.approve` : Approuver et signer officiellement un document (`OFFICIAL_APPROVED`).
* `action.update_own` : Actualiser le statut et la note d'avancement de ses propres actions.
* `action.manage_all` : Réassigner ou modifier n'importe quelle action de l'organisation.
* `template.manage` : Créer ou éditer les gabarits documentaires de l'organisation.
* `rule_pack.manage` : Configurer et activer les Rule Packs pour l'organisation.
* `audit.read` : Consulter la piste d'audit de la réunion.

#### Matrice des Bundles de Capacités par Défaut (MVP)

| Capacité Unitaire | Org Admin | Président de Séance | Secrétaire de Séance | Porteur d'Action | Participant Simple |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `meeting.create` | Oui | Oui | Oui | Non | Non |
| `meeting.manage` | Non (sauf assigné) | Oui | Oui | Non | Non |
| `capture.control` | Non (sauf assigné) | Oui | Oui | Non | Non |
| `transcript.review` | Non (sauf assigné) | Lecture seule | Oui | Non | Non |
| `decision.confirm` | Non (sauf assigné) | Oui | Oui | Non | Non |
| `document.submit` | Non (sauf assigné) | Non | Oui | Non | Non |
| `document.approve` | **Non** | **Oui** | Non | Non | Non |
| `action.update_own` | Oui | Oui | Oui | **Oui** | Non |
| `action.manage_all` | Non | Oui | Oui | Non | Non |
| `template.manage` | **Oui** | Non | Non | Non | Non |
| `rule_pack.manage` | **Oui** | Non | Non | Non | Non |
| `audit.read` | Oui | Oui | Oui | Non | Non |

*(Règle clé : L'Org Admin technique administre l'annuaire, les templates et les Rule Packs, mais ne peut ni approuver un PV ni altérer arbitrairement les décisions de séances auxquelles il n'est pas mandaté).*

---

### 6.2 Machines d'États

#### Cycle de Vie de la Réunion & Distinctions de Clôture
* `DRAFT` $\rightarrow$ `SCHEDULED` $\rightarrow$ `IN_SESSION` $\rightarrow$ `PROCESSING_AI` $\rightarrow$ `REVIEW_PENDING` $\rightarrow$ `APPROVAL_PENDING` $\rightarrow$ `APPROVED_OFFICIAL` $\rightarrow$ `ARCHIVED`.
* *Règle de séparation* : L'état `ARCHIVED` concerne le **Meeting Record** individuel. La série ou récurrence de réunions (ex: la série des comités mensuels) demeure active et continue d'engendrer de nouvelles séances.

#### Cycle de Validation Tripartite (*Truth Tiering*)
* **Extraction IA** : `DRAFT_AI` $\rightarrow$ `CONFIRMED_HUMAN` (ou `DISCARDED`).
* **Décision Métier** : `PROPOSED` $\rightarrow$ `RATIFIED` $\rightarrow$ `OFFICIAL`.
* **Document Officiel** : `DRAFT` $\rightarrow$ `REVIEWED` $\rightarrow$ `OFFICIAL_PUBLISHED` $\xrightarrow{\text{Amended by}} \text{SUPERSEDED\_BY\_VERSION\_X}$.

#### Registre d'Actions
* `OPEN` $\rightarrow$ `IN_PROGRESS` $\leftrightarrow$ `BLOCKED` $\rightarrow$ `DONE` (ou `CANCELLED`).

---

## 7. Exigences Non Fonctionnelles Normalisées (NFRs)

### 7.1 Fiabilité & Résilience Audio
* **NFR-101 (Garantie de non-perte locale)** : Une coupure réseau ne doit provoquer aucune perte de l'enregistrement audio capturé localement sur les appareils supportés.
* **NFR-102 (Tolérance à l'extinction brutale)** : En cas d'arrêt brutal de l'appareil (coupure d'alimentation, décharge complète), la perte maximale de données audio ne doit pas excéder le dernier intervalle de persistance progressive locale.
* **NFR-103 (Reprise de synchronisation)** : La reprise de l'envoi vers le serveur après incident réseau s'effectue automatiquement en tâche de fond dès retour de connectivité.

### 7.2 Sécurité & Confidentialité
* **NFR-201 (Cryptographie conforme aux bonnes pratiques)** : Tous les flux audio, transcripts et documents sont protégés par des mécanismes cryptographiques modernes reconnus en transit et au repos.
* **NFR-202 (Étanchéité Multi-Tenant)** : Aucune requête ou traitement ne peut accéder aux données d'une organisation tierce sans mandat explicite.
* **NFR-203 (Gouvernance des données IA)** : Les données transmises aux services d'IA sont régies par des contrats garantissant l'absence d'entraînement sur les données clients et la non-persistance non sollicitée.

### 7.3 Performance & Ergonomie (Budgets à Établir)
* **NFR-301 (Réactivité audio/transcript)** : La synchronisation entre le clic sur le transcript et le positionnement de la tête de lecture audio doit être perçue comme immédiate (`POC / UX PERFORMANCE BUDGET TO ESTABLISH`, cible indicative $\le 250$ ms).
* **NFR-302 (Délai de traitement post-séance)** : Le traitement d'ingestion et d'extraction doit être suffisamment rapide pour ne pas faire obstacle au workflow de travail (`TARGET TO VALIDATE`, cible indicative $\le 15\%$ de la durée de séance).
* **NFR-303 (Efficacité énergétique mobile)** : L'enregistrement prolongé en arrière-plan avec écran verrouillé doit maintenir une consommation de batterie compatible avec la tenue d'une réunion longue (`TARGET TO VALIDATE`).

### 7.4 Compatibilité & Cibles Matérielles
* **NFR-401 (Périmètre des terminaux supportés)** : La liste des versions et modèles d'OS mobiles supportés sera formellement établie à l'issue du POC Mobile en fonction de la population d'équipements cible de l'ICP (`POLICY TO VALIDATE`).
* **NFR-402 (Compatibilité Web)** : Prise en charge des versions stables récentes des principaux navigateurs du marché (Chrome, Safari, Edge, Firefox).

---

## 8. Gestion des Cas Limites (Edge Cases Normalisés)

| Code | Situation Rencontrée | Règle de Traitement Produit |
| :--- | :--- | :--- |
| **EC-01** | Intervenant non inscrit sur la convocation. | Attribution d'un cluster `SPEAKER_UNKNOWN`. Le secrétaire peut associer un participant existant ou créer une fiche intervenant a posteriori. |
| **EC-02** | Voix superposées ou cacophonie en salle. | Marquage explicite `OVERLAPPING_SPEECH` horodaté. L'IA s'abstient d'inventer du texte et réserve le passage pour arbitrage humain. |
| **EC-03** | Téléphone partagé entre deux orateurs. | Dissociation stricte entre l'appareil physique et l'identité de l'orateur (`Device ID != Speaker Identity`). |
| **EC-04** | Zéro interaction du secrétaire en séance. | Le mode *Passive* garantit la capture et la structuration intégrale post-séance sans dégradation. |
| **EC-05** | Perte réseau prolongée en cours de séance. | Persistance locale continue. Synchronisation différée dès retour de connexion. |
| **EC-06** | Extinction brutale du terminal par décharge batterie. | Récupération de tous les blocs de persistance progressive validés avant la coupure. |
| **EC-07** | Bruits parasites importants / passages inaudibles. | Insertion de mentions d'inaudibilité horodatées sans hallucination textuelle. |
| **EC-08** | Débat ambigu ou non conclusif. | Lorsque les preuves disponibles ne permettent pas de caractériser un arbitrage formel, l'IA s'abstient de créer une décision confirmée ou produit une suggestion étiquetée `UNCERTAIN / NEEDS_REVIEW`. |
| **EC-09** | Plusieurs responsables possibles évoqués. | Le champ est laissé non assigné ou assorti d'une alerte signalant les options détectées. |
| **EC-10** | Action convenue sans date d'échéance. | Enregistrement de l'action avec échéance `NON_PRECISEE`. Zéro invention de date. |
| **EC-11** | Action annulée lors d'une séance ultérieure. | Passage au statut `CANCELLED` tracé lors de la séance N+1 avec mention de la séance d'annulation. |
| **EC-12** | Rejet du document par l'autorité d'approbation. | Retour au statut `REVIEW_PENDING` avec consignation des motifs de correction du Président. |
| **EC-13** | Changement imprévu de l'ordre du jour en séance. | Réorganisation dynamique des points dans la console sans rupture de la timeline. |
| **EC-14** | Mouvements de participants (retards, départs). | Consignation des heures effectives de présence pour l'évaluation rigoureuse du quorum sur chaque vote. |
| **EC-15** | Import d'un transcript sans bande audio d'origine. | Traitement en mode textuel dégradé avec désactivation du lecteur audio sur les ancres de preuve. |

---

## 9. Métriques Produit & Portes de Validation Technique (POC Gates)

### 9.1 Métriques de Succès (Hypothèses à Éprouver sur le Terrain)
* **SM-1 (Gain de temps de production)** : Réduction constatée du délai global entre clôture de séance et transmission pour approbation (`Hypothèse cible : division par au moins 2`).
* **SM-2 (Pertinence des extractions IA)** : Taux d'acceptation par le secrétaire des suggestions `DRAFT_AI` (`Hypothèse cible : >= 70%`).
* **SM-3 (Faux positifs décisionnels)** : Taux de décisions inventées sur débats ambigus (`Hypothèse cible : < 10%`).
* **SM-4 (Continuité d'exécution)** : Taux d'actions de la séance précédente revues lors de la séance suivante (`Hypothèse cible : >= 75%`).
* **SM-5 (Intégrité audio)** : Zéro incident de perte audio locale imputable au réseau sur appareils supportés.
* **SM-C1 (Contre-métrique de charge mentale)** : Nombre d'interactions manuelles modéré en séance pour préserver l'écoute du secrétaire.

### 9.2 Portes de Validation Technique (POC Gates Reformulées)

#### POC Gate 1 : Résilience Mobile en Conditions Réelles
* **Objectif d'évaluation** : Éprouver la persistance progressive locale et mesurer :
  * La continuité d'enregistrement avec écran verrouillé et gestion d'arrière-plan.
  * La résistance à une perte prolongée de réseau.
  * La gestion des interruptions OS (appels téléphoniques, alarmes).
  * La quantité maximale de données potentiellement perdues lors d'un crash forcé ou d'une décharge brutale.
  * La robustesse de la reprise de synchronisation différée.
* **Livrable du Gate** : Rapport de mesures et recommandations d'architecture pour le moteur de persistance locale et la politique de compatibilité des terminaux.

#### POC Gate 2 : Moteur Documentaire 4D & Séparation Déterministe
* **Objectif d'évaluation** : Valider la génération de documents officiels DOCX et PDF et mesurer :
  * La fidélité absolue d'injection des champs déterministes (présences, quorum, votes, dates).
  * La robustesse des gabarits face à des tableaux et ordres du jour longs.
  * La stabilité de la mise en page et la compatibilité avec les logiciels bureautiques cibles.
* **Livrable du Gate** : Spécification d'architecture du moteur de templates et gabarits de référence validés.

#### POC Gate 3 : Extraction Structurée & Comportement Face à l'Ambiguïté
* **Objectif d'évaluation** : Éprouver le prompt d'extraction sur des réunions orales réelles représentatives et mesurer :
  * La précision et le rappel sur les décisions et actions.
  * Le taux de faux positifs et de faux négatifs.
  * La fidélité du rattachement aux ancres de preuve (citations, horodatages).
  * La capacité de l'IA à s'abstenir ou signaler une incertitude lors de discussions sans arbitrage formel.
* **Livrable du Gate** : Métriques d'évaluation et directives pour les prompts d'ingestion et de synthèse.

---

## 10. Fonctionnalités Différées (Post-MVP & Future)

Les éléments suivants demeurent **strictement hors du MVP** :
1. **Bots de visioconférence distants** (Meet, Teams, Zoom) et intégrateurs tiers (Recall.ai) *(Post-MVP)*.
2. **Microphones distribués en essaim (Swarm)** avec fusion acoustique simultanée *(R&D Future)*.
3. **Biométrie vocale / Empreinte acoustique** *(Exclue)*.
4. **Module Conférences & Q&A public avec modération** *(Extension Future)*.
5. **Gestion de projet généraliste** (sous-tâches, Gantt, kanbans) *(Hors Périmètre)*.
6. **Signature électronique certifiée eIDAS / PKI lourde** *(Post-MVP)*.
7. **Recherche sémantique en graphe temporel (GraphRAG)** *(Post-MVP)*.
8. **Moteur WebRTC de visioconférence propriétaire** *(Strictement Hors Périmètre)*.
9. **Billetterie événementielle** *(Strictement Hors Périmètre)*.

---

## 11. Risques Produit Résiduels & Questions Ouvertes

### 11.1 Risques Résiduels
* **Risque de Charge Cognitive en Séance** : Atténué par le mode *Passive* complet (zéro interaction requise).
* **Risque de Dérive vers un Gestionnaire de Tâches** : Atténué par le bornage strict aux engagements de réunion et la limitation de la note d'avancement au rôle de contextualisation simple (`MVP SHOULD`).
* **Risque de Diversité des Constructeurs Mobiles** : Atténué par les tests ciblés du POC Gate 1 avant d'arrêter la liste des terminaux certifiés.

### 11.2 Questions Ouvertes Résiduelles
1. **Durée de Rétention Locale par Défaut** : Déterminer la période de conservation des données locales sur le terminal avant purge automatique (`POLICY TO VALIDATE`).
2. **Modalités d'Export Unifié Multi-Séances** : Définir si l'export consolidé du registre d'actions de l'organisation fait partie du MVP ou du Post-MVP immédiat.
