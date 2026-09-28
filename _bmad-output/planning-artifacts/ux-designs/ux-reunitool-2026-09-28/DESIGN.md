---
name: reunitool-design-system
description: "Provisional visual tokens and baseline UX directions for Reunitool (to be validated and refined during interactive prototyping)"
status: PROVISIONAL UX DESIGN SYSTEM / BASELINE TO VALIDATE
updated: 2026-09-28
colors:
  # Primary & Institutional Brand (Candidate Palette)
  brand-navy-900: "#0F172A"
  brand-navy-800: "#1E293B"
  brand-navy-700: "#334155"
  brand-navy-600: "#475569"
  
  # Surface & Neutrals (Light Theme Baseline)
  surface-canvas: "#F8FAFC"
  surface-card: "#FFFFFF"
  surface-subtle: "#F1F5F9"
  surface-inset: "#E2E8F0"
  border-default: "#E2E8F0"
  border-strong: "#CBD5E1"
  text-primary: "#0F172A"
  text-secondary: "#475569"
  text-muted: "#64748B"
  text-inverse: "#FFFFFF"

  # Truth Tiering System (Semantic Encoding Tokens)
  truth-ai-text: "#6D28D9"
  truth-ai-surface: "#F5F3FF"
  truth-ai-border: "#DDD6FE"
  truth-ai-accent: "#7C3AED"

  truth-uncertain-text: "#B45309"
  truth-uncertain-surface: "#FFFBEB"
  truth-uncertain-border: "#FDE68A"
  truth-uncertain-accent: "#D97706"

  truth-confirmed-text: "#1D4ED8"
  truth-confirmed-surface: "#EFF6FF"
  truth-confirmed-border: "#BFDBFE"
  truth-confirmed-accent: "#2563EB"

  truth-official-text: "#047857"
  truth-official-surface: "#ECFDF5"
  truth-official-border: "#A7F3D0"
  truth-official-accent: "#059669"

  truth-discarded-text: "#94A3B8"
  truth-discarded-surface: "#F8FAFC"
  truth-discarded-border: "#E2E8F0"
  truth-discarded-accent: "#64748B"

  # Real-Time Operational Signals
  record-live-accent: "#DC2626"
  record-live-surface: "#FEF2F2"
  record-live-border: "#FECACA"

  local-secure-accent: "#059669"
  local-secure-surface: "#ECFDF5"
  local-secure-border: "#A7F3D0"

  sync-active-accent: "#0284C7"
  sync-active-surface: "#F0F9FF"
  sync-active-border: "#BAE6FD"

typography:
  # Candidate Font Families (Subject to prototype rendering tests)
  fontFamily-ui: "system-ui, -apple-system, 'Inter', 'Segoe UI', Roboto, sans-serif"
  fontFamily-document: "'Merriweather', 'Georgia', serif"
  fontFamily-mono: "'JetBrains Mono', 'Fira Code', 'Courier New', monospace"
  
  display-mobile-timer:
    fontFamily: "{typography.fontFamily-mono}"
    fontSize: "56px" # Cible indicative pour prototype
    fontWeight: "600"
    lineHeight: "1.1"
    letterSpacing: "-0.02em"

  heading-1:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "28px"
    fontWeight: "700"
    lineHeight: "1.25"
    letterSpacing: "-0.015em"

  heading-2:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "20px"
    fontWeight: "600"
    lineHeight: "1.3"
    letterSpacing: "-0.01em"

  heading-3:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "16px"
    fontWeight: "600"
    lineHeight: "1.4"
    letterSpacing: "0em"

  body-regular:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "14px"
    fontWeight: "400"
    lineHeight: "1.5"
    letterSpacing: "0em"

  body-medium:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "14px"
    fontWeight: "500"
    lineHeight: "1.5"
    letterSpacing: "0em"

  caption-meta:
    fontFamily: "{typography.fontFamily-ui}"
    fontSize: "12px"
    fontWeight: "500"
    lineHeight: "1.4"
    letterSpacing: "0.01em"

  mono-timecode:
    fontFamily: "{typography.fontFamily-mono}"
    fontSize: "12px"
    fontWeight: "500"
    lineHeight: "1.4"
    letterSpacing: "0.02em"

rounded:
  none: "0px"
  sm: "4px"
  md: "6px"
  lg: "8px"
  xl: "12px"
  full: "9999px"
  DEFAULT: "6px"

spacing:
  "0": "0px"
  "1": "4px"
  "2": "8px"
  "3": "12px"
  "4": "16px"
  "5": "20px"
  "6": "24px"
  "8": "32px"
  "10": "40px"
  "12": "48px"
  "16": "64px"
  touch-min: "48px"
  container-web: "1440px"

components:
  truth-badge-ai:
    background: "{colors.truth-ai-surface}"
    border: "1px dashed {colors.truth-ai-border}"
    color: "{colors.truth-ai-text}"
    radius: "{rounded.full}"
    padding: "{spacing.1} {spacing.3}"
    font: "{typography.caption-meta}"

  truth-badge-confirmed:
    background: "{colors.truth-confirmed-surface}"
    border: "1px solid {colors.truth-confirmed-border}"
    color: "{colors.truth-confirmed-text}"
    radius: "{rounded.full}"
    padding: "{spacing.1} {spacing.3}"
    font: "{typography.caption-meta}"

  truth-badge-official:
    background: "{colors.truth-official-surface}"
    border: "1.5px solid {colors.truth-official-accent}"
    color: "{colors.truth-official-text}"
    radius: "{rounded.full}"
    padding: "{spacing.1} {spacing.3}"
    font: "{typography.caption-meta}"

  reconciliation-card-ai:
    background: "{colors.surface-card}"
    border: "1.5px dashed {colors.truth-ai-border}"
    radius: "{rounded.lg}"
    padding: "{spacing.4}"

  reconciliation-card-active:
    background: "{colors.surface-card}"
    border: "2px solid {colors.brand-navy-800}"
    radius: "{rounded.lg}"
    padding: "{spacing.4}"

  button-hold-to-stop:
    height: "{spacing.touch-min}"
    background: "{colors.record-live-surface}"
    border: "2px solid {colors.record-live-accent}"
    color: "{colors.record-live-accent}"
    radius: "{rounded.full}"
    font: "{typography.body-medium}"

  audio-player-bar:
    background: "{colors.brand-navy-900}"
    color: "{colors.text-inverse}"
    height: "56px"
    borderBottom: "1px solid {colors.brand-navy-700}"
---

# DESIGN.md — Charte Visuelle & Système Graphique Provisoire (Baseline to Validate)

> **Statut de ce document** : `PROVISIONAL UX DESIGN SYSTEM / BASELINE TO VALIDATE`.
> Les choix de palette, polices, valeurs dimensionnelles précises (ex: 56px, 60/40), rayons, breakpoints et symboles visuels constituent des **directions candidates initiales**. Ils sont destinés à être éprouvés et ajustés lors des phases de prototypage interactif et de tests utilisateurs, sans constituer un contrat d'identité visuelle définitivement figé.

---

## 1. Brand & Style

Reunitool est une plateforme d'autorité institutionnelle et d'intelligence de gouvernance. Son identité visuelle candidate est guidée par quatre impératifs invariants :

1. **L'Autorité Institutionnelle et le Calme Opérationnel** : Reunitool intervient dans des salles de conseil d'administration (CODIR, CA), des ministères, des directions générales et des assemblées délibérantes. L'atmosphère visuelle doit inspirer la discrétion, la rigueur et la confiance institutionnelle. Zéro animation agressive, zéro élément ludique superflu, zéro distraction visuelle en séance.
2. **La Vérité Étagée (Truth Tiering) sans Équivoque** : L'interface ne doit **jamais** laisser planer un doute sur ce qui provient d'une inférence artificielle non vérifiée (`DRAFT_AI`), d'un arbitrage humain (`CONFIRMED_HUMAN`) ou d'une version officielle approuvée (`OFFICIAL_PUBLISHED`).
3. **Le Sanctuaire du Silence en Séance (Mobile)** : Sur mobile, l'application est un instrument de captation de terrain. L'écran de séance privilégie des fonds calmes, des indicateurs d'état hautement lisibles à distance (visibilité à 2 mètres sur une table de réunion), et une stabilité absolue.
4. **L'Atelier de Haute Précision (Desktop/Web)** : Sur grand écran, l'application offre une densité d'information contrôlée, des alignements lisibles (colonnes de débat, preuves audio rattachées, règles de complétude), et une réactivité optimale au clavier.

---

## 2. Colors

La palette chromatique est une proposition initiale basée sur des contrastes sémiotiques stricts. Chaque famille de teintes remplit une mission précise :

### 2.1 Couleurs Institutionnelles & Surfaces (Directions Candidates)
* **Bleu Nuit Foncé (`{colors.brand-navy-900}` - `#0F172A`)** : Utilisé pour les barres de commande prioritaires, la navigation et les contrastes formels d'autorité.
* **Ardoise Structurée (`{colors.brand-navy-800}` / `{colors.brand-navy-700}`)** : Utilisée pour les séparateurs hiérarchiques et les bordures actives.
* **Surfaces Neutres (`{colors.surface-canvas}` - `#F8FAFC`, `{colors.surface-card}` - `#FFFFFF`)** : Conçues pour un confort de lecture prolongé sans éblouissement lors de revues de réconciliation denses.

### 2.2 Système Chromatique du Truth Tiering
Pour éliminer tout risque d'assimilation d'une hypothèse algorithmique à un fait validé :
* **Violet Inférence (`{colors.truth-ai-accent}` - `#7C3AED` / Surface `#F5F3FF`)** :
  * *Usage réservé* : Entités brutes générées par l'IA non validées (suggestions d'actions, synthèses provisoires, détections automatiques de décisions).
  * *Interdiction* : Ne jamais utiliser de violet pour un élément validé par l'humain ou pour un statut opérationnel classique.
* **Ambre Incertitude (`{colors.truth-uncertain-accent}` - `#D97706` / Surface `#FFFBEB`)** :
  * *Usage réservé* : Alertes d'ambiguïté, chevauchements de voix (`OVERLAPPING_SPEECH`), locuteurs non identifiés (`SPEAKER_UNKNOWN`), ou mentions manquantes lors du contrôle Rule Pack.
* **Bleu Validation Humaine (`{colors.truth-confirmed-accent}` - `#2563EB` / Surface `#EFF6FF`)** :
  * *Usage réservé* : Données, décisions et actions explicitement relues, confirmées ou éditées par le Secrétaire de séance.
* **Vert Officiel (`{colors.truth-official-accent}` - `#059669` / Surface `#ECFDF5`)** :
  * *Usage réservé* : Documents approuvés pour publication officielle (`OFFICIAL_PUBLISHED`), relevés de décisions officialisés, contrôles de quorum satisfaits.

### 2.3 Signaux Opérationnels Temps Réel
* **Rouge Enregistrement (`{colors.record-live-accent}` - `#DC2626`)** : Atteste de la captation acoustique active. Utilisé avec parcimonie pour alerter sans affoler.
* **Vert Persistance Locale (`{colors.local-secure-accent}` - `#059669`)** : Indicateur sobre confirmant la persistance locale sur l'appareil.

---

## 3. Typography

Le système typographique repose sur trois familles sémantiques candidates, sujettes à ajustement lors des tests de rendu :

### 3.1 Famille d'Interface (UI System Candidate)
* **Police candidate** : `system-ui, -apple-system, 'Inter', 'Segoe UI', Roboto, sans-serif`
* **Rôle** : Rendu natif rapide sur mobile et desktop, neutralité formelle et lisibilité des données tabulaires.
* **Échelle indicative** :
  * `Heading 1 (28px / 700)` : Titres d'écrans majeurs et de séances.
  * `Heading 2 (20px / 600)` : Titres de sections (Espace Réconciliation, Gabarit Documentaire).
  * `Heading 3 (16px / 600)` : Titres de cartes d'inférence et d'onglets de débat.
  * `Body Regular (14px / 400)` : Texte courant des transcriptions et métadonnées d'actions.
  * `Body Medium (14px / 500)` : Libellés d'actions interactives, boutons, listes de participants.
  * `Caption Meta (12px / 500)` : Badges de statut, horodatages secondaires.

### 3.2 Famille Documentaire (Executive Prose Candidate)
* **Police candidate** : `'Merriweather', 'Georgia', serif`
* **Rôle** : Option exploratoire pour la zone de prévisualisation et d'édition du Procès-Verbal officiel (Récit narratif dans `SCR-W04` et Approbation dans `SCR-W05`), suggérant la solennité de l'acte juridique imprimé sans figer définitivement ce choix de fonte.

### 3.3 Famille Monospace (Chronométrie & Horodatage)
* **Police candidate** : `'JetBrains Mono', 'Fira Code', 'Courier New', monospace`
* **Rôle** : Affichage du chronomètre de séance (taille indicative ~56px à prototyper), timecodes du lecteur audio (`00:23:14`), et identifiants techniques.

---

## 4. Layout & Spacing

### 4.1 Échelle Spatiale
* Grille modulaire candidate de base 4px (`{spacing.1}: 4px`, `{spacing.2}: 8px`, `{spacing.4}: 16px`, `{spacing.6}: 24px`, `{spacing.8}: 32px`).
* **Cible tactile minimale mobile** : `{spacing.touch-min}: 48px` recommandée pour les déclencheurs de capture, les sélecteurs d'orateurs et les pilules d'action.

### 4.2 Grille & Proportions Candidates
* **Mobile (< 768px)** :
  * Colonne unique centrée. Marges d'écran indicatives de `{spacing.4}` (16px).
  * Enregistrement passif : zone centrale aérée (onde audio et timer centrés verticalement).
  * Console assistée : tiroir d'actions ancré en bas d'écran (Safe Area respectée).
* **Web Workstation (≥ 1024px, max 1440px)** :
  * Réconciliation (`SCR-W03`) : Ratio indicatif à tester (~60% débats chronologiques / ~40% file séquentielle de réconciliation). Ce ratio est une base de travail à calibrer selon la largeur d'écran effective.

---

## 5. Elevation & Depth

Reunitool privilégie la séparation par la bordure et la nuance de surface plutôt que par de fortes ombres portées :
* **Niveau 0 (Fond Canvas)** : `{colors.surface-canvas}` - Zéro ombre.
* **Niveau 1 (Cartes de Réconciliation & Panneaux)** : `{colors.surface-card}`, bordure `1px solid {colors.border-default}`, ombre portée ultra-subtile `0 1px 2px 0 rgba(0, 0, 0, 0.05)`.
* **Niveau 2 (Tiroir d'action Mobile & Dialogues)** : Fond `{colors.surface-card}`, ombre portée `0 10px 15px -3px rgba(0, 0, 0, 0.1)`, voile de fond (backdrop) à 40% d'opacité.
* **Niveau d'Inspection Active** : La carte activement inspectée ne reçoit pas une grosse ombre, mais une bordure pleine foncée (`{colors.brand-navy-800}`) et un léger décalage horizontal (2px) pour un ancrage immédiat du regard.

---

## 6. Shapes & Radii

* **Boutons et Badges de Statut** : Coins arrondis complets (`{rounded.full}` - `9999px`) pour les badges de statut, les pilules d'action rapide mobile et le bouton d'arrêt sécurisé.
* **Cartes Métier (Séances, Inférences, Actions)** : Coins légèrement arrondis (`{rounded.lg}` - `8px`).
* **Champs de formulaire & Contrôles Audio** : Coins discrets (`{rounded.md}` - `6px`).
*(Les valeurs précises de rayon sont des orientations candidates pour le prototype).*

---

## 7. Components

### 7.1 Badges de Vérité Étagée (Truth Tier Badges)
Règle d'or : **Jamais de couleur seule**.
Formule obligatoire : `Icon/Shape + Text Label + Visual Treatment + Provenance`.

*(Note sur l'iconographie : Les icônes et formes finales seront définies dans le Design System de production accessible. Les symboles textuels ci-dessous ne sont que des repères conceptuels de maquettage).*

* **Badge Inférence IA (`DRAFT_AI`)** :
  * Fond : `{colors.truth-ai-surface}`
  * Bordure : `1px dashed {colors.truth-ai-border}`
  * Libellé : `[Icon IA] Suggestion IA : [Type]`
  * Rayon : `{rounded.full}`
* **Badge Validation Humaine (`CONFIRMED_HUMAN`)** :
  * Fond : `{colors.truth-confirmed-surface}`
  * Bordure : `1px solid {colors.truth-confirmed-border}`
  * Libellé : `[Icon Humain] Confirmé : [Type]`
  * Rayon : `{rounded.full}`
* **Badge Version Officielle (`OFFICIAL_PUBLISHED`)** :
  * Fond : `{colors.truth-official-surface}`
  * Bordure : `1.5px solid {colors.truth-official-accent}`
  * Libellé : `[Icon Officiel] Version Officielle`
  * Rayon : `{rounded.full}`

### 7.2 Bouton de Fin de Séance Sécurisé (Hold-to-Stop)
* Bouton mobile large (largeur 100%, hauteur `{spacing.touch-min}`).
* Enveloppe extérieure : Bordure rouge `{colors.record-live-accent}`, fond `{colors.record-live-surface}`.
* Texte : *« Maintenir pour Clôturer »*.
* Au contact : Un remplissage radial intérieur progresse pendant une durée cible initiale de 2 secondes (à valider expérimentalement : tester 1.5s vs 2s vs confirmation), avec retour haptique à l'achèvement. Tout relâchement prématuré réinitialise la commande sans interrompre la séance.

### 7.3 Barre du Lecteur Audio Synchronisé (Audio Player Bar)
* Bandeau transversal ancré en haut de l'espace de réconciliation Web.
* Fond sombre `{colors.brand-navy-900}`, texte contrasté `{colors.text-inverse}`.
* Contrôles : `[⏪ 15s]` `[ ▶ / ⏸ ]` `[ ⏩ 15s]`, sélecteur de vitesse (`1.0x`, `1.2x`, `1.5x`), et indicateur timecode mono.

### 7.4 Carte d'Inférence en Réconciliation (Reconciliation Card)
* Carte du volet de réconciliation (`SCR-W03`).
* Bordure pointillée violette pour l'état `DRAFT_AI`.
* En-tête : Badge Truth Tier + Horodatage de l'extrait.
* Corps : Libellé synthétique de la décision ou de l'action.
* Pied de carte : Bouton audio compact `[🔊 Écouter l'extrait (15s)]`, bouton Confirmer `[✓ Confirmer]`, bouton Rejeter `[✕ Rejeter]`.

---

## 8. Do's and Don'ts

### DO's (À Faire Absolument)
* **DO** combiner systématiquement une forme/icône, un préfixe textuel explicite et une bordure distinctive pour chaque statut du Truth Tiering.
* **DO** maintenir l'écran de capture mobile dans un état calme, lisible et stable quel que soit l'état du réseau.
* **DO** fournir un retour sensoriel clair (visuel et haptique) lors de l'activation de la commande d'arrêt sécurisé.
* **DO** relier visuellement chaque carte d'inférence au paragraphe exact du transcript et au timecode audio correspondant.
* **DO** tester et adapter les dimensions, polices et ratios lors des phases de prototypage interactif.

### DON'Ts (Interdictions Strictes)
* **DON'T** coder un état de vérité uniquement par la couleur.
* **DON'T** utiliser des émojis grand public comme contrat d'iconographie définitif.
* **DON'T** utiliser de formulations promettant une "signature juridique certifiée" ou une "conformité légale absolue" au MVP.
* **DON'T** insérer des alertes modales bloquantes pendant un enregistrement en direct sur mobile.
* **DON'T** proposer un bouton "Tout Valider" aveugle pour les décisions formelles dans l'espace de réconciliation.
* **DON'T** figer prématurément les choix typographiques ou les ratios d'écran avant les tests utilisateurs.
