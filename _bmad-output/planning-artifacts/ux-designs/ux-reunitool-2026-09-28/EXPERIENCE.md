---
title: "UX Experience Specification: Reunitool"
created: 2026-09-28
updated: 2026-09-28
status: UX BASELINE (TO VALIDATE VIA PROTOTYPES)
author: Sally (UX Designer)
---

# UX Experience Specification: Reunitool

## 1. UX Foundation & Product Principles

### 1.1 Règle d'Or UX
> **« In-session assistance must enhance capture, never become a prerequisite for successful capture. »**
L'expérience utilisateur en réunion est conçue pour tolérer le silence interactif absolu. L'application réussit à 100% si le secrétaire démarre l'enregistrement, pose l'appareil sur la table et n'y touche plus jusqu'à la fin de la séance. Toute interaction proposée en séance n'est qu'un accélérateur optionnel.

### 1.2 La Démultiplication des Surfaces : `Mobile ≠ Responsive Desktop`
* **Mobile (Terminal Opérationnel de Terrain)** : Outil de capture, de réassurance d'état, de marquage ultra-rapide et de consultation nomade. Densité aérée, cibles tactiles larges, états critiques visibles à 2 mètres de distance sur une table de réunion.
* **Web / Desktop (Station de Travail & de Gouvernance)** : Espace de préparation minutieuse, de réconciliation post-séance (audio $\leftrightarrow$ transcript $\leftrightarrow$ décisions), d'évaluation par Rule Pack, de génération documentaire et d'administration. Densité optimisée pour le travail multi-colonnes et la navigation clavier.

### 1.3 Modèles Mentaux Utilisateurs
1. **Le Secrétaire (Mariam)** : Vit sous tension pendant la séance. Son modèle mental n'est pas "d'utiliser un logiciel", mais de **ne rien rater d'important** et de **ne pas perdre son enregistrement**. L'interface mobile doit être un sanctuaire de calme (zéro distraction, zéro notification intrusive).
2. **Le Président (Idrissa)** : Décideur pressé. Son modèle mental est celui de **l'approbation exécutive officielle** : il veut voir en un coup d'œil les décisions arrêtées, les anomalies de complétude signalées par le Rule Pack, et approuver la version officielle pour publication (sans confusion avec une signature électronique certifiée, cette dernière restant gérée de manière externe ou post-MVP).
3. **Le Porteur d'Action (Patrick)** : Exécutant opérationnel. Son modèle mental est un **carnet d'engagements sourcés** : *« Qu'ai-je promis ? Pour quand ? Pourquoi ? »*. Il a besoin d'accéder au contexte oral exact de son engagement sans relire un PV de 15 pages.
4. **Le Contributeur (Aïcha)** : Membre d'instance. Son modèle mental est la **consultation préparatoire et la transparence des délibérations** publiées. Note de sécurité : les participants ordinaires n'ont pas accès à la piste d'audit détaillée interne du secrétaire (`Role != Permission` ; droit `audit.read` distinct).

---

## 2. Architecture de l'Information & Modèles de Navigation

### 2.1 Architecture de l'Information Web / Desktop

```text
[REUNITOOL WEB WORKSTATION]
│
├── 1. Vue d'Accueil (Cockpit Personnel)
│   ├── "Mes Séances à Venir" (Convocations, accès direct à la préparation)
│   ├── "En Attente de Ma Revue" (Pour le Secrétaire : séances capturées à réconcilier)
│   ├── "En Attente de Mon Approbation" (Pour le Président : documents officiels à valider)
│   └── "Mes Engagements Prioritaires" (Actions assignées avec échéance proche)
│
├── 2. Espace Réunions (Meetings Directory)
│   ├── Liste filtrable (Par Type de réunion, Statut, Période, Organisation)
│   ├── Bouton d'action principal : « Planifier une Séance »
│   └── Vue détail d'une séance (Meeting Record Workspace)
│       ├── Onglet Préparation (Ordre du jour, Convocations, Rôles, Pièces jointes, Rule Pack)
│       ├── Onglet Conduite / Enregistrement (Statut de capture, sources, imports)
│       ├── Onglet Espace de Réconciliation (Audio, Transcript, Inférences IA, Preuves)
│       ├── Onglet Documents & Procès-Verbaux (Gabarits 4D, Champs déterministes, Récit, Exports)
│       └── Onglet Piste d'Audit (Historique chronologique immuable des événements - Habilité `audit.read`)
│
├── 3. Registres d'Actions
│   ├── Registre de Séance (MVP MUST - rattaché à chaque réunion)
│   ├── "Mes Actions" (MVP MUST - vue personnelle pour chaque utilisateur)
│   └── Registre Global Organisationnel (SCOPE TO VALIDATE / MVP SHOULD - reporting transverse, relances globales, export)
│
├── 4. Bibliothèque Documentaire (Official Archive)
│   └── Procès-verbaux et Relevés approuvés (`OFFICIAL_PUBLISHED`) avec chaînes d'amendements
│
└── 5. Administration de l'Organisation (Réservé aux profils habilités)
    ├── Annuaire des Membres & Attribution des Profils

    ├── Gestion des Modèles de Réunion (Meeting Types)
    ├── Configuration des Compliance Rule Packs (ex: OHADA_BOARD @ v1.0)
    └── Paramétrage de la Politique de Rétention (Retention Policy)
```

### 2.2 Architecture de l'Information Mobile

```text
[REUNITOOL MOBILE APP]
│
├── Navigation Principale (Bottom Bar à 3 onglets prioritaires)
│   │
│   ├── Onglet 1 : « Aujourd'hui » (Home opérationnelle)
│   │   ├── Bannière d'état système (Offline sécurisé / Synchronisation en cours)
│   │   ├── Carte active : « Prochaine Séance » ou « Séance en cours » (accès direct)
│   │   ├── Bouton Primaire Flottant (FAB) : « DÉMARRER MAINTENANT » (Start Meeting Now)
│   │   └── Cartes d'urgences : Réconciliations en attente / Approbations requises
│   │
│   ├── Onglet 2 : « Réunions » (Calendrier & Historique)
│   │   ├── Onglet "À venir" (Convocations, ordre du jour, documents préparatoires)
│   │   └── Onglet "Passées" (Accès aux documents officiels publiés)
│   │
│   └── Onglet 3 : « Mes Actions » (Engagements personnels)
│       ├── Liste des actions dont l'utilisateur est responsable
│       └── Interaction d'actualisation de statut (Open -> In Progress -> Done) + note
│
└── Écran Dédié Plein Écran : « Console de Capture / Séance Live »
    ├── Mode PASSIVE (Ambiance calme, voyant enregistrement, timer, état offline/sync)
    └── Mode ASSISTED (Pillules d'action rapide : Orateur, Agenda, Décision, Action, Note)
```

---

## 3. Les Trois Modes d'Expérience en Séance

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ CONTINUUM D'EXPÉRIENCE EN SÉANCE                                            │
├──────────────────────────┬──────────────────────────┬───────────────────────┤
│ 1. PASSIVE               │ 2. ASSISTED              │ 3. FACILITATED (Post) │
│ • 1 tap : Enregistrer    │ • Mode passif actif      │ • File de prise de    │
│ • Poser le téléphone     │ • + Actions rapides :    │   parole en direct    │
│ • Écran verrouillable    │   - Pointer l'ordre jour │ • Modération de Q&A   │
│ • Zéro clic exigé        │   - Marquer Décision     │   public (Panels)     │
│ • Zéro friction mentale  │   - Marquer Action       │ • Scrutins interactifs│
│                          │   - Pointer l'Orateur    │                       │
│ *100% autonome*          │ *Enrichit sans forcer*   │ *Extension modulaire* │
└──────────────────────────┴──────────────────────────┴───────────────────────┘
```

---

## 4. Écran de Capture Mobile (Surface Critique P0-M1)

### 4.1 Anatomie de l'Écran en Mode PASSIVE
* **En-tête (Status Bar Métier)** :
  * Badge d'état de persistance observé : `● Enregistrement local actif` (vert sobre) ou `⏳ En attente de sync` ou `✓ Synchronisé`.
  * Indicateur de batterie résiduelle et espace mémoire disponible estimé en heures de capture.
* **Zone Centrale (Affichage Ambiant Calme)** :
  * Titre de la séance en cours (ou *« Réunion improvisée du 28/09 »*).
  * Chronomètre géant discret (taille indicative ~56px) avec onde acoustique subtile attestant de la captation effective sans animation agressive.
  * Indication d'état précis : *« Enregistrement local actif — Vous pouvez verrouiller votre écran. »*
* **Zone Inférieure (Contrôle Sécurisé)** :
  * Bouton d'arrêt distinct : **« Maintenir pour Clôturer »** (Pattern *Hold-to-Stop*, cible initiale de 2 secondes à valider lors des tests d'ergonomie et d'accessibilité motrice ; tester 1.5s vs 2s vs confirmation modale). Règle produit : *L'arrêt d'une séance doit exiger une action intentionnelle hautement résistante aux manipulations accidentelles.*
  * Bouton d'accès optionnel au mode assisté : *« Afficher la console d'assistance (Assisted) »*.
* **Contrôles physiques** : L'utilisation des touches matérielles (boutons de volume) est explicitement **exclue du périmètre MVP** (hétérogénéité des OS, conflits de contrôle audio, découvrabilité) et réservée à des explorations expérimentales futures.

### 4.2 Anatomie du Tiroir ASSISTED (Action Sheet Contextuelle)
Lorsque le secrétaire déploie le mode assisté, un tiroir d'actions rapides apparaît au-dessus du contrôleur audio.
*Hypothèse initiale pour prototype : **jusqu'à 5 actions rapides prioritaires candidates*** :
1. **Pilule [Ordre du Jour]** : Affiche le point actif (ex: *« Point 2 : Budget »*). Un tap ouvre un sélecteur vertical compact pour changer de point ou ajouter un point improvisé.
2. **Pilule [Orateur]** : Affiche *« Orateur : [Inconnu] »*. Un tap ouvre la liste des participants récents pour pointer l'orateur rapidement.
3. **Pilule [Décision]** : Un tap rapide pose un marqueur d'arbitrage horodaté (`01:24:55 - Décision potentielle`). Un appui long permet de dicter ou saisir une phrase courte.
4. **Pilule [Action]** : Ouvre un micro-dialogue non modal : Sélection du porteur parmi les participants + libellé bref.
5. **Pilule [Note]** : Permet de saisir une note textuelle horodatée servant d'ancre prioritaire.

*Note de validation ergonomique : Le prototype mesurera l'usage effectif, le taux d'erreur, le temps de détournement du regard et la pertinence selon le type de réunion. Le nombre final d'actions et leur typologie pourront être réduits ou adaptés selon les données de test.*

---

## 5. Parcours du Démarrage Rapide : « Start Meeting Now » (P0-M2)

Pour les réunions d'urgence ou impromptues, la friction d'entrée est réduite au minimum :

```text
[Écran d'Accueil Mobile]
       │
       ▼ (1 Tap sur le bouton principal « DÉMARRER MAINTENANT »)
[Écran de Capture Immédiat]
       │
       ├── Le micro enregistre dès la première seconde (t=0)
       ├── Titre automatique : "Séance improvisée du 28 Sept. 14h30"
       └── Notification discrète en bas d'écran :
           « Enregistrement local actif. Vous pourrez associer un ordre du jour
              et des participants pendant ou après la séance. »
```
*(Hypothèse cible pour le prototype : accès et démarrage effectif de capture en < 3 secondes).*

---

## 6. États Réseau, Offline & Synchronisation : Refléter l'État Observé

L'UX de Reunitool refuse la sur-rassurance artificielle (ex: *« Votre audio est en sécurité »*) et communique avec rigueur **l'état technique réel et vérifié** :

| État Système Observé | Badge Visuel Mobile | Message Utilisateur (Microcopy Précise) | Comportement Système Sous-jacent |
| :--- | :--- | :--- | :--- |
| **RECORDING** | 🟢 `● Enregistrement local actif` | *« Capture audio en cours sur l'appareil. »* | Écriture continue sur stockage local. |
| **SAVED LOCALLY** | 🟢 `● Enregistré localement` | *« Données de séance persistées sur cet appareil. »* | Fichiers audio et métadonnées scellés localement. |
| **NETWORK UNAVAILABLE** | ⚪ `○ Réseau absent` | *« Connexion indisponible — la capture continue sur cet appareil. »* | Téléversement en pause, fonctionnement local complet. |
| **SYNC PENDING** | ⏳ `⏳ En attente de sync` | *« Enregistrement local terminé. En attente de connexion pour transfert. »* | Session fermée localement, prête pour téléversement dès reprise réseau. |
| **SYNCING** | 🔄 `🔄 Synchronisation...` | *« Transfert vers le serveur en cours (85%). »* | Téléversement par blocs chiffrés en tâche de fond. Chunks locaux conservés. |
| **SYNCED** | ☁️ `✓ Synchronisé` | *« Données transmises au serveur. Traitement disponible sur poste de travail. »* | Données consolidées sur le serveur. Conservation locale selon politique de rétention. |
| **RECORDING INTERRUPTED**| ⚠️ `⚠️ Enregistrement interrompu` | *« La captation a été suspendue par le système d'exploitation. »* | Notification immédiate avec option de reprise manuelle ou automatique. |
| **RECOVERY AVAILABLE** | ⚠️ `⚠️ Récupération disponible` | *« Une séance précédente a été interrompue. 1h42 d'audio sont prêtes à être traitées. »* | Bouton d'action directe : « Reprendre » ou « Finaliser la séance ». |
| **STORAGE LOW** | ⚠️ `⚠️ Espace stockage faible` | *« Moins de 500 Mo disponibles. Veuillez libérer de l'espace ou clôturer la séance. »* | Alerte préventive avant saturation de la mémoire interne. |
| **MICROPHONE UNAVAILABLE**| 🚫 `🚫 Micro indisponible` | *« Le micro est utilisé par une autre application ou non autorisé. »* | Alerte immédiate bloquante invitant à vérifier les permissions OS. |

---

## 7. Gestion des Interruptions OS (Appels Entrants, Alertes Système)

Principe fondamental :
> **« Never imply continuous capture when continuity cannot be proven. »**
L'application ne promet jamais une continuité magique face aux événements imprévisibles de l'OS.

**Flux UX générique face aux interruptions** :
`Capture active` $\rightarrow$ `Interruption OS détectée (appel téléphonique entrant, alarme, etc.)` $\rightarrow$ `Observation et affichage de l'état réel` $\rightarrow$ `Reprise dès que techniquement possible` $\rightarrow$ `Notification claire de tout intervalle incertain ou manquant`.

1. **Appel téléphonique entrant** :
   * L'application intercepte la suspension du flux audio par l'OS.
   * L'écran affiche un bandeau d'alerte précis : *« Enregistrement suspendu (Appel entrant). 42 minutes enregistrées localement avant l'appel. »*
   * À la clôture de l'appel, si la reprise est possible, l'interface signale clairement la discontinuité :
     `Intervalle incertain détecté : 14:32:08 – 14:32:31 (audio non capté pendant l'appel)`.
   * Deux boutons d'action explicites : « Reprendre l'enregistrement » et « Clôturer la séance ».
2. **Décharge batterie imminente (Batterie < 5%)** :
   * Alerte sonore discrète et vibration haptique.
   * Message : *« Batterie critique (<5%). Données écrites sur le disque local jusqu'à cette seconde. Branchez l'appareil pour poursuivre. »*

---

## 8. Espace de Réconciliation Web (Surface Critique P0-W1)

L'écran de réconciliation post-séance refuse l'écueil du cockpit à 4 panneaux saturés. Il adopte une **architecture maître-détail à 2 volets dynamiques** :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ BARRE SUPÉRIEURE : Séance CODIR du 28/09 | Statut: REVUE DU SECRÉTAIRE     │
│ [Lecteur Audio Général Synchronisé : 00:23:14 / 01:45:00] [▶] [⏪15s] [⏩15s] │
├──────────────────────────────────────┬──────────────────────────────────────┤
│ PANNEAU GAUCHE : FLUX DÉBATS (60%)   │ PANNEAU DROIT : FILE DE REVUE (40%)  │
│                                      │                                      │
│ Point d'ordre du jour : 2. Budget    │ Synthèse : 6 Décisions | 8 Actions   │
│                                      │                                      │
│ [00:22:45] Mamadou Traoré :          │ ┌──────────────────────────────────┐ │
│ « Concernant l'enveloppe digitale,   │ │ CARTE 1 : DÉCISION (DRAFT_AI)    │ │
│ nous devons trancher aujourd'hui.    │ │ "Validation budget digital 10M"  │ │
│ Je propose 10 millions pour le T4. » │ │ Preuve : 00:23:14 [Écouter 15s]  │ │
│                                      │ │ Orateur : Idrissa (Président)    │ │
│ [00:23:14] Idrissa (Président) :     │ │                                  │ │
│ « Accordé. Validons ce montant. »    │ │ [✓ Confirmer] [✎ Modifier] [✕]   │ │
│  ┌─────────────────────────────────┐ │ └──────────────────────────────────┘ │
│  │ 🏷 DÉCISION POTENTIELLE         │ │                                      │
│  │ "Budget digital validé à 10M"   │ │ ┌──────────────────────────────────┐ │
│  └─────────────────────────────────┘ │ │ CARTE 2 : ACTION (DRAFT_AI)      │ │
│                                      │ │ "Préparer plan média"            │ │
│ [00:23:30] SPEAKER_UNKNOWN :         │ │ Assigné à : Patrick | Éch: 15/10 │ │
│ « Qui prépare le plan média ? »      │ │ Preuve : 00:23:45 [Écouter 10s]  │ │
│                                      │ │ [✓ Confirmer] [✎ Modifier] [✕]   │ │
│                                      │ └──────────────────────────────────┘ │
└──────────────────────────────────────┴──────────────────────────────────────┘
```

### Principes Clés d'Interaction de la Réconciliation
* **Navigation Bidirectionnelle (Provenance Réversible)** :
  * Cliquer sur une carte d'inférence dans le panneau droit surligne instantanément le paragraphe source à gauche et positionne la tête de lecture audio sur la phrase exacte.
  * Inversement, cliquer sur une étiquette d'inférence dans le transcript ouvre la carte correspondante dans le panneau droit.
* **Revue Séquentielle Sans Friction (Card Flow)** :
  * Le secrétaire peut traiter la file carte par carte à l'aide de raccourcis clavier (`Entrée` pour Confirmer, `Suppr` pour Rejeter, `Espace` pour réécouter l'extrait de preuve de 15s).
  * **Interdiction stricte de validation en masse aveugle** pour les décisions formelles.
* **Réattribution Groupée Sécurisée des Locuteurs (Cluster Reassignment)** :
  * Ne jamais supposer `SPEAKER_02 == Mamadou` avec certitude automatique après une seule correction.
  * Interaction de revue assistée :
    * L'interface indique : *« 14 segments probablement associés à ce cluster (indice de confiance disponible) »*.
    * Contrôles : `[Prévisualiser les segments]` `[Appliquer à la sélection]` `[Appliquer aux correspondances probables]` `[Annuler]`.
    * Possibilité d'exclure manuellement des segments ambigus avant application.
    * Réversibilité complète (`Undo`) et traçabilité systématique dans la piste d'audit.

---

## 9. Langage Visuel du Truth Tiering

Les états de véracité ne doivent **jamais** être distingués uniquement par la couleur. Ils combinent quatre signaux cognitifs :
> **Formule : `Icon/Shape + Text Label + Visual Treatment + Provenance`**

*(Note sur l'iconographie : Les symboles 🤖, 👤, 🛡️, ⚠️ ci-dessous constituent des représentations conceptuelles pour les spécifications de cadrage. L'iconographie finale accessible sera définie dans le Design System final).*

### 9.1 États Spécifiques par Objet Métier (Alignement PRD Normalisé)

Le produit ne plaque pas une state machine unique universelle sur des objets de nature différente :

#### A. Inférences & Extractions (Speech-to-Text & Analyse IA)
* **`DRAFT_AI`** : `[Icon IA] Suggestion IA :` | Bordure pointillée | Fond tramé violet clair | Inférence algorithmique brute non vérifiée.
* **`UNCERTAIN / NEEDS_REVIEW`** : `[Icon Alerte] Arbitrage Requis :` | Bordure ambre | Fond jaune doux | Débat ambigu, chevauchement (`OVERLAPPING_SPEECH`), locuteur non identifié (`SPEAKER_UNKNOWN`).
* **`CONFIRMED_HUMAN`** : `[Icon Humain] Confirmé :` | Bordure pleine bleue | Fond neutre | Vérifié, corrigé ou validé par le Secrétaire de séance.
* **`DISCARDED`** : `[Icon Rejet] Rejeté :` | Texte barré, grisé | Écarté par l'opérateur, conservé uniquement en audit.

#### B. Décisions & Résolutions Métier
* **`PROPOSED`** : Arbitrage formulé lors des débats ou annoté en séance, en attente de formalisation.
* **`RATIFIED`** : Décision actée et validée par le secrétaire dans le relevé de séance.
* **`OFFICIAL`** : Décision publiée dans un document officiel approuvé par l'autorité compétente.

#### C. Documents & Procès-Verbaux
* **`DRAFT`** : Document de travail en cours d'assemblage ou d'édition narrative.
* **`REVIEWED`** : Version finalisée par le secrétaire et transmise pour approbation exécutive.
* **`OFFICIAL_PUBLISHED`** : Version officielle approuvée, scellée de manière immuable pour diffusion.

---

## 10. Espace Documentaire & Séparation Déterministe (P0-W2)

Dans l'onglet Documents de la console Web, l'interface scinde clairement les deux natures de contenu :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ GABARIT ACTIF : Procès-Verbal Officiel CODIR (Format Développé)            │
├─────────────────────────────────────────────────────────────────────────────┤
│ 🔒 PROJECTIONS DÉTERMINISTES (Directement issues du Meeting Record)         │
│ • Date & Lieu : 28 Septembre 2026, Siège Social, Salle du Conseil           │
│ • Bureau : Idrissa (Président), Mariam (Secrétaire)                        │
│ • Quorum : Contrôle réussi selon OHADA_BOARD @ v1.0 (6/8 présents)         │
│ • Scrutins : Résolution #1 adoptée à l'unanimité (6 voix pour)              │
│ [Modifier dans le Meeting Record...] (Traçabilité audit systématique)       │
├─────────────────────────────────────────────────────────────────────────────┤
│ ✍️ RÉCIT NARRATIF GÉNÉRÉ (Assisté par IA - Entièrement éditable par l'humain)│
│                                                                             │
│ [Éditeur WYSIWYG épuré]                                                     │
│ « Après ouverture de la séance par le Président, le Directeur Commercial a  │
│ présenté les performances du troisième trimestre. Les débats ont porté sur │
│ l'allocation budgétaire du canal digital... »                               │
│                                                                             │
│ [Bouton : Régénérer la synthèse] [Bouton : Réinitialiser au texte d'origine] │
├─────────────────────────────────────────────────────────────────────────────┤
│ ACTIONS : [👁 Prévisualiser PDF] [📥 Exporter DOCX] [Transmettre pour Revue]  │
└─────────────────────────────────────────────────────────────────────────────┘
```

* **Principe d'intégrité déterministe** :
  * **`LLM must not rewrite deterministic fields.`** L'IA ne peut en aucun cas reformuler ou interpoler les présences, le quorum, les mentions de bureau ou les résultats de scrutin.
  * Avant approbation, si une donnée déterministe est inexacte, la modification s'opère au niveau du `Meeting Record` avec traçabilité d'audit, ce qui met à jour dynamiquement la projection documentaire.

---

## 11. Surface d'Approbation Officielle (Surface Critique P0-W3)

Le Président (Idrissa) dispose d'une interface épurée dédiée à l'approbation exécutive (sans prétention de signature électronique certifiée au MVP) :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ CONSOLE D'APPROBATION : Revue du Procès-Verbal de Conseil du 28/09          │
├─────────────────────────────────────────────────────────────────────────────┤
│ 1. ÉVALUATION DE COMPLÉTUDE : Contrôle réussi selon OHADA_BOARD @ v1.0      │
│    ✓ Condition de quorum du Rule Pack satisfaite (6/8 membres présents)     │
│    ✓ Mentions de bureau complètes                                           │
│    ℹ Signatures formelles attendues selon statuts : 2 (Président + Admin)  │
│      État : Enregistrement externe requis post-publication                  │
├─────────────────────────────────────────────────────────────────────────────┤
│ 2. RELEVÉ DES DÉCISIONS SOUMISES À PUBLICATION :                            │
│    • Décision 1 : Lancement officiel du plan de recrutement 2027           │
│    • Décision 2 : Budget de la campagne digitale arrêté à 10 000 000 FCFA   │
│    • Décision 3 : Approbation des comptes intermédiaires                    │
├─────────────────────────────────────────────────────────────────────────────┤
│ 3. ACTIONS ENGAGÉES : 4 actions assignées (Patrick: 2, Mamadou: 1, Aïcha: 1) │
├─────────────────────────────────────────────────────────────────────────────┤
│ 4. PRÉVISUALISATION DU DOCUMENT OFFICIEL FINAL (Document projeté / PDF)     │
├─────────────────────────────────────────────────────────────────────────────┤
│ DÉCISION EXÉCUTIVE DU PRÉSIDENT :                                           │
│ [Demander des Corrections]          [✓ APPROUVER COMME VERSION OFFICIELLE]  │
└─────────────────────────────────────────────────────────────────────────────┘
```

* **Règles de vocabulaire juridique & Rule Pack** :
  * Le produit évalue les données selon une règle de conformité configurée (`Contrôle réussi selon OHADA_BOARD @ v1.0`), il ne rend pas de jugement juridique autonome et ne garantit pas une "conformité légale absolue".
  * Les signatures juridiques requises par les statuts sont affichées dans leur état propre (`Signatures attendues` : `Pending`, `Recorded`, `External`, `Not applicable`).
  * L'approbation applicative par le Président fait passer le document au statut `OFFICIAL_PUBLISHED`, avec historique immuable et conservation de la piste d'audit.

---

## 12. Suivi des Engagements & Boucle N $\rightarrow$ N+1 (P0-W4)

### 12.1 Vue « Mes Engagements » pour le Porteur d'Action (Patrick)
* Carte simple et ciblée :
  * Titre de l'action.
  * Séance d'origine : *« Issu du CODIR du 28/09 »*.
  * Date d'échéance : *« Échéance : 15 Octobre 2026 (dans 8 jours) »*.
  * Bouton d'accès au contexte : `[🔊 Écouter l'extrait source (18s)]`.
  * Sélecteur de statut segmenté : `[À FAIRE] [EN COURS] [BLOQUÉ] [TERMINÉ]`.
  * Champ optionnel : *« Note d'avancement brève (ex: devis validés) »* (MVP SHOULD).

### 12.2 Vue de Continuité N $\rightarrow$ N+1 pour le Secrétaire
Lors de la création de la séance N+1, un bloc contextuel apparaît dans l'éditeur d'ordre du jour :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ 🔄 CONTINUITÉ : 3 Actions de la séance précédente sont encore ouvertes      │
├─────────────────────────────────────────────────────────────────────────────┤
│ [✓] 1. Finaliser le plan média (Patrick) - Éch: 15/10 - Statut: EN COURS     │
│ [✓] 2. Transmettre le rapport d'audit (Aïcha) - Éch: 05/10 - Statut: BLOQUÉ │
│ [ ] 3. Réviser la grille tarifaire (Mamadou) - Éch: 28/09 - Statut: TERMINÉ │
├─────────────────────────────────────────────────────────────────────────────┤
│ [Bouton : Insérer les actions cochées au point 1 de l'Ordre du Jour N+1]     │
└─────────────────────────────────────────────────────────────────────────────┘
```
* Les actions terminées sont décochées par défaut et présentées pour simple information.
* Aucune injection silencieuse : le secrétaire valide explicitement les éléments reportés.

---

## 13. Inventaire des Écrans & Surfaces Produit

| ID Écran | Nom de la Surface | Plateforme | Persona Principal | Rôle & Objectif | Action Primaire | Actions Secondaires | Criticité |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **SCR-M01** | Accueil Opérationnel | Mobile | P-1, P-3, P-4 | Vue du jour, statut persistance observé, actions | Démarrer Maintenant | Ouvrir séance du jour, mes actions | `MVP MUST` |
| **SCR-M02** | Capture Passive (Ambiance) | Mobile | P-1 | Enregistrement calme, voyant, état persistance réel | Hold-to-Stop (~2s cible) | Ouvrir mode Assisted, verrouiller écran | `MVP MUST` |
| **SCR-M03** | Console Assisted (Tiroir) | Mobile | P-1 | Marquage live rapide (jusqu'à 5 actions candidates)| Pointer Orateur | Marquer Décision/Action, changer point | `MVP MUST` |
| **SCR-M04** | Mes Engagements Mobile | Mobile | P-3 | Suivi personnel des tâches assignées (My Actions) | Changer Statut | Écouter preuve audio, ajouter note | `MVP MUST` |
| **SCR-W01** | Tableau de Bord Personnel | Web | P-1, P-2 | Cockpit des urgences et séances | Planifier Séance | Accéder à la revue, voir approbations | `MVP MUST` |
| **SCR-W02** | Préparation & Ordre du Jour | Web | P-1 | Structuration, rôles, Rule Pack, actions N->N+1 | Envoyer Convocations | Ajouter pièces, voir registre de séance | `MVP MUST` |
| **SCR-W03** | Espace de Réconciliation | Web | P-1 | Réconciliation audio / transcript / inférences | Confirmer Inférence | Réécouter extrait, réattribuer cluster | `MVP MUST` |
| **SCR-W04** | Espace Documentaire 4D | Web | P-1 | Édition récit, projections déterministes, export | Exporter PDF/DOCX | Transmettre pour approbation, régénérer | `MVP MUST` |
| **SCR-W05** | Surface d'Approbation Officielle | Web | P-2 | Évaluation Rule Pack et approbation officielle | Approuver Version Officielle | Demander corrections, examiner document | `MVP MUST` |
| **SCR-W06** | Reporting Organisationnel Actions| Web | P-1, P-2, P-3 | Reporting consolidé transverse (toutes séances) | Filtrer / Exporter | Relance globale, analyse d'avancement | `SCOPE TO VALIDATE / MVP SHOULD` |
| **SCR-W07** | Admin & Rule Packs | Web | Org Admin | Paramétrage organisation, modèles, purge | Activer Rule Pack | Gérer membres, permissions, rétention | `MVP MUST` |

*Note sur le périmètre des Actions au MVP* :
* **MVP MUST** : `Mes Actions` (personnelles, `SCR-M04` et cockpit), `Actions de la Séance` (rattachées au Meeting Record dans `SCR-W02`), et `Continuité N → N+1` (préparation de la séance suivante).
* **SCOPE TO VALIDATE / MVP SHOULD** : `SCR-W06` (vue transverse exhaustive multi-séances, relances globales, export consolidé organisationnel), soumis à arbitrage final PO lors des tests prototypes.

---

## 14. Réponses aux 10 Questions de Cadrage UX

1. **Le bouton Record mérite-t-il une destination centrale sur mobile ?**
   * *Réponse UX* : **Oui**, sous la forme d'un bouton d'action principal au bas de l'écran d'accueil mobile, déclenchant instantanément le parcours *Start Meeting Now*.
2. **Nombre maximum d'actions rapides visibles en mode Assisted ?**
   * *Réponse UX* : **Hypothèse initiale candidate de 5 actions maximum** (Ordre du Jour, Orateur, Décision, Action, Note). Le prototype testera l'usage effectif, le taux d'erreur et le temps de détournement du regard.
3. **Agenda + Orateur + Marqueur peuvent-ils cohabiter ?**
   * *Réponse UX* : **Oui, grâce à une barre d'état segmentée** où le point d'ordre du jour et l'orateur en cours sont affichés comme des puces d'état consultables en permanence, les déclencheurs d'action étant logés dans le tiroir.
4. **Comment éviter que le Reconciliation Workspace devienne un cockpit à 4 panneaux ?**
   * *Réponse UX* : **Par une structure maître-détail à 2 volets** (débats chronologiques à gauche, file de réconciliation séquentielle à droite). Le lecteur audio est hébergé dans un bandeau transversal supérieur persistant.
5. **Comment montrer la provenance sans alourdir l'interface ?**
   * *Réponse UX* : **Par des cartes de preuve compactes** affichant l'horodatage et un bouton d'écoute rapide (`[🔊 00:14:22]`). Les détails d'analyse n'apparaissent qu'à la demande (Progressive Disclosure).
6. **Comment rendre les états d'intégrité immédiatement compréhensibles ?**
   * *Réponse UX* : **Par un quadruple encodage sémiotique** : `Icon/Shape + Text Label + Visual Treatment + Provenance`, adapté aux state machines distinctes de chaque entité métier (Inférences, Décisions, Documents).
7. **Comment corriger rapidement 50+ changements de locuteurs ?**
   * *Réponse UX* : **Par la réattribution groupée sécurisée de cluster**. Le système propose une sélection prévisualisable des segments correspondants avec indice de confiance, possibilité d'exclusion manuelle, annulation (`Undo`) et trace d'audit.
8. **Comment gérer une réunion de 3h sans timeline inexploitable ?**
   * *Réponse UX* : **Par le découpage en blocs d'ordre du jour**. La timeline est fragmentée par point d'ordre du jour ; l'utilisateur navigue d'abord par chapitre de débat.
9. **Quelles actions doivent être Keyboard-First sur desktop ?**
   * *Réponse UX* : `Espace` (Play/Pause audio), `J` / `L` (Recul / Avance 10s), `Entrée` (Confirmer la carte active), `Suppr` (Rejeter la carte active), `Flèche Bas` (Passer au point suivant).
10. **Où utiliser le Progressive Disclosure ?**
    * *Réponse UX* : Sur les métadonnées de Rule Pack (alertes et statut synthétique affichés d'abord, détail des règles à la demande) et sur la piste d'audit (réservée aux habilités `audit.read`).

---

## 15. Plan de Validation par Prototype (UX Testing Hypotheses & Gates)

Avant toute décision de développement définitif, les hypothèses ergonomiques suivantes seront éprouvées sur des prototypes interactifs afin d'établir les budgets UX réels :

1. **Gate Mobile Capture (Start Meeting Now & Résilience)** :
   * *Hypothèse de test* : Cible initiale d'accès et démarrage effectif de capture en < 3 secondes ; compréhension immédiate et sans équivoque de l'état de persistance locale observé, sans anxiété réseau.
2. **Gate Console Assisted (Marquage en Séance)** :
   * *Hypothèse de test* : Le secrétaire effectue un pointage d'orateur ou marque une décision candidate avec une distraction visuelle minimale (cible initiale d'attention < 2 secondes), sans perturber son écoute de la réunion.
3. **Gate Réconciliation Web (Efficacité & Sécurité Cognitive)** :
   * *Hypothèse de test* : Le traitement séquentiel au clavier assisté par les preuves audio permet un gain de temps significatif par rapport à une réécoute manuelle intégrale, avec zéro validation par inadvertance d'inférence erronée.
4. **Gate Approbation Officielle (Revue Exécutive & Rule Pack)** :
   * *Hypothèse de test* : Le Président appréhende l'ensemble des résolutions clés et des alertes de conformité du Rule Pack en moins de 60 secondes avant d'engager son approbation officielle pour publication.

