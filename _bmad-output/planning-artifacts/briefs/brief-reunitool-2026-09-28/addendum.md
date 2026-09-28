# Addendum au Product Brief: Reunitool

Ce document consigne les réflexions approfondies, contraintes de modélisation, enseignements du prototype n8n et arbitrages structurants issus de la révision Discovery BMAD.

---

## 1. Distinction Fondamentale : `Initial ICP != Domain Boundary`

Un écueil classique dans la conception de produit consiste à restreindre le modèle de données et les règles métier aux limites de la première cible commerciale (ICP).

* **ICP Initial (MVP)** : Organes formels de gouvernance et de direction (CODIR, Conseils, Comités de projet, réunions administratives). Ce choix impose une rigueur maximale sur l'ordre du jour, les rôles, les présences, le formalisme des décisions et la traçabilité documentaire.
* **Domaine Produit Global** : Gestion et mémoire de **toute séance structurée**. Le domaine est conçu dès le départ pour accueillir sans rupture de modèle d'autres formats de séances (panels, conférences d'experts, consultations publiques, ateliers de travail collaboratifs).
* **Conséquence de conception** : Le concept de `Meeting Type` permet d'activer sélectivement des modules comportementaux (ex: gestion du quorum pour un conseil, ou modération de questions pour un panel) sans démultiplier les produits ou fragmenter la base de code.

---

## 2. Invariances Conceptuelles du Modèle Métier

### 2.1 Le *Meeting Record* comme Pivot Métier
Le *Meeting Record* est l'entité centrale qui agrège l'ensemble des éléments probants d'une réunion. Il n'est délibérément pas qualifié de "relationnel" ou "NoSQL" à ce stade : le choix de la technologie de persistance relève de l'architecture technique ultérieure.

### 2.2 Multi-Sources : `1 MeetingSession -> N CaptureSources`
Une session de réunion (`MeetingSession`) est une abstraction indépendante des canaux physiques ou virtuels qui l'alimentent.
* Une session peut agréger un flux audio issu d'un smartphone sur table, un flux audio issu d'un micro de salle et un flux distant via un adaptateur visio (Google Meet / Teams / Zoom).
* Le système évite ainsi la duplication de sessions lors des réunions hybrides.
* Même si l'orchestration complète d'un essaim de microphones distribués (*distributed microphone swarm*) est classée en **Post-MVP**, l'invariance conceptuelle est garantie dès la V1.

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

### 2.4 Stratégie d'Identification Hybride des Locuteurs
Plutôt que d'attendre une diarisation biométrique parfaite (irréaliste en salle de réunion standard), le système repose sur un ensemble de sources d'identification combinées :
1. **Tolérance native des inconnus** : `SPEAKER_UNKNOWN` est un état sain et normal.
2. **Gestion des chevauchements** : `OVERLAPPING_SPEECH` est horodaté et préservé pour arbitrage humain ultérieur, sans halluciner de faux dialogues.
3. **Suggestions d'inférence IA** : Détection probabiliste basée sur le timbre ou le contexte lexical.
4. **Métadonnées de plateformes distantes** : Rapprochement automatique via les identifiants de flux connectés (Meet/Zoom/Teams).
5. **Pointage manuel en direct (Optionnel)** : Le secrétaire clique sur un participant pour associer l'orateur du moment.
6. **Heuristique d'auto-présentation** : Détection des formules d'introduction ("Bonjour, je suis X...") proposant la création ou l'association d'un intervenant.
7. **Correction a posteriori** : Réconciliation rapide sur la console web après la réunion.

---

## 3. Positionnement des Modules Post-MVP & Extensions Futures

### 3.1 Adaptateurs & Plugins Externes (Zoom, Teams, Meet)
Les connecteurs directs aux plateformes de visioconférence (bots participants ou plugins de calendrier) sont positionnés en **Post-MVP**. Ils sont modélisés comme des adaptateurs d'entrée (`CaptureSourceAdapter`), évitant tout couplage fort avec les API d'un éditeur particulier.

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

Les métriques produit ne doivent pas être posées comme des vérités a priori mais comme des hypothèses d'apprentissage à mesurer dès le pilote MVP :

1. **Vitesse de publication utile** : Réduction constatée du délai moyen entre la fin d'une réunion et l'émission du premier document exploitable.
2. **Taux de fidélité des inférences** : Pourcentage de décisions et d'actions extraites par l'IA acceptées sans réécriture majeure par le secrétaire.
3. **Taux de corrections requises** : Volume moyen d'éditions manuelles nécessaires sur les attributions d'intervenants et les synthèses de points.
4. **Persistance des actions** : Proportion d'actions issues d'une séance activement suivies, mises à jour ou clôturées avant la séance suivante.
5. **Intégrité de capture terrain** : Taux d'incidents d'enregistrement audio nuls sur les terminaux mobiles certifiés en mode hors-ligne.
6. **Indice de charge mentale** : Mesure de l'effort perçu par le secrétaire lors de l'utilisation de la console en séance (mode *Assisted*).
