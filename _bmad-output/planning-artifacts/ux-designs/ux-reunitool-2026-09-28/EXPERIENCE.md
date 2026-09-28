---
title: "UX Experience Specification: Reunitool"
created: 2026-09-28
updated: 2026-09-28
status: final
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
2. **Le Président (Idrissa)** : Décideur pressé. Son modèle mental est celui du **parafeur officiel** : il veut voir en un coup d'œil les décisions arrêtées, les anomalies de complétude signalées par le Rule Pack, et signer formellement d'un geste.
3. **Le Porteur d'Action (Patrick)** : Exécutant opérationnel. Son modèle mental est un **carnet d'engagements sourcés** : *« Qu'ai-je promis ? Pour quand ? Pourquoi ? »*. Il a besoin d'accéder au contexte oral exact de son engagement sans relire un PV de 15 pages.
4. **Le Contributeur (Aïcha)** : Membre d'instance. Son modèle mental est la **consultation préparatoire et la transparence des délibérations** publiées.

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
│       └── Onglet Piste d'Audit (Historique chronologique immuable des événements)
│
├── 3. Registre d'Actions de l'Organisation (Action Register)
│   ├── Vue tabulaire des engagements (Responsable, Titre, Séance source, Échéance, Statut)
│   └── Filtres contextuels (Par porteur, en retard, séance N / N+1)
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
  * Badge de connectivité rassurant : `● Local Sécurisé` (vert/ambre) ou `☁ Synchronisé`.
  * Indicateur de batterie résiduelle et espace mémoire disponible estimé en heures de capture.
* **Zone Centrale (Affichage Ambiant Calme)** :
  * Titre de la séance en cours (ou *« Réunion improvisée du 28/09 »*).
  * Chronomètre géant discret : `01:24:12` avec onde sinusoïdale subtile attestant de la captation acoustique effective (l'utilisateur sait que le micro capte sans animation agressive).
  * Indication d'état : *« Enregistrement local en cours — Vous pouvez verrouiller votre écran. »*
* **Zone Inférieure (Contrôle Sécurisé)** :
  * Bouton d'arrêt distinct : **« Glisser ou Maintenir pour Clôturer »** (Hold-to-Stop 2 secondes) pour interdire tout arrêt accidentel par inadvertance.
  * Bouton d'accès optionnel au mode assisté : *« Afficher la console d'assistance (Assisted) »*.

### 4.2 Anatomie du Tiroir ASSISTED (Action Sheet Contextuelle)
Lorsque le secrétaire déploie le mode assisté, une rangée inférieure de **5 pilules d'action rapide** apparaît au-dessus du contrôleur audio :
1. **Pilule [Ordre du Jour]** : Affiche le point actif (ex: *« Point 2 : Budget »*). Un tap ouvre un sélecteur vertical compact pour changer de point ou ajouter un point improvisé.
2. **Pilule [Orateur]** : Affiche *« Orateur : [Inconnu] »*. Un tap ouvre la liste des 5 participants récents pour pointer l'orateur en 1 seconde.
3. **Pilule [Décision]** : Un tap rapide pose un marqueur d'arbitrage horodaté (`01:24:55 - Décision potentielle`). Un appui long permet de dicter ou saisir une phrase courte.
4. **Pilule [Action]** : Ouvre un micro-dialogue non modal : Sélection du porteur parmi les participants + libellé bref.
5. **Pilule [Note]** : Permet de saisir une note textuelle horodatée servant d'ancre prioritaire.

---

## 5. Parcours du Démarrage Rapide : « Start Meeting Now » (P0-M2)

Pour les réunions d'urgence ou impromptues, la friction d'entrée est réduite à zéro :

```text
[Écran d'Accueil Mobile]
       │
       ▼ (1 Tap sur le FAB rouge « DÉMARRER MAINTENANT »)
[Écran de Capture Immédiat]
       │
       ├── Le micro enregistre dès la première seconde (t=0)
       ├── Titre automatique : "Séance improvisée du 28 Sept. 14h30"
       └── Notification discrète en bas d'écran :
           « Enregistrement actif. Vous pourrez associer un ordre du jour
              et des participants pendant ou après la séance. »
```

---

## 6. États Réseau, Offline & Synchronisation : Le Langage Rassurant

L'expérience hors-ligne de Reunitool est conçue pour être **apaisante et déterministe** :

| État Système | Badge Visuel Mobile | Message Utilisateur (Microcopy) | Comportement Système |
| :--- | :--- | :--- | :--- |
| **Enregistrement Offline** | 🟢 `● Local Sécurisé` | *« Enregistré sur l'appareil. Aucun réseau nécessaire, votre audio est en sécurité. »* | Écriture continue sur stockage interne. Téléversement en pause. |
| **Synchronisation en cours** | 🔄 `☁ Synchronisation...` | *« Réseau rétabli. Envoi des données vers le serveur sécurisé (85%). »* | Upload par blocs en tâche de fond. Chunks locaux conservés. |
| **Séance synchronisée** | ☁️ `✓ Enregistré & Synchronisé` | *« Données transmises avec succès. Traitement serveur prêt. »* | Données consolidées sur le serveur. Conservation locale selon Retention Policy. |
| **Incident / Reprise (Recovery)** | ⚠️ `⚠️ Récupération disponible` | *« Une séance précédente a été interrompue. 1h42 d'audio sont prêtes à être traitées. »* | Bouton d'action directe : « Reprendre » ou « Finaliser la séance ». |

---

## 7. Gestion des Interruptions en Séance

1. **Appel téléphonique entrant** :
   * L'application intercepte la suspension micro par l'OS.
   * L'écran affiche un bandeau ambre : *« Enregistrement suspendu (Appel entrant). Vos 42 premières minutes sont sauvegardées. »*
   * Deux boutons d'action : « Reprendre l'enregistrement » et « Clôturer définitivement la séance ».
2. **Décharge batterie imminente (Batterie < 5%)** :
   * Alerte sonore discrète et vibration.
   * Message : *« Batterie critique. Tous les segments sont enregistrés sur disque. Branchez l'appareil ou clôturez la séance pour sécuriser le traitement. »*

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

---

## 9. Langage Visuel du Truth Tiering

Les états de véracité ne doivent **jamais** être distingués uniquement par la couleur. Ils combinent quatre signaux cognitifs :

| Statut d'Intégrité | Icône | Préfixe Textuel | Traitement Graphique | Signification Métier |
| :--- | :---: | :--- | :--- | :--- |
| **DRAFT_AI** | 🤖 | `Suggestion IA :` | Bordure pointillée violette, fond tramé léger | Inférence algorithmique. N'engage en rien l'organisation. |
| **UNCERTAIN** | ⚠️ | `Arbitrage Incertain :` | Bordure ambre, badge point d'exclamation | Débat ambigu ou absence de formule claire. Revue requise. |
| **CONFIRMED_HUMAN** | 👤 | `Confirmé :` | Bordure pleine bleue, fond plein neutre | Vérifié et validé par le Secrétaire de séance. |
| **OFFICIAL_APPROVED** | 🛡️ | `Officiel Approuvé :` | Bordure verte pleine, badge bouclier officiel | Approuvé par l'autorité compétente. Artefact historique figé. |
| **DISCARDED** | ✕ | `Rejeté :` | Texte barré, grisé, replié par défaut | Écarté par le secrétaire. Conservé uniquement en audit. |

---

## 10. Espace Documentaire & Séparation Déterministe (P0-W2)

Dans l'onglet Documents de la console Web, l'interface scinde clairement les deux natures de contenu :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ GABARIT ACTIF : Procès-Verbal Officiel CODIR (Format Développé)            │
├─────────────────────────────────────────────────────────────────────────────┤
│ 🔒 CHAMPS DÉTERMINISTES (Issus directement du Meeting Record - Non altérés)│
│ • Date & Lieu : 28 Septembre 2026, Siège Social, Salle du Conseil           │
│ • Bureau : Idrissa (Président), Mariam (Secrétaire)                        │
│ • Quorum : 6 membres présents sur 8 (Condition Art. 454 respectée)         │
│ • Scrutins : Résolution #1 adoptée à l'unanimité (6 voix pour)              │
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
│ ACTIONS : [👁 Prévisualiser PDF] [📥 Exporter DOCX] [Soumettre pour Signature] │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 11. Expérience d'Approbation du Président (Surface Critique P0-W3)

Le Président (Idrissa) dispose d'une interface épurée type **« Parafeur Exécutif »** :

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ PARAFEUR OFFICIEL : Approbation du PV de Conseil du 28/09                   │
├─────────────────────────────────────────────────────────────────────────────┤
│ 1. ÉVALUATION DE COMPLÉTUDE : Rule Pack OHADA_BOARD @ v1.0                  │
│    ✓ Quorum statutaire atteint (6/8 présents)                               │
│    ✓ Mentions de bureau complètes                                           │
│    ✓ 2 signatures attendues (Président + 1 Administrateur)                  │
├─────────────────────────────────────────────────────────────────────────────┤
│ 2. RELEVÉ DES DÉCISIONS SOUMISES À FORMALISATION :                         │
│    • Décision 1 : Lancement officiel du plan de recrutement 2027           │
│    • Décision 2 : Budget de la campagne digitale arrêté à 10 000 000 FCFA   │
│    • Décision 3 : Approbation sans réserve des comptes intermédiaires        │
├─────────────────────────────────────────────────────────────────────────────┤
│ 3. ACTIONS ENGAGÉES : 4 actions assignées (Patrick: 2, Mamadou: 1, Aïcha: 1) │
├─────────────────────────────────────────────────────────────────────────────┤
│ 4. PRÉVISUALISATION DU DOCUMENT OFFICIEL FINAL (PDF généré)                 │
├─────────────────────────────────────────────────────────────────────────────┤
│ DÉCISION FORMELLE DU PRÉSIDENT :                                            │
│ [Demander des Corrections]              [✓ APPROUVER & SIGNER LE DOCUMENT]   │
└─────────────────────────────────────────────────────────────────────────────┘
```

* Un clic sur « Approber & Signer » ouvre une boîte de confirmation solennelle : *« En confirmant, ce procès-verbal sera scellé au statut officiel v1.0. Toute modification ultérieure nécessitera un acte rectificatif formel. »*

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
| **SCR-M01** | Accueil Opérationnel | Mobile | P-1, P-3, P-4 | Vue du jour, statut sync, accès actions | Start Meeting Now | Ouvrir séance du jour, voir mes actions | `MVP MUST` |
| **SCR-M02** | Capture Passive (Ambiance) | Mobile | P-1 | Enregistrement calme, voyant, audio safe | Hold-to-Stop (2s) | Ouvrir mode Assisted, verrouiller écran | `MVP MUST` |
| **SCR-M03** | Console Assisted (Tiroir) | Mobile | P-1 | Marquage live rapide (orateur, décision) | Pointer Orateur | Marquer Décision/Action, changer point | `MVP MUST` |
| **SCR-M04** | Mes Engagements Mobile | Mobile | P-3 | Suivi personnel des tâches de réunion | Changer Statut | Écouter preuve audio, ajouter note | `MVP MUST` |
| **SCR-W01** | Tableau de Bord Personnel | Web | P-1, P-2 | Cockpit des urgences et séances | Planifier Séance | Accéder à la revue, voir approbations | `MVP MUST` |
| **SCR-W02** | Préparation & Ordre du Jour | Web | P-1 | Structuration ordre jour, rôles, Rule Pack | Envoyer Convocations | Ajouter pièces jointes, importer N->N+1 | `MVP MUST` |
| **SCR-W03** | Espace de Réconciliation | Web | P-1 | Réconciliation audio / transcript / inférences | Confirmer Inférence | Réécouter extrait, réattribuer orateur | `MVP MUST` |
| **SCR-W04** | Espace Documentaire 4D | Web | P-1 | Édition récit, contrôle déterministe, export | Exporter PDF/DOCX | Soumettre pour approbation, régénérer | `MVP MUST` |
| **SCR-W05** | Parafeur d'Approbation | Web | P-2 | Contrôle Rule Pack et signature officielle | Approuver & Signer | Demander corrections, feuilleter PDF | `MVP MUST` |
| **SCR-W06** | Registre d'Actions Global | Web | P-1, P-2, P-3 | Vue consolidée des engagements | Filtrer par Statut | Relancer porteur, exporter tableau | `MVP MUST` |
| **SCR-W07** | Admin & Rule Packs | Web | Org Admin | Paramétrage organisation, modèles, purge | Activer Rule Pack | Gérer membres, définir rétention | `MVP MUST` |

---

## 14. Réponses aux 10 Questions de Cadrage UX

1. **Le bouton Record mérite-t-il une destination centrale sur mobile ?**
   * *Réponse UX* : **Oui**, sous la forme d'un Floating Action Button (FAB) proéminent au bas de l'écran d'accueil mobile, déclenchant instantanément le parcours *Start Meeting Now*.
2. **Nombre maximum d'actions rapides visibles en mode Assisted ?**
   * *Réponse UX* : **5 actions maximum** (Orateur, Agenda, Décision, Action, Note). Au-delà, la charge cognitive dépasse la capacité d'attention partagée du secrétaire.
3. **Agenda + Orateur + Marqueur peuvent-ils cohabiter ?**
   * *Réponse UX* : **Oui, grâce à une barre d'état segmentée** où le point d'ordre du jour et l'orateur en cours sont affichés comme des puces d'état cliquables permanentes, les boutons d'action étant disposés juste en dessous.
4. **Comment éviter que le Reconciliation Workspace devienne un cockpit à 4 panneaux ?**
   * *Réponse UX* : **Par une structure maître-détail à 2 volets**. Le panneau gauche affiche les débats chronologiques ; le panneau droit est une file d'inspection carte par carte. Le lecteur audio est logé dans une barre transversale supérieure persistante.
5. **Comment montrer la provenance sans alourdir l'interface ?**
   * *Réponse UX* : **Par des cartes de preuve compactes** affichant simplement l'intervalle de temps et un bouton de lecture 15s (`[🔊 00:14:22]`). L'analyse juridique détaillée n'apparaît que sur demande (Progressive Disclosure).
6. **Comment rendre les états IA / Humain / Officiel immédiatement compréhensibles ?**
   * *Réponse UX* : **Par un quadruple encodage** : Icône distincte (🤖 vs 👤 vs 🛡️) + Préfixe textuel explicite + Style de bordure (pointillée vs pleine) + Couleur de tonalité (violet tramé vs bleu vs vert).
7. **Comment corriger rapidement 50+ changements de locuteurs ?**
   * *Réponse UX* : **Par la réattribution globale assistée**. Lorsque le secrétaire réattribue un cluster `SPEAKER_UNKNOWN` ou `SPEAKER_02` à Mamadou, le système propose : *« Appliquer à l'ensemble des 14 interventions de cette voix dans la séance ? »*.
8. **Comment gérer une réunion de 3h sans timeline inexploitable ?**
   * *Réponse UX* : **Par le découpage en blocs d'ordre du jour**. La timeline globale est fragmentée par point d'ordre du jour ; l'utilisateur navigue d'abord par chapitre de débat avant de descendre à la minute.
9. **Quelles actions doivent être Keyboard-First sur desktop ?**
   * *Réponse UX* : `Espace` (Play/Pause audio), `J` / `L` (Recul / Avance rapide 10s), `Entrée` (Confirmer la carte active), `Suppr` (Rejeter la carte active), `Flèche Bas` (Passer à l'élément suivant).
10. **Où utiliser le Progressive Disclosure ?**
    * *Réponse UX* : Sur les métadonnées de Rule Pack (seules les anomalies et le statut global s'affichent par défaut ; le détail des articles de loi est dépliable) et sur la piste d'audit (masquée par défaut dans un onglet dédié).

---

## 15. Plan de Validation par Prototype (UX Testing Gates)

Avant la validation définitive des maquettes détaillées, les hypothèses UX suivantes seront testées sur prototype interactif :

1. **Gate Mobile Capture** :
   * *Hypothèse testée* : Un secrétaire novice démarre un enregistrement imprévu en moins de 3 secondes et comprend immédiatement que le mode offline protège ses données sans stress.
2. **Gate Console Assisted** :
   * *Hypothèse testée* : Le secrétaire peut pointer un changement d'orateur et marquer une décision en direct avec moins de 2 secondes d'inattention visuelle.
3. **Gate Réconciliation Web** :
   * *Hypothèse testée* : Le secrétaire traite une file de 20 suggestions IA en moins de 10 minutes grâce au lecteur audio synchronisé et aux raccourcis clavier, sans jamais valider une fausse décision par accident.
4. **Gate Parafeur Président** :
   * *Hypothèse testée* : Le Directeur Général identifie les 3 arbitrages majeurs et les alertes du Rule Pack en moins de 60 secondes avant d'apposer son approbation officielle.
