---
title: "Product Requirements Document (PRD): Reunitool"
created: 2026-09-28
updated: 2026-09-28
status: draft
author: John (Product Manager)
---

# Product Requirements Document (PRD): Reunitool

## 0. Document Purpose

Le présent document de spécification des exigences produit (PRD) formalise les fonctionnalités, les parcours utilisateurs, les règles de gestion et les exigences non fonctionnelles de la plateforme **Reunitool**. 

Il constitue la référence d'alignement pour les équipes de conception d'expérience utilisateur (UX) et d'architecture technique. Il s'appuie directement sur le **Product Brief révisé** et les conclusions validées du **Deep Recon** de septembre 2026. 

Toutes les exigences fonctionnelles disposent d'un identifiant stable (`FR-xxx`), d'une criticité de cadrage (`MVP MUST`, `MVP SHOULD`, `POST-MVP`, `FUTURE`), de critères d'acceptation testables et de liens de traçabilité vers les parcours utilisateurs et les règles métier associées.

---

## 1. Vision & Proposition de Valeur

Reunitool est une plateforme unifiée d'orchestration, d'intelligence et de suivi opérationnel des réunions et séances structurées (physiques, virtuelles et hybrides).

Reunitool ne cherche pas à remplacer les outils de communication en temps réel (Zoom, Microsoft Teams, Google Meet), ni les systèmes lourds de gestion de tickets (Jira, Asana) ou de gestion électronique de documents (GED). Il constitue la **couche de gouvernance, de mémoire probante et d'exécution située autour des séances**, articulée selon le cycle en 9 étapes :

$$\text{PLAN} \rightarrow \text{MEET} \rightarrow \text{CAPTURE} \rightarrow \text{STRUCTURE} \rightarrow \text{VALIDATE} \rightarrow \text{DOCUMENT} \rightarrow \text{EXECUTE} \rightarrow \text{REMEMBER} \rightarrow \text{PREPARE NEXT}$$

### Invariants Fondamentaux
1. **Le *Meeting Record* comme Entité Pivot** : La transcription n'est pas le produit, mais un simple flux d'entrée parmi d'autres. Le Meeting Record regroupe l'ordre du jour, les rôles, les présences, les flux de capture, les délibérations, les preuves audio/textuelles, les décisions, les actions et l'historique d'audit.
2. **Chaîne de Confiance Tripartite (Truth Tiering)** : `DRAFT_AI != CONFIRMED_HUMAN != OFFICIAL / APPROVED`. Aucune inférence générée par l'IA ne peut être promue silencieusement en fait officiel ou confirmé sans action humaine explicite.
3. **Traçabilité et Provenance** : Chaque décision ou action rattachée au Meeting Record conserve un lien vérifiable vers son ancrage probant (segment audio horodaté, citation textuelle brute, note humaine, marqueur de séance).
4. **Invariant de Capture Multi-Sources** : `1 MeetingSession -> N CaptureSources`.
5. **Règle d'Or de Séance** : *« L'assistance en séance doit enrichir la capture, mais ne doit jamais devenir un prérequis à la réussite de celle-ci. »* La plateforme garantit un continuum opérationnel (*Passive $\rightarrow$ Assisted $\rightarrow$ Facilitated*).
6. **Frontière de Domaine** : `Initial ICP != Domain Boundary`. Le MVP se concentre sur les instances formelles de gouvernance et de gestion de projet, tout en préservant un modèle de domaine ouvert aux panels, conférences et ateliers.

---

## 2. Personas & Utilisateurs Cibles

### 2.1 Personas Principaux

#### P-1 : Secrétaire / Gestionnaire de Séance (« Le Garant du Registre »)
* **Profil type** : Mariam, 34 ans, assistante de direction et secrétaire générale de séance dans une institution bancaire régionale.
* **Contexte & Enjeux** : Organise 4 comités par semaine (CODIR, comité d'audit, comité projet). Éprouvée par la prise de notes sous tension et la corvée de réécoute audio pour produire le procès-verbal.
* **Jobs-to-be-Done (JTBD)** :
  * *Quand* la réunion démarre, *je veux* lancer l'enregistrement d'un geste sans configuration complexe, *afin de* pouvoir me concentrer sur les débats sans angoisse technique.
  * *Quand* la séance est terminée, *je veux* réconcilier les propositions d'actions et de décisions de l'IA en m'appuyant sur des extraits audio cliquables, *afin de* générer un PV officiel fidèle et soigné en moins d'une heure.

#### P-2 : Président / Autorité de Validation (« Le Décideur »)
* **Profil type** : Idrissa, 52 ans, Directeur Général et Président du Comité de Direction.
* **Contexte & Enjeux** : Participe à des réunions denses. Ne lit pas les transcriptions intégrales. Veut s'assurer que ses arbitrages sont respectés et que les engagements pris lors de la séance précédente ont été tenus.
* **Jobs-to-be-Done (JTBD)** :
  * *Quand* j'ouvre un comité, *je veux* visualiser immédiatement l'état d'avancement des actions arrêtées lors de la séance précédente, *afin de* demander des comptes aux porteurs de projets.
  * *Quand* le document final m'est soumis, *je veux* relire la synthèse des arbitrages et signer/approuver formellement le relevé, *afin de* donner force exécutive aux décisions.

#### P-3 : Porteur d'Action (« L'Exécutant »)
* **Profil type** : Patrick, 29 ans, chef de projet infrastructure informatique.
* **Contexte & Enjeux** : Reçoit régulièrement des actions issues de comités auxquels il participe ou non. Oublie souvent le contexte exact dans lequel une échéance lui a été attribuée.
* **Jobs-to-be-Done (JTBD)** :
  * *Quand* une réunion se termine, *je veux* recevoir une notification claire de mes engagements avec la citation et l'audio exacts du moment de l'attribution, *afin d'*éviter toute ambiguïté sur mon livrable.
  * *Quand* mon travail avance, *je veux* actualiser le statut de mon action en un clic, *afin que* le prochain comité constate l'avancement sans me relancer par email.

#### P-4 : Participant / Contributeur (« Le Membre Actif »)
* **Profil type** : Aïcha, 41 ans, directrice des ressources humaines, membre du CODIR.
* **Contexte & Enjeux** : Doit consulter les dossiers préparatoires avant la séance, intervenir lors des débats et s'assurer que ses positions ou réserves sont fidèlement consignées.
* **Jobs-to-be-Done (JTBD)** :
  * *Quand* je suis convoquée, *je veux* accéder à l'ordre du jour et aux pièces jointes préparatoires depuis mon mobile, *afin de* préparer mes interventions.
  * *Quand* le document final est publié, *je veux* vérifier que mes interventions clés ont été fidèlement résumées et consulter les décisions officielles.

### 2.2 Persona Secondaire (Hors MVP)
* **P-5 : Modérateur / Facilitateur de Panel** : Intervient dans les grands événements pour animer les files de questions du public et filtrer les demandes de parole.

### 2.3 Non-Utilisateurs (v1)
* Développeurs cherchant un gestionnaire de tickets agile avec backlog grooming et burn-down chart (Reunitool n'est pas Jira).
* Organisateurs d'événements grand public cherchant un outil de billetterie ou de régie vidéo (Reunitool n'est pas Eventbrite ou Hopin).
* Équipes cherchant un simple enregistreur de conversations de couloir sans ordre du jour ni formalisme.

---

## 3. Glossaire & Modèle Métier

*Les termes suivants sont normatifs pour toutes les sections du PRD, les User Journeys et les spécifications aval.*

* **Meeting Record** : Objet métier pivot persistant représentant l'ensemble des données d'une séance (métadonnées, présences, ordre du jour, flux audio, interventions, décisions, actions, preuves, versions documentaires, piste d'audit).
* **Meeting Session** : Instance d'exécution temporelle d'une réunion. Une session peut agréger une ou plusieurs sources de capture (`CaptureSources`).
* **Capture Source** : Origine d'un flux d'information alimentant la session (ex: enregistrement mobile local, micro de salle, fichier audio importé, fichier transcript importé).
* **Meeting Type** : Modèle de configuration fonctionnelle déterminant le comportement d'une séance (ex: `CODIR`, `BOARD`, `PROJECT_COMMITTEE`, `WORKSHOP`). Active les champs obligatoires, le workflow d'approbation et les modèles de documents par défaut.
* **Compliance / Governance Rule Pack** : Ensemble modulaire de règles de complétude procédurale (ex: `OHADA_BOARD`, `INTERNAL_CODIR`). Définit les règles de calcul de quorum, de majorité, les mentions obligatoires et les signatures attendues.
* **Truth Tiering** : Hiérarchie de certification de l'information :
  * `DRAFT_AI` : Information extraite ou proposée par l'algorithme d'IA, non validée.
  * `CONFIRMED_HUMAN` : Information vérifiée, corrigée ou validée par le secrétaire.
  * `OFFICIAL / APPROVED` : Information ou document ayant reçu l'approbation formelle de l'autorité compétente (Président).
* **Provenance Anchor (Ancre de Preuve)** : Lien immuable rattachant une décision ou une action à un élément probant (timestamp audio début/fin, extrait textuel brut du transcript, note humaine horodatée).
* **Action Engagement** : Engagement unitaire issu d'une séance, caractérisé par un responsable, une description, une échéance optionnelle, un statut et une liaison vers la réunion d'origine.
* **N $\rightarrow$ N+1 Loop** : Mécanisme de continuité réinjectant automatiquement les actions pendantes (`OPEN`, `IN_PROGRESS`, `BLOCKED`) de la séance N dans la préparation de l'ordre du jour de la séance N+1.
* **Speaker Unknown (`SPEAKER_UNKNOWN`)** : État valide désignant un segment de parole dont le locuteur n'a pas pu être identifié avec certitude.
* **Overlapping Speech (`OVERLAPPING_SPEECH`)** : État valide désignant un segment sonore où plusieurs voix se superposent de manière indéchiffrable.
* **Deterministic Fields** : Champs de données de séance (présences, quorum, résultats de vote, dates, porteurs d'action) injectés tels quels dans les documents sans reformulation par l'IA.
* **Generated Narrative** : Sections documentaires rédigées sous forme de synthèse textuelle assistée par IA (résumé exécutif, synthèse des débats), obligatoirement soumises à revue humaine.

---

## 4. Parcours Utilisateurs Détaillés (User Journeys)

### UJ-1 : Mariam prépare un Conseil d'Administration formel
* **Persona & Contexte** : Mariam (P-1), secrétaire de séance, prépare le Conseil d'Administration trimestriel de sa société.
* **État d'entrée** : Authentifiée sur l'application Web Reunitool, espace Organisation « Banque Atlantique ».
* **Cheminement** :
  1. Mariam clique sur « Nouvelle Réunion » et sélectionne le type `BOARD` avec le Rule Pack `OHADA_BOARD`.
  2. Elle renseigne le titre, la date, l'heure, le lieu, assigne Idrissa (P-2) comme Président et elle-même comme Secrétaire.
  3. Elle saisit l'ordre du jour hiérarchique en 5 points (dont l'approbation du PV précédent et l'arrêté des comptes) et téléverse 3 rapports PDF préparatoires.
  4. Elle sélectionne les 8 administrateurs convoqués dans l'annuaire de l'organisation. Le système affiche une alerte d'assistance : *« Selon l'Art. 454 AUSCGIE, le quorum exige la présence d'au moins 4 administrateurs. »*
  5. Elle génère et diffuse les convocations par notification/email d'un clic.
* **Moment de valeur (Climax)** : L'espace de réunion est prêt, l'ordre du jour est verrouillé, et les administrateurs ont accès aux pièces préparatoires sur leur mobile.
* **Résolution** : La réunion passe à l'état `SCHEDULED`.
* **Cas limite** : Si un administrateur signale qu'il donne procuration à un confrère, Mariam renseigne la procuration dans la fiche de présence avant la séance.

### UJ-2 : Mariam lance une réunion physique en mode « Passive »
* **Persona & Contexte** : Mariam (P-1) entre dans la salle de réunion pour un atelier technique dense. Elle n'a pas le temps d'interagir avec l'écran pendant les débats.
* **État d'entrée** : Application Mobile Reunitool ouverte sur son smartphone Android posé au centre de la table.
* **Cheminement** :
  1. Mariam ouvre la réunion du jour sur son smartphone et appuie sur le bouton flottant « Démarrer la Séance ».
  2. L'application initialise le service d'enregistrement local sécurisé (*Foreground Service* avec voyant rouge actif).
  3. Mariam verrouille l'écran de son téléphone et le pose sur la table.
  4. La réunion dure 90 minutes. Mariam écoute et prend des notes sur son carnet papier sans jamais toucher son smartphone.
  5. En fin de séance, Mariam déverrouille l'appareil et appuie sur « Clôturer la Séance ».
* **Moment de valeur (Climax)** : L'enregistrement complet de 90 minutes est sauvegardé localement sur l'appareil et synchronisé avec le serveur sans qu'aucun clic n'ait été exigé en séance.
* **Résolution** : La session passe au statut `PROCESSING_AI`.

### UJ-3 : Mariam utilise le mode « Assisted » en séance
* **Persona & Contexte** : Mariam (P-1) assiste au CODIR hebdomadaire sur son ordinateur portable ou sa tablette.
* **État d'entrée** : Console de séance Web/Desktop ouverte, enregistrement audio en cours.
* **Cheminement** :
  1. La console affiche l'ordre du jour à gauche, le statut d'enregistrement au centre, et la zone de marquage à droite.
  2. Le Directeur Commercial prend la parole. Mariam clique sur le point 2 de l'ordre du jour (« Revue du pipeline commercial ») : la console associe les minutes suivantes à ce point.
  3. Le Directeur Commercial annonce : *« Nous validons le lancement de la campagne digitale au 15 octobre avec un budget de 10 millions. »*
  4. Mariam clique sur le bouton rapide « Marquer Décision » puis tape brièvement : *« Budget campagne digitale 10M »*.
  5. Le Président ajoute : *« Patrick, prépare le plan média pour vendredi prochain. »* Mariam clique sur « Marquer Action », sélectionne Patrick et saisit la date.
* **Moment de valeur (Climax)** : Le flux audio est automatiquement jalonné de marqueurs horodatés facilitant la revue future.
* **Résolution** : En fin de réunion, la séance est clôturée avec 4 marqueurs explicites enregistrés.

### UJ-4 : Réunion physique en zone blanche (Capture Offline Résiliente)
* **Persona & Contexte** : Mariam (P-1) se déplace dans une usine isolée sans réseau Wi-Fi ni couverture 4G fiable.
* **État d'entrée** : Smartphone Android en mode hors-ligne, batterie à 65%.
* **Cheminement** :
  1. Mariam lance l'enregistrement depuis l'application mobile Reunitool. L'application détecte l'absence de réseau et affiche le badge discret « Mode Hors-Ligne — Stockage Local Sécurisé ».
  2. L'audio est segmenté et stocké en continu sur la mémoire flash interne par chunks autonomes de 60 secondes.
  3. Au bout de 45 minutes, le téléphone reçoit un appel entrant urgent : l'OS suspend le micro. L'application Reunitool bascule immédiatement en pause propre, enregistre le marqueur d'interruption et affiche une notification plein écran.
  4. Mariam rejette l'appel ; l'application reprend l'enregistrement instantanément sans perte du segment précédent.
  5. La réunion se termine après 2 heures. Mariam clôture la séance.
  6. En fin de journée, lorsque le smartphone capte à nouveau le réseau Wi-Fi de l'hôtel, l'application téléverse en arrière-plan les 120 chunks locaux.
* **Moment de valeur (Climax)** : L'intégralité des 2 heures d'audio est reconstituée sans corruption et traitée sans aucune perte de données.
* **Résolution** : Les fichiers locaux sont purgés uniquement après confirmation de réception intégrale par le serveur.

### UJ-5 : Importation d'une réunion virtuelle après coup
* **Persona & Contexte** : Patrick (P-3) a tenu une réunion de crise technique sur Google Meet enregistrée via les outils natifs de l'organisation.
* **État d'entrée** : Patrick dispose d'un fichier audio/vidéo MP4 et du fichier de transcript VTT généré par la plateforme.
* **Cheminement** :
  1. Patrick se connecte sur Reunitool Web et clique sur « Importer une Réunion Réalisée ».
  2. Il glisse-dépose le fichier MP4 (150 Mo) et le transcript VTT.
  3. Reunitool analyse les fichiers, extrait la piste audio, aligne les horodatages du transcript sur la timeline de la session et crée le *Meeting Record*.
  4. L'IA de Reunitool lance la détection des décisions et actions (`DRAFT_AI`).
* **Moment de valeur (Climax)** : La réunion virtuelle est intégrée dans le référentiel de l'organisation sans avoir nécessité l'invitation d'un bot tiers en direct dans la visioconférence.
* **Résolution** : Le Meeting Record est prêt pour la revue humaine.

### UJ-6 : Mariam réconcilie les décisions et actions proposées par l'IA
* **Persona & Contexte** : Mariam (P-1) ouvre la console de revue post-séance sur son écran d'ordinateur.
* **État d'entrée** : Le statut de la réunion est `REVIEW_PENDING`. L'IA a détecté 4 décisions potentielles et 6 actions potentielles.
* **Cheminement** :
  1. L'écran de revue affiche le transcript synchronisé à gauche avec player audio, et les cartes d'éléments extraits à droite.
  2. Carte 1 : *« Décision : Acquisition de 50 licences logicielles »*. Mariam clique sur le timestamp `00:14:22` : le lecteur audio joue immédiatement l'échange audio de 20 secondes correspondant.
  3. Mariam constate que la décision a bien été validée : elle clique sur « Confirmer » (`CONFIRMED_HUMAN`).
  4. Carte 2 : *« Décision : Refonte globale du système RH »*. Mariam clique sur l'extrait audio : elle entend le DG dire *« C'est une idée intéressante, mais nous n'arbitrons rien aujourd'hui »*.
  5. L'IA avait classé ce point en `DRAFT_AI` avec un indicateur d'ambiguïté. Mariam clique sur « Rejeter ». L'élément est archivé comme proposition écartée avec justification.
  6. Carte 3 : *« Action : Préparer l'audit »* assignée à un locuteur `SPEAKER_UNKNOWN`. Mariam écoute la voix, reconnaît Patrick, et lui assigne l'action avec l'échéance du 30 octobre.
* **Moment de valeur (Climax)** : En 15 minutes, l'ensemble des inférences est certifié avec une traçabilité probante absolue.
* **Résolution** : Mariam clique sur « Transmettre pour Approbation ». Le statut passe à `APPROVAL_PENDING`.

### UJ-7 : Correction et réattribution d'un locuteur inconnu
* **Persona & Contexte** : Dans un atelier avec 12 participants, un segment clé est étiqueté `SPEAKER_UNKNOWN`.
* **État d'entrée** : Console de revue Web, Mariam inspecte le transcript.
* **Cheminement** :
  1. Mariam filtre les prises de parole par « Locuteurs Inconnus ».
  2. Elle clique sur le bloc horodaté `00:32:10` attribué à `SPEAKER_UNKNOWN` qui formule une objection sur le budget.
  3. Mariam clique sur « Réécouter » et identifie immédiatement la voix de Mamadou, directeur logistique.
  4. Elle clique sur « Réattribuer » et tape « Mamadou ». Une boîte de dialogue lui propose : *« Réattribuer uniquement ce passage ou tous les passages similaires de la voix SPEAKER_03 ? »*.
  5. Elle choisit « Tous les passages similaires ».
* **Moment de valeur (Climax)** : L'ensemble du compte rendu met à jour les 8 interventions de Mamadou instantanément.
* **Résolution** : Le transcript et les actions rattachées portent le nom officiel du directeur logistique.

### UJ-8 : Idrissa approuve officiellement le document final
* **Persona & Contexte** : Idrissa (P-2), Directeur Général, est en déplacement. Il reçoit une notification : *« Le procès-verbal du Conseil d'Administration du 28/09 est prêt pour approbation »*.
* **État d'entrée** : Idrissa ouvre l'application sur sa tablette ou son ordinateur.
* **Cheminement** :
  1. L'interface lui présente une vue exécutive épurée : l'ordre du jour, la constatation de présence, le relevé des 5 décisions prises et la liste des actions assignées.
  2. Un encadré de complétude Rule Pack indique : *« Contrôle OHADA_BOARD vérifié : Quorum 6/8 atteint (Art. 454), Mentions de bureau complètes (Art. 458), 2 signatures requises (Art. 459). »*
  3. Idrissa clique sur la décision n°3 pour vérifier le libellé exact de la résolution adoptée.
  4. Il appuie sur « Approuver & Signer ». Un horodatage sécurisé et son identifiant sont apposés au document.
* **Moment de valeur (Climax)** : Le procès-verbal passe officiellement au statut `OFFICIAL / APPROVED` et est verrouillé en version 1.0 immuable.
* **Résolution** : Le document PDF officiel est généré et mis à disposition des membres du Conseil.

### UJ-9 : Patrick consulte et met à jour ses engagements
* **Persona & Contexte** : Patrick (P-3) arrive à son bureau le lundi matin.
* **État d'entrée** : Patrick ouvre l'application Reunitool (Web ou Mobile), onglet « Mes Engagements ».
* **Cheminement** :
  1. Patrick visualise 3 actions en cours, triées par date d'échéance.
  2. Pour l'action *« Finaliser les devis serveurs pour le 05/10 »*, il clique sur l'icône de contexte : une fenêtre modale lui affiche la phrase exacte prononcée lors du comité et lui permet d'écouter les 15 secondes audio d'origine.
  3. Ayant finalisé les devis, Patrick clique sur le sélecteur de statut et passe l'action de `IN_PROGRESS` à `DONE`. Il ajoute une brève note : *« 3 devis reçus et transmis à la DAF »*.
* **Moment de valeur (Climax)** : Patrick a justifié son travail sans avoir à rédiger un email de compte rendu ni à chercher dans des fichiers dispersés.
* **Résolution** : L'état de l'action est synchronisé dans le registre de l'organisation.

### UJ-10 : Préparation de la réunion suivante avec la boucle N $\rightarrow$ N+1
* **Persona & Contexte** : Mariam (P-1) prépare l'ordre du jour du CODIR de la semaine suivante (Séance N+1).
* **État d'entrée** : Interface Web Reunitool, création d'une nouvelle séance liée au cycle récurrent CODIR.
* **Cheminement** :
  1. Mariam sélectionne « Créer la séance suivante dans la série CODIR ».
  2. Le système analyse le Meeting Record de la séance N. Il identifie : 1 action au statut `OPEN`, 1 action au statut `BLOCKED`, et 2 actions marquées `DONE`.
  3. Reunitool propose automatiquement d'insérer au point 1 de l'ordre du jour : *« Revue des actions en cours de la séance précédente »* avec les actions ouvertes et bloquées. Les actions `DONE` sont présentées dans un bloc récapitulatif pour information sans encombrer les débats.
  4. Mariam valide cette suggestion d'un clic.
* **Moment de valeur (Climax)** : Aucun engagement ne passe à la trappe ; la continuité entre séances est assurée automatiquement.
* **Résolution** : L'ordre du jour N+1 est enrichi des relances pertinentes.

### UJ-11 : Application d'un Rule Pack et contrôle de complétude
* **Persona & Contexte** : Mariam (P-1) finalise le compte rendu d'un comité ministériel régi par le Rule Pack `MINISTRY_COMMITTEE`.
* **État d'entrée** : Console de génération documentaire.
* **Cheminement** :
  1. Mariam clique sur « Vérifier la Complétude ».
  2. Le moteur de règles analyse le Meeting Record et remonte un avertissement : *« Attention : Le représentant de la Direction du Budget n'est pas renseigné comme présent ou excusé (requis par le règlement intérieur). »*
  3. Mariam met à jour la fiche de présence en indiquant *« Excusé avec transmission de note »*.
  4. Le contrôle passe au vert : *« Complétude procédurale satisfaite. »*
* **Moment de valeur (Climax)** : Les oublis administratifs susceptibles de fragiliser la décision sont interceptés avant diffusion.
* **Résolution** : Le document peut être généré selon le gabarit officiel.

### UJ-12 : Génération de plusieurs documents depuis le même Meeting Record
* **Persona & Contexte** : Mariam (P-1) doit produire deux livrables distincts à l'issue du même Conseil d'Administration.
* **État d'entrée** : Meeting Record validé au statut `CONFIRMED_HUMAN`.
* **Cheminement** :
  1. Mariam sélectionne dans l'onglet Documents :
     * Document 1 : *Relevé de Décisions (Format Synthétique, 2 pages)* destiné à l'ensemble du personnel pour diffusion rapide.
     * Document 2 : *Procès-Verbal Officiel (Format Développé, 12 pages)* destiné au registre légal et aux auditeurs.
  2. Pour le Document 1, le template applique une règle de masquage : les débats détaillés et les rémunérations sont exclus ; seules les décisions publiques apparaissent.
  3. Pour le Document 2, le template injecte l'intégralité des délibérations, le détail nominatif des votes et les mentions d'en-tête officielles.
  4. Mariam clique sur « Exporter les deux documents ».
* **Moment de valeur (Climax)** : Deux documents aux styles et publics différents sont générés en 5 secondes à partir d'une seule et unique source de vérité certifiée.
* **Résolution** : Les exports DOCX et PDF sont téléchargeables immédiatement.

---

## 5. Exigences Fonctionnelles (Functional Requirements)

### 5.1 Module 1 : Préparation & Organisation de Séance

#### FR-101 : Création et configuration d'une réunion
* **Description** : L'utilisateur organisateur (P-1) peut créer une réunion en définissant son titre, type de réunion (`Meeting Type`), date/heure de début et fin prévisionnelles, lieu physique ou lien distant, et niveau de confidentialité de base. Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Le système enregistre l'entité de réunion avec un identifiant unique et le statut `DRAFT`.
  * La réunion est rattachée à l'organisation de l'utilisateur créateur.

#### FR-102 : Démarrage rapide (« Start Meeting Now »)
* **Description** : L'utilisateur peut déclencher immédiatement une séance non planifiée en un seul geste sans remplir de formulaire préalable. Realizes UJ-2.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Un clic sur « Démarrer maintenant » crée automatiquement un Meeting Record avec la date/heure courante et le titre par défaut « Réunion improvisée du [Date Heure] ».
  * La session d'enregistrement s'active immédiatement.

#### FR-103 : Structuration de l'ordre du jour (Agenda)
* **Description** : L'organisateur peut créer, éditer, ordonner et hiérarchiser les points de l'ordre du jour (titre, description, durée estimée, intervenant prévu). Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * L'ordre du jour supporte au moins deux niveaux de profondeur (Section principale et sous-point).
  * L'ordre des points peut être modifié par glisser-déposer.

#### FR-104 : Gestion des participants et attribution des rôles
* **Description** : L'organisateur peut associer des participants issus de l'annuaire de l'organisation ou inviter des membres externes par email, en leur assignant un rôle de séance (`PRESIDENT`, `SECRETARY`, `CONTRIBUTOR`, `GUEST`). Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * La séance compte obligatoirement au moins un Secrétaire et un Président assignés.
  * Les rôles déterminent les permissions sur la séance conformément à la matrice de droits.

#### FR-105 : Pièces jointes préparatoires
* **Description** : L'organisateur peut rattacher des documents préparatoires (PDF, DOCX, XLSX, images) à la réunion ou à un point précis de l'ordre du jour. Realizes UJ-1.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Les participants convoqués peuvent consulter et télécharger ces pièces depuis l'application mobile et web.

---

### 5.2 Module 2 : Capture de Séance & Résilience Mobile

#### FR-201 : Enregistrement audio local résilient sur mobile
* **Description** : L'application mobile doit enregistrer le flux audio du microphone directement sur le stockage persistant de l'appareil par blocs autonomes horodatés (chunks de 60 secondes). Realizes UJ-2, UJ-4.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * *Exigence stricte* : Une interruption réseau ne doit causer aucune perte de l'enregistrement audio capturé localement sur les appareils supportés.
  * L'enregistrement se poursuit sans interruption lorsque l'écran est verrouillé ou que l'application passe en arrière-plan.

#### FR-202 : Gestion des interruptions système sur mobile
* **Description** : L'application mobile doit intercepter les événements d'interruption système (appel téléphonique entrant, alarme, batterie faible) pour suspendre proprement la capture et reprendre dès que possible. Realizes UJ-4.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * En cas d'appel entrant, le chunk en cours est immédiatement finalisé et persisté sur disque.
  * Un marqueur d'interruption temporaire est inséré sur la timeline de la session.
  * Dès la fin de l'appel, une notification incite l'utilisateur à reprendre l'enregistrement.

#### FR-203 : Synchronisation différée et reprise d'upload
* **Description** : L'application mobile doit téléverser les chunks audio vers le serveur de manière asynchrone dès que la connectivité réseau est disponible, avec reprise sur coupure (*resumable chunked upload*). Realizes UJ-4.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * En cas de coupure de réseau pendant l'upload, la transmission reprend au chunk non acquitté sans retransmettre l'intégralité du fichier.
  * Les chunks locaux ne sont supprimés de l'appareil qu'après validation d'intégrité par le serveur.

#### FR-204 : Importation de fichiers externes (Audio / Vidéo / Transcript)
* **Description** : L'utilisateur peut importer un fichier audio (MP3, WAV, M4A), vidéo (MP4) ou un transcript textuel préexistant (VTT, SRT, JSON) pour créer ou alimenter un Meeting Record. Realizes UJ-5.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Le système extrait la piste audio des conteneurs vidéo.
  * Le système ingère et aligne les timestamps des fichiers de sous-titres importés sur la timeline.

#### FR-205 : Console de séance en mode « Assisted » (Facultative)
* **Description** : Pendant l'enregistrement, le secrétaire peut facultativement utiliser une console de séance pour marquer le point d'ordre du jour en cours, ajouter une note horodatée, signaler une décision potentielle, une action potentielle ou pointer l'orateur actuel. Realizes UJ-3.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Aucune interaction dans la console n'est requise pour la réussite du traitement post-séance (*Principe du mode Passive*).
  * Les marqueurs posés en direct sont transmis au moteur d'ingestion comme ancres prioritaires.

---

### 5.3 Module 3 : Ingestion, Transcription & Assistance IA

#### FR-301 : Transcription horodatée & Diarisation non nominative
* **Description** : Le moteur d'ingestion génère une transcription intégrale segmentée avec horodatage début/fin et découpage par locuteurs anonymes (`SPEAKER_01`, `SPEAKER_02`). Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Chaque segment de texte transcrit comporte un timestamp précis à la seconde.
  * Les états `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH` sont explicitement étiquetés lorsque le signal acoustique est ambigu ou chevauché.

#### FR-302 : Extraction assistée de décisions et résolutions
* **Description** : L'IA analyse le transcript et les notes de séance pour détecter les décisions potentielles et leur statut contextuel, en créant des entités au statut `DRAFT_AI`. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Chaque décision proposée est obligatoirement reliée à son ancre de preuve (timestamp, citation textuelle).
  * L'IA s'abstient d'extraire une décision si le débat n'indique pas un accord formel (capacité d'abstention).

#### FR-303 : Extraction assistée d'actions et d'échéances
* **Description** : L'IA identifie les engagements d'action formulés en séance, en extrayant la description de la tâche, le responsable présumé et l'échéance évoquée, sous le statut `DRAFT_AI`. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Si aucun responsable certain n'est identifié dans le débat, le champ responsable est laissé à `UNASSIGNED` plutôt qu'inventé.
  * Si aucune date précise n'est arrêtée, le champ échéance est laissé vide (`NO_DUE_DATE`).

#### FR-304 : Synthèse de débats par point d'ordre du jour
* **Description** : L'IA génère un résumé narratif synthétique des échanges pour chaque point d'ordre du jour abordé, en distinguant les arguments principaux des conclusions arrêtées. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * La synthèse narrative est étiquetée comme contenu généré assisté, soumis à relecture humaine.

---

### 5.4 Module 4 : Revue Humaine & Attribution des Locuteurs

#### FR-401 : Console de réconciliation post-séance
* **Description** : Le secrétaire dispose d'une interface web unifiée lui permettant de visualiser le transcript, d'écouter les segments audio associés, et de valider, corriger ou rejeter les suggestions de décisions et d'actions de l'IA. Realizes UJ-6.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Le passage d'un élément de `DRAFT_AI` à `CONFIRMED_HUMAN` requiert une action explicite du secrétaire.
  * Les éléments rejetés sont conservés dans un registre d'audit des inférences écartées.

#### FR-402 : Lecteur audio synchronisé avec le transcript (Karaoké audio)
* **Description** : Dans l'interface de revue, le clic sur un mot, une phrase ou un timestamp du transcript positionne instantanément la tête de lecture audio sur le segment correspondant. Realizes UJ-6, UJ-7.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * La latence de calage audio lors d'un clic sur transcript est inférieure à 250 ms.
  * Le segment textuel en cours d'écoute est mis en surbrillance visuelle.

#### FR-403 : Attribution hybride et réconciliation globale de locuteurs
* **Description** : Le secrétaire peut associer un orateur réel (issu de la liste des participants) à un segment `SPEAKER_UNKNOWN` ou corriger une fausse attribution, avec option d'appliquer la correction à tous les segments similaires de la session. Realizes UJ-7.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * La réattribution met à jour instantanément la vue transcript et les attributions d'actions associées.
  * L'historique d'audit consigne l'auteur et l'horodatage de la réattribution manuelle.

---

### 5.5 Module 5 : Moteur Documentaire & Rule Packs

#### FR-501 : Génération documentaire multi-formats (Relevé & Procès-Verbal)
* **Description** : La plateforme produit au minimum deux gabarits de documents officiels exportables en formats DOCX et PDF : un *Relevé de Décisions* (synthétique) et un *Procès-Verbal / Compte Rendu formel* (détaillé). Realizes UJ-12.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Le document DOCX généré est éditable dans Microsoft Word / LibreOffice sans altération de la mise en page.
  * Le document PDF généré respecte strictement les en-têtes, pieds de page et la numérotation des pages.

#### FR-502 : Séparation stricte Champs Déterministes vs Récit Narratif
* **Description** : Le moteur documentaire garantit que les champs déterministes (composition du bureau, liste des présences, constatation du quorum, décompte des votes, dates, responsables d'actions) proviennent directement du Meeting Record sans modification possible par l'IA. Realizes UJ-8, UJ-12.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Aucune déformation orthographique, de date ou de chiffre n'est introduite sur les champs déterministes lors de la génération.

#### FR-503 : Contrôle de complétude procédurale (Rule Packs)
* **Description** : Le système applique un `Rule Pack` sélectionné (ex: `OHADA_BOARD`, `INTERNAL_CODIR`) pour vérifier la présence des mentions requises, le respect du quorum (Art. 454 AUSCGIE pour OHADA) et la désignation des signataires attendus (Art. 459 AUSCGIE). Realizes UJ-8, UJ-11.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * En cas de quorum non atteint ou de mention de bureau manquante, le système affiche une alerte de complétude bloquante ou informative selon le paramétrage du pack.
  * Le système ne garantit pas la validité juridique de fond mais certifie la complétude formelle selon les critères du pack.

---

### 5.6 Module 6 : Approbation & Officialisation

#### FR-601 : Workflow d'approbation et verrouillage de version
* **Description** : Le secrétaire transmet le document validé au Président (`APPROVAL_PENDING`). Le Président peut approuver le document, ce qui le bascule au statut immuable `OFFICIAL / APPROVED` (Version 1.0), ou le rejeter avec motifs de correction. Realizes UJ-8.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Une fois approuvé, le document et les décisions associées sont figés en lecture seule.
  * Toute modification ultérieure exige l'émission d'une nouvelle version incrémentale (v1.1 ou v2.0) avec justification.

#### FR-602 : Piste d'audit (Audit Trail)
* **Description** : La plateforme enregistre dans un journal immuable chaque événement critique survenu sur la réunion (création, début d'enregistrement, fin d'enregistrement, confirmation de décision, réattribution de locuteur, approbation de document, export). Realizes UJ-8.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Chaque entrée de log comporte l'identifiant de l'utilisateur, l'horodatage UTC, l'adresse IP et la nature de l'action.

---

### 5.7 Module 7 : Registre d'Actions & Boucle N $\rightarrow$ N+1

#### FR-701 : Registre des engagements de séance
* **Description** : La plateforme maintient un registre centralisé des actions issues des réunions. Chaque action comporte : description, responsable, date d'échéance optionnelle, statut (`OPEN`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `CANCELLED`), contexte source et lien vers la réunion d'origine. Realizes UJ-9.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Le porteur d'action peut modifier son statut et saisir un commentaire d'avancement.
  * *Exclusion explicite* : Pas de sous-tâches, de dépendances de type Gantt ni de sprint planning.

#### FR-702 : Boucle de continuité inter-séances (N $\rightarrow$ N+1)
* **Description** : Lors de la préparation d'une réunion rattachée à une série récurrente ou liée à une réunion passée, Reunitool propose automatiquement d'intégrer à l'ordre du jour la liste des actions pendantes (`OPEN`, `IN_PROGRESS`, `BLOCKED`) de la séance précédente. Realizes UJ-10.
* **Criticité** : `MVP MUST`
* **Conséquences testables** :
  * Les actions au statut `DONE` ou `CANCELLED` ne sont pas réintroduites comme tâches ouvertes.
  * Le secrétaire peut accepter, ajuster ou retirer les actions proposées pour l'ordre du jour N+1.

---

## 6. Matrices de Référence & Machines d'États

### 6.1 Matrice Personas $\times$ Capacités

| Capacité Fonctionnelle | Secrétaire (P-1) | Président (P-2) | Porteur d'Action (P-3) | Participant (P-4) |
| :--- | :---: | :---: | :---: | :---: |
| **Créer & paramétrer une séance** | **R/W** | R/W | No Access | No Access |
| **Démarrer / Arrêter la capture** | **R/W** | R/W | No Access | No Access |
| **Console d'assistance en direct** | **R/W** | R/W | Read Only (si invité) | Read Only |
| **Réconcilier les inférences IA** | **R/W** | Read Only | No Access | No Access |
| **Approuver / Rejeter le document officiel** | Submit | **Approve / Reject** | No Access | No Access |
| **Consulter le document officiel** | Read | Read | Read | Read |
| **Mettre à jour le statut d'une action** | R/W (toutes) | R/W (toutes) | **R/W (ses actions)** | No Access |
| **Consulter la preuve audio/source** | **Full** | **Full** | **Sur ses actions** | Selon permissions |

---

### 6.2 Machine d'États : Cycle de Vie de la Réunion (`Meeting Lifecycle`)

```mermaid
stateDiagram-v2
    [*] --> DRAFT : Création séance
    DRAFT --> SCHEDULED : Ordre du jour & Convocations prêtes
    SCHEDULED --> IN_SESSION : Démarrage capture (Live)
    DRAFT --> IN_SESSION : Start Meeting Now (Improvisé)
    IN_SESSION --> IN_SESSION : Mode Assisted (Marqueurs, Notes)
    IN_SESSION --> PROCESSING_AI : Clôture séance & fin upload
    PROCESSING_AI --> REVIEW_PENDING : Transcription & Extractions terminées
    REVIEW_PENDING --> APPROVAL_PENDING : Revue secrétaire finalisée
    APPROVAL_PENDING --> REVIEW_PENDING : Rejet par Président (Demande corrections)
    APPROVAL_PENDING --> APPROVED_OFFICIAL : Approbation Président
    APPROVED_OFFICIAL --> ARCHIVED : Archivage / Clôture série
```

---

### 6.3 Machine d'États : Chaîne de Confiance (`Truth Tiering`)

```mermaid
stateDiagram-v2
    [*] --> DETECTED_BY_AI : Extraction automatique transcript
    DETECTED_BY_AI --> CONFIRMED_HUMAN : Validation secrétaire
    DETECTED_BY_AI --> DISCARDED : Rejet secrétaire
    DETECTED_BY_AI --> EDITED_CONFIRMED : Correction texte/orateur par secrétaire
    CONFIRMED_HUMAN --> APPROVED_OFFICIAL : Approbation document global par Président
    EDITED_CONFIRMED --> APPROVED_OFFICIAL : Approbation document global par Président
    APPROVED_OFFICIAL --> [*] : Verrouillage immuable
```

---

### 6.4 Machine d'États : Registre d'Actions

```mermaid
stateDiagram-v2
    [*] --> OPEN : Décision confirmée en séance N
    OPEN --> IN_PROGRESS : Prise en charge par le porteur
    IN_PROGRESS --> BLOCKED : Signalement d'obstacle
    BLOCKED --> IN_PROGRESS : Obstacle levé
    IN_PROGRESS --> DONE : Livrable achevé
    OPEN --> DONE : Réalisation immédiate
    OPEN --> CANCELLED : Décision abandonnée en séance N+1
    IN_PROGRESS --> CANCELLED : Abandon arbitrage
    BLOCKED --> CANCELLED : Blocage définitif
    
    note right of BLOCKED
        Les états OPEN, IN_PROGRESS et BLOCKED
        sont réinjectés à l'ordre du jour N+1
    end note
```

---

### 6.5 Matrice des Droits & Permissions (RBAC Fonctionnel)

| Rôle dans l'Organisation / Séance | Accès Organisation | Accès Séances Assignées | Déclencher Capture | Modifier Transcript / Inférences | Approuver PV Officiel | Éditer Templates & Rule Packs |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Org Admin** | Administrateur | Selon affectation | Oui | Oui | Oui | **Oui** |
| **Séance : Président** | Membre | Propriétaire | Oui | Relecture | **Oui** | Non |
| **Séance : Secrétaire** | Membre | Gestionnaire | **Oui** | **Oui** | Soumission | Non |
| **Séance : Contributeur** | Membre | Participant | Non | Non | Non | Non |
| **Séance : Invité Externe** | Aucun | Accès restreint séance | Non | Non | Non | Non |

---

## 7. Exigences Non Fonctionnelles (NFRs)

### 7.1 Fiabilité & Résilience Audio
* **NFR-101 (Intégrité locale)** : Une coupure réseau, qu'elle dure 1 minute ou 4 heures, ne doit entraîner aucune perte du flux audio enregistré localement sur un appareil supporté.
* **NFR-102 (Tolérance aux pannes d'énergie)** : En cas d'extinction brutale du terminal mobile (batterie à 0%), le système doit garantir l'intégrité de tous les chunks de 60 secondes enregistrés jusqu'à la dernière seconde avant coupure.
* **NFR-103 (Reprise d'upload)** : La reprise de téléversement après reconnexion réseau doit s'effectuer de manière autonome en tâche de fond sans intervention manuelle de l'utilisateur.

### 7.2 Sécurité & Confidentialité
* **NFR-201 (Chiffrement au repos et en transit)** : Tous les flux audio, transcripts et pièces jointes doivent être chiffrés en transit (TLS 1.3) et au repos (AES-256).
* **NFR-202 (Isolation Multi-Tenant)** : Étanchéité absolue des données entre organisations : aucune requête de lecture ou d'écriture ne peut franchir les limites du tenant de l'organisation.
* **NFR-203 (Politique Zéro Entraînement IA)** : Les données audio, textuelles et nominatives transmises aux APIs de traitement IA ne doivent sous aucun prétexte être conservées ou réutilisées pour l'entraînement de modèles publics.

### 7.3 Performance & Ergonomie
* **NFR-301 (Réactivité de lecture synchronisée)** : Le temps de réponse entre un clic sur le transcript et le démarrage de la lecture audio du passage correspondant doit être inférieur à 250 millisecondes.
* **NFR-302 (Délai de traitement post-séance)** : Pour un enregistrement d'une heure, la transcription, la diarisation et l'extraction initiale des suggestions `DRAFT_AI` doivent être finalisées en moins de 15% du temps réel de la réunion (soit moins de 9 minutes).
* **NFR-303 (Consommation de batterie mobile)** : L'enregistrement audio continu avec écran verrouillé ne doit pas excéder 8% de décharge de batterie par heure sur un smartphone de référence standard.

### 7.4 Disponibilité & Compatibilité
* **NFR-401 (Compatibilité OS Mobile)** : L'application mobile doit fonctionner de manière certifiée sur Android 11+ et iOS 16+.
* **NFR-402 (Compatibilité Web)** : La console web de préparation, revue et administration doit fonctionner sur Chrome, Safari, Edge et Firefox récents.

---

## 8. Gestion des Cas Limites (Edge Cases)

| Code | Situation Rencontrée | Comportement Attendu du Système | Règle de Résolution |
| :--- | :--- | :--- | :--- |
| **EC-01** | Une personne non inscrite sur la liste intervient en séance. | L'ASR attribue un cluster `SPEAKER_UNKNOWN`. Lors de la revue, le secrétaire peut créer une fiche « Invité » et lui associer les propos en un clic. | Ne jamais bloquer la capture ; créer l'intervenant a posteriori. |
| **EC-02** | Plusieurs personnes parlent en même temps (cacophonie). | L'ASR identifie le segment comme `OVERLAPPING_SPEECH` avec horodatage. L'IA s'abstient d'inventer des propos et signale le passage pour arbitrage humain. | Pas d'hallucination ; marquage d'ambiguïté explicite. |
| **EC-03** | Un participant utilise le smartphone d'un collègue pour parler. | Le système dissocie l'identité matérielle du terminal de l'identité de l'orateur. L'attribution reste basée sur la voix et la validation humaine. | `Device ID != Speaker Identity`. |
| **EC-04** | Le secrétaire n'interagit jamais avec la console en séance. | Le système capture l'audio en mode *Passive* complet. Le traitement post-séance reconstruit l'intégralité du compte rendu sans pénalité. | L'assistance live n'est jamais obligatoire. |
| **EC-05** | Perte de connectivité réseau pendant 45 minutes. | L'enregistrement continue en mémoire locale. Le téléversement se met en attente et reprend automatiquement dès reconnexion. | Zéro perte audio locale garantie. |
| **EC-06** | Arrêt brutal du téléphone (déchargement de batterie). | Les chunks enregistrés sur flash jusqu'à la dernière minute sont récupérés au redémarrage. Le dernier chunk incomplet est purgé ou réparé. | Chunks de 60s autonomes. |
| **EC-07** | Audio partiellement inaudible (bruit de climatisation intense). | Les passages non intelligibles sont étiquetés `[INAUDIBLE : 00:23:10]` dans le transcript sans invention de texte par le LLM. | Capacité d'abstention stricte. |
| **EC-08** | Décision longuement débattue mais non actée. | L'IA détecte l'absence de formule conclusive et classe le point en « Sujet de discussion » sans créer de décision `DRAFT_AI`. | Vérification des formules de clôture d'arbitrage. |
| **EC-09** | Plusieurs responsables possibles mentionnés dans le débat. | Le champ responsable est laissé à `UNASSIGNED` ou assorti d'un avertissement : *« 2 responsables possibles détectés : Patrick, Mamadou »*. | Arbitrage laissé au secrétaire. |
| **EC-10** | Action énoncée sans aucune date d'échéance. | L'action est enregistrée avec le champ échéance à `NON_PRECISEE`. Aucune date fictive n'est inventée. | Honnêteté des données sources. |
| **EC-11** | Action annulée lors de la réunion suivante (N+1). | L'action passe au statut `CANCELLED` lors du point de revue de N+1 avec mention de la séance d'annulation. | Clôture d'action traçable. |
| **EC-12** | Document final rejeté par le Président approbateur. | Le document repasse à l'état `REVIEW_PENDING` avec le commentaire de rejet du Président. Le secrétaire applique les corrections. | Cycle de révision formalisé. |
| **EC-13** | Changement impromptu de l'ordre du jour en séance. | Le secrétaire peut réordonner ou ajouter un point d'ordre du jour en direct dans la console sans casser la timeline. | Flexibilité opérationnelle. |
| **EC-14** | Arrivée tardive ou départ anticipé d'un membre. | Le secrétaire note l'heure d'arrivée/départ dans la fiche de présence pour recalculer la validité du quorum sur chaque vote. | Précision statutaire (Art. 454). |
| **EC-15** | Import d'un transcript textuel sans fichier audio associé. | Le système ingère le texte, extrait les décisions et actions, et désactive le lecteur audio sur les ancres de preuve. | Mode texte dégradé supporté. |

---

## 9. Métriques de Succès & Hypothèses de Validation

Les indicateurs suivants constituent les hypothèses d'apprentissage produit à tester lors de la phase pilote MVP :

| Code | Métrique Produit | Hypothèse Cible (À Valider) | Méthode de Mesure |
| :--- | :--- | :--- | :--- |
| **SM-1** | **Délai de première version exploitable** | Réduction de $\ge 50\%$ du temps entre la clôture de séance et la transmission pour approbation par rapport aux méthodes manuelles antérieures. | Horodatage système : `IN_SESSION(End) -> APPROVAL_PENDING`. |
| **SM-2** | **Pertinence des suggestions IA** | $\ge 70\%$ des décisions et actions suggérées en `DRAFT_AI` sont confirmées (avec ou sans retouche mineure) par le secrétaire. | Ratio : `CONFIRMED / (CONFIRMED + DISCARDED)`. |
| **SM-3** | **Taux de faux positifs décisionnels** | $< 10\%$ de décisions inventées sur des débats non conclusifs. | Audit régulier des rejets de décisions par les secrétaires. |
| **SM-4** | **Continuité d'exécution inter-séances** | $\ge 75\%$ des actions d'une séance précédente pointées et actualisées lors de la séance suivante. | Analyse des statuts d'actions au passage N $\rightarrow$ N+1. |
| **SM-5** | **Zéro perte de capture réseau** | $0$ incident de perte d'enregistrement audio imputable à une défaillance réseau sur terminaux supportés. | Télémétrie d'erreur d'upload et crash logs mobiles. |
| **SM-C1** *(Contre-métrique)* | **Charge mentale du secrétaire en direct** | Le nombre d'interactions manuelles en mode *Assisted* ne doit pas excéder 12 clics/heure pour préserver l'écoute active des débats. | Télémétrie d'événements de clic en cours de séance. |

---

## 10. Portes de Validation Technique (POC Gates)

Avant ou pendant le cadrage d'architecture détaillée, les trois POCs suivants doivent valider les risques résiduels :

### POC Gate 1 : Résilience Mobile d'Arrière-Plan
* **Objectif** : Valider sur un terminal Android et un iPhone que l'enregistrement se poursuit sans corruption pendant 120 minutes en écran verrouillé, résiste à une coupure réseau de 30 minutes et reprend après un appel téléphonique entrant.
* **Critère de passage (Gate)** : 100% de l'audio local récupérable et assemblable sans décalage temporel.

### POC Gate 2 : Moteur Documentaire 4D & Séparation Déterministe
* **Objectif** : Valider la génération d'un PV officiel sous Word (.docx) avec injection exacte des variables de présence, de quorum et de vote, combinée à l'insertion de synthèses narratives.
* **Critère de passage (Gate)** : Rendu visuel 100% conforme à un modèle institutionnel sans déformation de mise en page.

### POC Gate 3 : Extraction Structurée & Abstention IA
* **Objectif** : Mesurer sur 3 enregistrements réels le comportement du prompt d'extraction de décisions face à des débats oraux non directifs.
* **Critère de passage (Gate)** : Aucune hallucination de décision en cas de débat sans conclusion formelle.

---

## 11. Fonctionnalités Différées (Post-MVP & Future)

Les capacités suivantes sont expressément **exclues du MVP** :

1. **Bots natifs Meet / Zoom / Teams et intégrateurs tiers (Recall.ai)** *(Post-MVP)* : Évite la dépendance d'API et les coûts variables par minute en phase initiale.
2. **Microphones distribués par smartphones (Swarm)** *(R&D Future)* : Évite l'écueil acoustique de la dérive d'horloge (*clock drift*).
3. **Identification par biométrie vocale** *(Exclue)* : Évite les contraintes réglementaires lourdes sur les données biométriques.
4. **Module Conférences & Q&A public avec modération** *(Extension Future)* : Ne doit pas diluer le focus gouvernance.
5. **Gestion de projet complète** *(Exclue)* : Pas de sous-tâches, de dépendances de Gantt ou de sprint board.
6. **Signature électronique certifiée eIDAS / PKI lourde** *(Post-MVP)* : Le MVP s'appuie sur une approbation authentifiée par identifiant et horodatage.
7. **Recherche organisationnelle en graphe temporel (GraphRAG)** *(Post-MVP)* : Le MVP fournit une recherche textuelle et par métadonnées structurées.
8. **Moteur WebRTC de visioconférence propriétaire** *(Strictement Hors Périmètre)*.

---

## 12. Risques Produit Résiduels & Atténuations

| Risque Identifié | Impact | Probabilité | Stratégie d'Atténuation PRD |
| :--- | :--- | :--- | :--- |
| **Rejet par charge mentale en séance** | Élevé | Moyenne | Le mode *Passive* fonctionne de bout en bout avec zéro interaction obligatoire. |
| **Dérive vers un outil de gestion de tâches générique** | Élevé | Élevée | Bornage strict du registre aux engagements de séance ; interdiction des sous-tâches et kanbans. |
| **Erreur d'interprétation juridique d'un Rule Pack** | Critique | Faible | Formulation explicite : Reunitool assiste la complétude formelle, sans se substituer à la validation humaine. |
| **Hétérogénéité des constructeurs Android (Tueur de background)** | Élevé | Élevée | Emploi obligatoire d'un Foreground Service certifié, testé rigoureusement via le POC-1. |

---

## 13. Questions Ouvertes Résiduelles

1. **Période de rétention locale des chunks audio sur mobile** :
   * *Recommandation PRD* : Conservation des fichiers locaux chiffrés pendant 7 jours après confirmation de synchronisation serveur, avant purge automatique, pour permettre un recours manuel en cas d'incident.
2. **Niveau d'exposition des brouillons de réunion aux simples participants** :
   * *Recommandation PRD* : Par défaut, les participants n'accèdent aux informations de la réunion qu'une fois le document passé au statut `OFFICIAL / APPROVED`, sauf invitation explicite par le secrétaire lors de la phase de revue.
