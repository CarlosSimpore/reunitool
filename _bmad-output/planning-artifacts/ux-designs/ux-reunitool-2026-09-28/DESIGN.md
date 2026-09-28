---
name: reunitool-design-system
description: "Visual identity and design tokens for Reunitool: Institutional Governance, Truth-Tiered Verification, and Operational Calm"
status: final
updated: 2026-09-28
colors:
  # Primary & Institutional Brand
  brand-navy-900: "#0F172A"
  brand-navy-800: "#1E293B"
  brand-navy-700: "#334155"
  brand-navy-600: "#475569"
  
  # Surface & Neutrals (Light Theme Primary)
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

  # Truth Tiering System (Strict Semantic Separation)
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
  fontFamily-ui: "system-ui, -apple-system, 'Inter', 'Segoe UI', Roboto, sans-serif"
  fontFamily-document: "'Merriweather', 'Georgia', serif"
  fontFamily-mono: "'JetBrains Mono', 'Fira Code', 'Courier New', monospace"
  
  display-mobile-timer:
    fontFamily: "{typography.fontFamily-mono}"
    fontSize: "56px"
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

# DESIGN.md — Charte Visuelle & Système Graphique Reunitool

## 1. Brand & Style

Reunitool est une plateforme d'autorité institutionnelle et d'intelligence de gouvernance. Son identité visuelle est guidée par quatre exigences :

1. **L'Autorité Institutionnelle et le Calme Opérationnel** : Reunitool s'utilise dans des salles de conseil d'administration (CODIR, CA), des ministères, des directions générales et des assemblées délibérantes. L'atmosphère visuelle doit inspirer la discrétion, la rigueur et la confiance juridique. Zéro animation criarde, zéro tonneau ludique, zéro distraction visuelle.
2. **La Vérité Étagée (Truth Tiering) sans Équivoque** : L'interface ne doit **jamais** laisser planer un doute sur ce qui provient d'une inférence artificielle non vérifiée (`DRAFT_AI`) et ce qui est scellé par une délibération humaine (`CONFIRMED_HUMAN` ou `OFFICIAL_APPROVED`).
3. **Le Sanctuaire du Silence en Séance (Mobile)** : Sur mobile, l'application est un instrument de captation de terrain. L'écran de séance privilégie des fonds calmes, des indicateurs d'état à forte visibilité à distance (2 mètres de distance sur une table de réunion), et une stabilité absolue.
4. **L'Atelier de Haute Précision (Desktop/Web)** : Sur grand écran, l'application offre une densité d'information contrôlée, des alignements millimétrés (colonnes de débat, preuves audio rattachées, règles de conformité), et une réactivité optimale au clavier.

---

## 2. Colors

La palette chromatique de Reunitool est construite sur un principe de rigueur sémiotique. Chaque couleur remplit une mission unique :

### 2.1 Couleurs Institutionnelles & Surfaces
* **Bleu Nuit Foncé (`{colors.brand-navy-900}` - `#0F172A`)** : Couleur pilier du produit. Utilisée pour la navigation globale, les barres d'outils audio critiques et les contrastes formels d'autorité.
* **Ardoise Structurée (`{colors.brand-navy-800}` / `{colors.brand-navy-700}`)** : Utilisée pour les séparateurs hiérarchiques, les en-têtes de tableau et les bordures actives.
* **Surfaces Neutres (`{colors.surface-canvas}` - `#F8FAFC`, `{colors.surface-card}` - `#FFFFFF`)** : Offrent un confort de lecture prolongé sans fatigue oculaire lors des sessions de réconciliation post-séance de 2 heures.

### 2.2 Système Chromatique du Truth Tiering
Pour éliminer tout risque d'hallucination perçue comme un fait certifié :
* **Violet Inférence (`{colors.truth-ai-accent}` - `#7C3AED` / Surface `#F5F3FF`)** :
  * *Usage* : Uniquement réservé aux entités générées par l'IA non validées (suggestions d'actions, synthèses provisoires, détections automatiques de décisions).
  * *Interdiction* : Ne jamais utiliser de violet pour un élément validé ou un statut opérationnel classique.
* **Ambre Incertitude (`{colors.truth-uncertain-accent}` - `#D97706` / Surface `#FFFBEB`)** :
  * *Usage* : Marqueurs d'ambiguïté, chevauchements de voix (`OVERLAPPING_SPEECH`), orateurs non identifiés (`SPEAKER_UNKNOWN`), ou manquements statutaires du Rule Pack.
* **Bleu Validation Humaine (`{colors.truth-confirmed-accent}` - `#2563EB` / Surface `#EFF6FF`)** :
  * *Usage* : Marqueurs, transcriptions, décisions et actions explicitement relues, confirmées ou éditées par le Secrétaire de séance.
* **Vert Sceau Officiel (`{colors.truth-official-accent}` - `#059669` / Surface `#ECFDF5`)** :
  * *Usage* : Documents scellés (`OFFICIAL_APPROVED`), procès-verbaux signés, quorum légal validé sans réserve.

### 2.3 Signaux Opérationnels Temps Réel
* **Rouge Enregistrement (`{colors.record-live-accent}` - `#DC2626`)** : Atteste de la captation acoustique active. Utilisé avec parcimonie pour alerter sans affoler.
* **Vert Local Sécurisé (`{colors.local-secure-accent}` - `#059669`)** : Rassurance permanente sur le stockage local persistant, protégeant l'esprit de l'utilisateur contre la crainte d'une perte réseau.

---

## 3. Typography

Le système typographique repose sur trois familles sémantiques distinctes :

### 3.1 Famille d'Interface (UI System)
* **Police** : `system-ui, -apple-system, 'Inter', 'Segoe UI', Roboto, sans-serif`
* **Rôle** : Lisibilité maximale, rendu natif rapide sur mobile et desktop, neutralité formelle.
* **Échelle** :
  * `Heading 1 (28px / 700)` : Titres d'écrans majeurs et de séances.
  * `Heading 2 (20px / 600)` : Titres de sections (Espace Réconciliation, Gabarit Documentaire).
  * `Heading 3 (16px / 600)` : Titres de cartes d'inférence et d'onglets de débat.
  * `Body Regular (14px / 400)` : Texte courant des transcriptions et métadonnées d'actions.
  * `Body Medium (14px / 500)` : Libellés d'actions interactives, boutons, listes de participants.
  * `Caption Meta (12px / 500)` : Badges de statut, horodatages secondaires, mentions d'articles légaux.

### 3.2 Famille Documentaire (Executive Prose)
* **Police** : `'Merriweather', 'Georgia', serif`
* **Rôle** : Utilisée exclusivement pour la zone de prévisualisation et d'édition du Procès-Verbal officiel (Récit narratif dans `SCR-W04` et Parafeur dans `SCR-W05`). Elle confère la solennité de l'acte juridique imprimé.

### 3.3 Famille Monospace (Chronométrie & Traçabilité)
* **Police** : `'JetBrains Mono', 'Fira Code', 'Courier New', monospace`
* **Rôle** : Affichage du chronomètre géant de séance (`01:24:12`), timecodes du lecteur audio (`00:23:14 / 01:45:00`), sommes de contrôle cryptographiques (SHA-256) de scellement.

---

## 4. Layout & Spacing

Le dimensionnement spatial varie rigoureusement selon la posture de travail de chaque surface :

### 4.1 Échelle Spatiale de Base
* Utilisation d'une grille modulaire de 4px (`{spacing.1}: 4px`, `{spacing.2}: 8px`, `{spacing.4}: 16px`, `{spacing.6}: 24px`, `{spacing.8}: 32px`).
* **Hauteur minimale d'interaction tactile** : `{spacing.touch-min}: 48px` obligatoire sur mobile pour les boutons de capture, sélecteurs d'orateurs et pilules d'action.

### 4.2 Grille & Breakpoints
* **Mobile (< 768px)** :
  * Colonne unique centrée. Marges d'écran de `{spacing.4}` (16px).
  * Enregistrement passif : zone centrale aérée (onde audio et timer centrés verticalement).
  * Console assistée : tiroir d'actions ancré en bas d'écran (Safe Area respectée).
* **Web Workstation (≥ 1024px, max 1440px)** :
  * Réconciliation (`SCR-W03`) : Disposition asymétrique fixe :
    * Volet Gauche (60%) : Déroulé chronologique du transcript, aligné sur le lecteur audio.
    * Volet Droit (40%) : File de cartes de validation séquentielle (Sticky card stack).

---

## 5. Elevation & Depth

Reunitool privilégie la séparation par la bordure et la tonalité de surface plutôt que par de fortes ombres portées, afin de préserver une lisibilité nette sous forte luminosité (en réunion en plein jour) :

* **Niveau 0 (Fond Canvas)** : `{colors.surface-canvas}` - Zéro ombre.
* **Niveau 1 (Cartes de Réconciliation & Panneaux)** : `{colors.surface-card}`, bordure `1px solid {colors.border-default}`, ombre portée ultra-subtile `0 1px 2px 0 rgba(0, 0, 0, 0.05)`.
* **Niveau 2 (Tiroir d'action Mobile & Modales de Signature)** : Fond `{colors.surface-card}`, ombre portée `0 10px 15px -3px rgba(0, 0, 0, 0.1)`, avec voile de fond (backdrop) à 40% d'opacité.
* **Niveau d'Inférence Active** : La carte activement inspectée ne reçoit pas une grosse ombre, mais une bordure pleine foncée de 2px (`{colors.brand-navy-800}`) et un léger décalage horizontal (2px) pour un ancrage immédiat du regard.

---

## 6. Shapes & Radii

* **Boutons et Badges de Statut** : Coins arrondis complets (`{rounded.full}` - `9999px`) pour les badges de statut, les pilules d'action rapide mobile et le bouton d'arrêt sécurisé. La forme pilule invite au toucher tout en évoquant un label de classement.
* **Cartes Métier (Séances, Inférences, Actions)** : Coins légèrement arrondis (`{rounded.lg}` - `8px`). Juste assez doux pour humaniser l'interface sans perdre le caractère structuré de la table de bord.
* **Champs de formulaire & Contrôles Audio** : Coins discrets (`{rounded.md}` - `6px`).

---

## 7. Components

Spécifications graphiques des composants clés :

### 7.1 Badges de Vérité Étagée (Truth Tier Badges)
Composant à encodage quadruple obligatoire :
* **Badge `DRAFT_AI`** :
  * Fond : `{colors.truth-ai-surface}`
  * Bordure : `1px dashed {colors.truth-ai-border}`
  * Texte : `{colors.truth-ai-text}` (ex: `🤖 Suggestion IA : Décision`)
  * Rayon : `{rounded.full}`
* **Badge `CONFIRMED_HUMAN`** :
  * Fond : `{colors.truth-confirmed-surface}`
  * Bordure : `1px solid {colors.truth-confirmed-border}`
  * Texte : `{colors.truth-confirmed-text}` (ex: `👤 Confirmé : Décision`)
  * Rayon : `{rounded.full}`
* **Badge `OFFICIAL_APPROVED`** :
  * Fond : `{colors.truth-official-surface}`
  * Bordure : `1.5px solid {colors.truth-official-accent}`
  * Texte : `{colors.truth-official-text}` (ex: `🛡️ Officiel v1.0 : Scellé`)
  * Rayon : `{rounded.full}`

### 7.2 Bouton de Fin de Séance Sécurisé (Hold-to-Stop 2s)
* Bouton mobile large (largeur 100%, hauteur `{spacing.touch-min}`).
* Enveloppe extérieure : Bordure rouge `{colors.record-live-accent}`, fond `{colors.record-live-surface}`.
* Texte : *« Maintenir 2s pour Clôturer »*.
* Au contact : Un remplissage radial intérieur rouge progresse de 0 à 100% en exactement 2 secondes, accompagné d'une vibration haptique courte à la validation finale. Relâcher avant 2s réinitialise l'action sans interruption de séance.

### 7.3 Barre du Lecteur Audio Synchronisé (Audio Player Bar)
* Bandeau transversal ancré en haut de l'espace de réconciliation Web.
* Fond sombre `{colors.brand-navy-900}`, texte blanc `{colors.text-inverse}`.
* Curseur de position audio blanc sur rail ardoise (`{colors.brand-navy-700}`).
* Affichage clair des boutons : `[⏪ 15s]` `[ ▶ / ⏸ ]` `[ ⏩ 15s]`, vitesse (`1.0x`, `1.2x`, `1.5x`), et indicateur timecode mono.

### 7.4 Carte d'Inférence en Réconciliation (Reconciliation Card)
* Carte du panneau de droite (`SCR-W03`).
* Bordure pointillée violette pour l'état `DRAFT_AI`.
* En-tête : Badge Truth Tier + Horodatage de l'extrait.
* Corps : Libellé synthétique de la décision ou de l'action.
* Pied de carte : Bouton audio compact `[🔊 Écouter l'extrait (15s)]`, bouton Confirmer `[✓ Confirmer]`, bouton Rejeter `[✕ Rejeter]`.

---

## 8. Do's and Don'ts

### DO's (À Faire Absolument)
* **DO** afficher l'icône, le préfixe textuel et la bordure distinctive pour chaque statut du Truth Tiering.
* **DO** maintenir l'écran de capture mobile dans un état calme, lisible et stable même si des alertes de fond surviennent.
* **DO** fournir un retour haptique et un voyant clair lorsque le bouton de sécurité Hold-to-Stop est actionné.
* **DO** relier visuellement chaque carte d'inférence au paragraphe exact du transcript et au timecode audio.
* **DO** utiliser la typographie avec empattement (`Serif`) uniquement pour restituer la solennité des procès-verbaux officiels.

### DON'Ts (Interdictions Strictes)
* **DON'T** coder un état de vérité uniquement par la couleur (danger pour l'accessibilité et la clarté juridique).
* **DON'T** insérer des popups modales bloquantes pendant un enregistrement en direct sur mobile.
* **DON'T** autoriser un bouton "Tout Valider" aveugle pour les décisions et résolutions officielles dans l'espace de réconciliation.
* **DON'T** concevoir l'interface mobile comme une version responsive tassée de la station Web.
* **DON'T** masquer l'état du stockage local sur mobile : l'utilisateur doit toujours savoir que ses données sont préservées.
