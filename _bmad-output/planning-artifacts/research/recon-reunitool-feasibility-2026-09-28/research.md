# Deep Recon: Rapport de Faisabilité et d'Analyse Concurrentielle Reunitool

**Date de référence** : Septembre 2026  
**Auteur** : Mary (Business Analyst) — Unité Deep Recon BMAD  
**Statut** : Rapport Révisé Post-Arbitrages Product Owner  
**Workspace** : `_bmad-output/planning-artifacts/research/recon-reunitool-feasibility-2026-09-28`

---

## 1. Executive Research Summary

Cette étude de faisabilité et d'intelligence de marché a été menée pour éprouver rigoureusement les hypothèses du Product Brief de **Reunitool** avant l'étape de spécification formelle (PRD).

### Enseignements et Constats Majeurs
1. **Une segmentation nette du marché validant notre créneau d'intervention** :
   * Les assistants de réunion IA (Otter, Fireflies, Fathom, Granola, Copilot, Zoom AI Companion) sont orientés vers la productivité individuelle ou commerciale. Ils tendent à traiter la synthèse générée comme un produit fini sans hiérarchisation formelle de validation, n'intègrent pas la gestion des règles statutaires (quorum, scrutins), et ignorent les réunions physiques en environnement hors-ligne ou à connectivité dégradée.
   * Les portails de gouvernance d'entreprise (Diligent Boards, Sherpany) offrent le cadre formel et la gestion documentaire statutaire, mais reposent sur des processus manuels lourds, sans intelligence de capture audio en temps réel, avec des coûts d'accès élevés (souvent 15k€ à 50k€/an).
   * **Reunitool adresse l'espace intermédiaire** : combiner l'accélération d'une capture audio assistée par IA avec l'auditabilité, les contrôles de complétude et la continuité inter-séances attendus par les instances formelles.
2. **Le multi-microphone distribué par smartphones relève de la R&D avancée** :
   * En raison de la dérive d'horloge physique (*clock drift* de 5 à 50 ppm) inhérente aux composants grand public, fusionner simultanément plusieurs flux audio de smartphones sans synchronisation matérielle crée des décalages d'échantillons et des artefacts acoustiques (filtrage en peigne). Cette capacité est formellement classée en **R&D Future**, tandis que l'invariance conceptuelle `1 MeetingSession -> N CaptureSources` est préservée.
3. **La biométrie vocale écartée au profit de l'Attribution Hybride Contextuelle** :
   * L'usage d'empreintes vocales pour identifier des personnes de manière unique déclenche des exigences réglementaires renforcées en matière de données biométriques (consentement explicite, analyse d'impact, conformité RGPD / Convention de Malabo / législations nationales). Cette complexité n'étant pas requise pour la valeur cible du MVP, Reunitool retient une stratégie d'attribution contextuelle hybride.
4. **Assistance à la conformité via les *Compliance / Governance Rule Packs*** :
   * L'analyse des règles encadrant les délibérations (ex: droit OHADA des sociétés commerciales) confirme la pertinence d'outils vérifiant la complétude des mentions obligatoires (bureau, quorum, votes, signatures). Reunitool formalise cette approche par des modules configurables (`Rule Packs`), sans jamais se substituer au jugement juridique humain.

---

## 2. Sources & Méthode de Recherche

Les investigations s'appuient sur :
* Les documentations officielles développeurs de Google Workspace (Meet Media API, REST API), Zoom Video Communications (RTMS, Meeting SDK) et Microsoft Graph Communications (Calls Media Platform).
* Les retours d'expérience d'ingénierie sur les infrastructures de capture de réunions (Recall.ai, architectures WebRTC).
* L'étude comparative des solutions de meeting management et de gouvernance (Granola.ai, Sherpany, Decisions for Teams, Diligent).
* Les travaux acoustiques sur l'alignement temporel par corrélation croisée et la dérive d'oscillateurs sur terminaux mobiles.
* L'Acte Uniforme OHADA relatif au droit des sociétés commerciales et du groupement d’intérêt économique (AUSCGIE, notamment articles 454, 458, 459).
* Les directives d'ingénierie mobile pour l'exécution d'arrière-plan audio sur Android (Foreground Services, Doze Mode) et iOS (`AVAudioSession`, `UIBackgroundModes`).

---

## 3. Matrice des Capacités Meet / Zoom / Teams

L'étude des trois plateformes majeures en 2026 montre des architectures très disparates, interdisant toute abstraction prématurée en une API unique :

| Critère | Google Meet | Zoom | Microsoft Teams |
| :--- | :--- | :--- | :--- |
| **Accès Flux Temps Réel** | **Meet Media API** (WebRTC brut). En *Developer Preview*. Soumis à l'activation admin et à l'adhésion au programme pour le tenant et les participants. | **Realtime Media Streams (RTMS)** via WebSockets (par participant). SDK Meeting natif C++/Linux pour flux PCM 16LE. | **Graph Calls Media Platform**. Nécessite un bot applicatif C# (.NET uniquement) hébergé sous Windows Server. |
| **Pistes Séparées par Participant** | Disponible via Meet Media API (identifiant CSRC), complexe à manipuler. | **Oui** nativement via RTMS ou via enregistrement local client ("separate audio files"). | Possible via bot applicatif C# recevant les paquets PCM par flux entrant. |
| **Récupération Post-Réunion** | REST API Google Meet : accès aux artefacts stockés sur Drive (Docs/Transcripts) si activés. | REST API Cloud Recording / Transcript standard et mature. | Graph API `/communications/onlineMeetings/{id}/transcripts` (VTT/JSON). |
| **Extensions Embarquées (Side Panel)** | **Google Meet Add-ons SDK** : ouverture d'une iframe dans le panneau latéral. | **Zoom Apps** : WebView intégrée dans le client Zoom. | **Teams Meeting Apps** : Side panel pendant la réunion via Teams JS SDK. |
| **Contraintes d'Autorisation** | Élevées pour la Media API. Modérées pour un Add-on Meet. | Contrôle Admin sur la Marketplace et les webhooks. | **Très strictes** : Consentement administrateur global du tenant M365 pour les permissions `Calls.AccessMedia.All`. |

### Arbitrage Produit pour le MVP
Le MVP de Reunitool **ne dépendra d'aucun bot de réunion distant ni d'agrégateur tiers payant (Recall.ai)**.
* **MVP Supporté** : Import de fichiers audio/vidéo enregistrés, import de transcripts préexistants, et capture physique/mobile autonome.
* La capture desktop locale de l'audio système pourra être étudiée comme complément si elle est stable sur les OS cibles, sans constituer une dépendance bloquante.
* Les passerelles temps réel (RTMS, Media API, Graph) restent des adaptateurs spécifiques (`CaptureSourceAdapter`) pour les versions ultérieures.

---

## 4. Analyse du Paysage Concurrentiel

| Produit | Type de Réunion | Capture Physique & Offline | Speaker Attribution | Chaîne de Validation & Vérité | Modèle Documentaire | Limite pour notre ICP |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Otter.ai / Fireflies.ai** | Virtuel prioritaire (bots) | Mobile basique en ligne. Pas de vrai offline résilient. | Diarisation acoustique propriétaire ou cloud. | Synthèse générée sans cycle de validation explicite. | Résumé standardisé, intégrations CRM/Slack. | Conçu pour la prise de notes informelle ; inadapté au formalisme d'instance et aux exigences de conformité. |
| **Granola.ai** | Virtuel & physique (sans bot) | Desktop (Mac/Win) et mobile récent. Pas de bot en réunion. | Basique / Fréquemment non attribué. | Les notes humaines servent d'ancre au LLM pour étoffer la synthèse. | Notes markdown / Notion soignées, orientation individuelle. | Outil mono-utilisateur. Pas de gestion de rôles (Secrétaire vs Président), ni de suivi d'engagements inter-séances. |
| **Zoom AI / Teams Copilot** | Virtuel captif (Zoom/Teams) | Inexistant sans équipement de salle propriétaire. | Lié au compte connecté. | Synthèse automatique sans workflow de réconciliation formelle. | Format rigide propriétaire. | Enfermé dans l'écosystème de l'éditeur ; inopérant en séance physique hors-ligne. |
| **Sherpany / Diligent Boards** | Physique & Hybride | Oui (tablettes/web), mais **sans capture audio intelligente**. | Saisie manuelle par le secrétaire. | Validation humaine stricte et formelle. | PV d'administration, respect de l'ordre du jour, vote formel. | Outils traditionnels très coûteux (15k€ - 50k€/an), lourds à déployer, dépourvus d'assistance IA à la capture. |

---

## 5. Recherche sur la Capture en Réunion Physique & Offline

### 5.1 Gestion de l'Arrière-Plan Mobile
* **Android** : Un enregistrement de longue durée (2 à 4h) requiert impérativement un **Foreground Service** avec notification permanente (`startForeground()`) et l'acquisition d'un `PARTIAL_WAKE_LOCK`. À défaut, le mécanisme d'optimisation Doze Mode suspend le thread après quelques minutes d'inactivité de l'écran.
* **iOS** : La continuité nécessite la déclaration de `UIBackgroundModes` avec la composante `audio` et la configuration d'une `AVAudioSession` adaptée. L'application doit obligatoirement écouter les interruptions système (`AVAudioSessionInterruptionNotification`, ex: appel téléphonique entrant) pour mettre en pause proprement le flux et notifier l'utilisateur de la reprise.

### 5.2 Résilience et Découpage en Chunks
* **Principe d'intégrité validé** : Éviter d'écrire un fichier audio continu unique sans validation régulière, sous peine de corrompre l'entête du conteneur en cas d'extinction brutale de la batterie.
* **Architecture recommandée** :
  1. Écriture locale sur le stockage persistant par **chunks autonomes de 60 secondes** (AAC/Opus).
  2. Indexation locale en base (SQLite/Room/CoreData) avec état de synchronisation (`RECORDED`, `PENDING_UPLOAD`, `SYNCED`).
  3. Protocole d'upload résilient par blocs en tâche de fond.

---

## 6. Faisabilité du Multi-Sources (`1 MeetingSession -> N CaptureSources`)

Il convient de distinguer rigoureusement la modélisation métier et le traitement du signal acoustique :

* **Invariant de Domaine** : Une session de réunion (`MeetingSession`) est une entité unique pouvant référencer plusieurs sources (`CaptureSources` : fichier audio salle, enregistrement mobile, transcript importé).
* **Déclinaison par phase** :
  * **MVP** : Une seule source audio active principale par espace physique. Possibilité d'attacher des artefacts complémentaires (fichiers importés, transcript textuel) sur une timeline unifiée.
  * **Post-MVP** : Gestion d'une source principale et d'une source de secours, ou association d'un flux physique et d'un flux distant sans mixage destructif.
  * **R&D Future (Exclue du MVP)** : Réseau de smartphones distribués (*microphone swarm*) avec beamforming logiciel. En raison de la dérive d'horloge (*clock drift* de 5 à 50 ppm, soit 18 à 180 ms de décalage par heure), la fusion acoustique simultanée sur du matériel grand public exige une R&D lourde non justifiée à ce stade.

---

## 7. Identification des Locuteurs : L'Approche Hybride Contextuelle

### 7.1 Cadre Juridique et Données Biométriques
* L'utilisation d'empreintes vocales pour identifier des personnes de manière unique relève, selon les juridictions (ex: RGPD Art. 9, Convention de Malabo Art. 14, lois nationales de protection des données), du traitement de **données biométriques**.
* Ce type de traitement déclenche des contraintes renforcées : recueil d'un consentement explicite préalable, analyses d'impact sur la protection des données (AIPD), exigences de sécurité et de localisation des données.
* Cette lourdeur juridique et opérationnelle n'étant pas nécessaire à la valeur d'usage du MVP, **la biométrie vocale est écartée**.

### 7.2 Composantes de l'Attribution Hybride Contextuelle
Le système s'appuie sur une combinaison de signaux pragmatiques :
1. **Diarisation acoustique non nominative** : Découpage par locuteurs anonymes (`SPEAKER_01`, `SPEAKER_02`).
2. **Métadonnées de session** : Rapprochement avec la liste des participants convoqués et présents.
3. **États natifs acceptés** : Tolérance explicite de `SPEAKER_UNKNOWN` et identification de `OVERLAPPING_SPEECH` sans forcer d'attribution erronée.
4. **Heuristiques lexicales d'auto-présentation** : Détection des formules d'introduction ("Bonjour, ici le Directeur Financier...") pour proposer une attribution avec indice de confiance.
5. **Console d'assistance en séance (Facultative)** : Possibilité pour le secrétaire d'associer un orateur en direct d'un simple clic.
6. **Réconciliation post-séance** : Correction et réattribution rapide lors de la revue sur desktop.

---

## 8. Vérité & Traçabilité : Chaîne de Confiance Tripartite

Reunitool structure la validation selon trois paliers étanches :

$$\text{DRAFT\_AI} \xrightarrow{\text{Revue Secrétaire}} \text{CONFIRMED\_HUMAN} \xrightarrow{\text{Approbation / Signature}} \text{OFFICIAL\_APPROVED}$$

* **DRAFT_AI** : Inférence ou extraction suggérée par l'IA à partir du transcript.
* **CONFIRMED_HUMAN** : Élément revu, corrigé ou validé par le secrétaire ou gestionnaire de séance.
* **OFFICIAL / APPROVED** : Document ou résolution validé selon le circuit d'approbation officiel de l'organisation.
* **Garantie de provenance** : Toute décision ou action extraite doit être ancrée dans le transcript (timestamp début/fin, citation textuelle brute, orateur associé). Le système doit explicitement **s'abstenir** ou signaler une incertitude plutôt que d'extrapoler une décision ambiguë.

---

## 9. Moteur de Templates Documentaires & Séparation des Données

Le moteur documentaire à 4 dimensions (Présentation, Structure, Data Mapping, Règles de génération) repose sur un principe de conception fondamental :

### 9.1 Champs Déterministes (Deterministic Fields)
* *Exemples* : Noms et rôles des participants, relevé de présence, constatation du quorum, décompte des votes, dates, responsables d'actions, statut de validation.
* *Règle* : Ces données proviennent directement de la structure validée du *Meeting Record*. **Le LLM ne doit en aucun cas les reformuler ou les réécrire librement.** Elles sont injectées de façon déterministe dans le template (ex: via Carbone ou `docx-templates`).

### 9.2 Récit Généré (Generated Narrative)
* *Exemples* : Synthèse des débats par point d'ordre du jour, résumé exécutif global.
* *Règle* : Ces sections narratives peuvent être produites avec assistance par IA, sous supervision humaine et avec maintien des liens de provenance vers les débats sources.

---

## 10. Registre d'Actions & Continuité Inter-Séances (N $\rightarrow$ N+1)

### Arbitrage de Périmètre MVP
Reunitool ne cherche pas à concurrencer Jira, Asana ou Trello :
* **Périmètre d'une Action MVP** : Responsable, description claire, échéance éventuelle, statut initial (`OPEN`, `IN_PROGRESS`, `BLOCKED`, `DONE`, `CANCELLED`), contexte/source de l'engagement, réunion d'origine.
* **Boucle de Continuité N $\rightarrow$ N+1** :
  1. Les actions ouvertes de la séance N sont automatiquement reprises lors de la préparation de la séance N+1 (généralement au point d'ordre du jour dédié à la revue des actions passées).
  2. Lors de la séance N+1, le statut de chaque action peut être pointé (reconduite, clôturée, bloquée).
* **Exclusions fermes du MVP** : Sous-tâches, diagrammes de Gantt, dépendances complexes, kanbans de développement, gestion de projet généraliste. Les exports vers Jira/Asana pourront intervenir ultérieurement par connecteurs.

---

## 11. Cadre Juridique des Délibérations : L'Exemple du Droit OHADA

L'Acte Uniforme relatif au droit des sociétés commerciales et du GIE (AUSCGIE) illustre la rigueur des exigences applicables aux instances statutaires :

* **Article 454** : Définit les règles de validité des délibérations du Conseil d'Administration : présence effective d'au moins la moitié des administrateurs (quorum) et décisions prises à la majorité des membres présents ou représentés (sauf statuts prévoyant une majorité plus forte).
* **Article 458** : Impose que les délibérations soient constatées par des **procès-verbaux établis sur un registre spécial** tenu au siège social, coté et paraphé par l'autorité judiciaire compétente (ou sur feuilles mobiles numérotées et paraphées). Mentionne obligatoirement la date, le lieu, les administrateurs présents, représentés ou absents, les autres participants, ainsi que la survenance d'éventuels incidents techniques en cas de recours à la visioconférence.
* **Article 459** : Fixe les conditions de certification et signature des procès-verbaux (signature du président de séance et d'au moins un administrateur ; en cas d'empêchement du président, signature par au moins deux administrateurs).

### Repositionnement Produit : *Compliance / Governance Rule Packs*
Reunitool ne doit pas prétendre "garantir universellement la conformité légale". L'outil intègre plutôt la notion de **Rule Packs** configurables (ex: `OHADA_BOARD`, `INTERNAL_CODIR`, `PROJECT_COMMITTEE`, `MINISTRY_COMMITTEE`) :
* Le Rule Pack spécifie les contrôles de complétude (présence des mentions de bureau, calcul automatique de conformité du quorum selon l'Art. 454, traçabilité des votes, signatures attendues).
* Il produit un document structuré et contrôlé, **prêt pour approbation et signature**, tout en laissant la responsabilité de la validation juridique aux personnes habilitées.

---

## 12. Matrice de Différenciation Produit Révisée

L'évaluation concurrentielle est réétalonnée selon une échelle prudente :

| Capacité Produit | Classification | Justification & Positionnement Reunitool |
| :--- | :--- | :--- |
| **Transcription audio (ASR)** | **Commodity** | Accessible via de multiples API (Whisper, Gemini, Azure). Aucune différenciation sur le moteur ASR lui-même. |
| **Résumé généraliste de réunion** | **Commodity** | Présent dans toutes les solutions courantes. Faible valeur pour les instances formelles sans ancrage précis. |
| **Chaîne de validation tripartite (Truth Tiering)** | **Potential Structural Differentiator** | `DRAFT_AI -> CONFIRMED -> OFFICIAL` avec traçabilité vers la preuve. Répond directement aux exigences d'intégrité des directions. |
| **Le *Meeting Record* vérifiable** | **Potential Structural Differentiator** | Structure pivot unifiée reliant ordre du jour, présences, délibérations, décisions et preuves. |
| **Boucle d'engagements N $\rightarrow$ N+1** | **Potential Differentiator** | Continuité institutionnelle native sans nécessiter d'outil tiers de gestion de projet. |
| **Capture mobile résiliente hors-ligne** | **Potential Differentiator** | Conçue pour résister aux aléas réseau du terrain, là où les solutions web-first échouent. |
| **Génération documentaire par Rule Packs** | **Potential Structural Differentiator** | Production de documents statutaires et administratifs structurés avec séparation strict déterministe / narratif. |
| **Attribution hybride des locuteurs** | **Under-served Capability** | Alternative pragmatique à la biométrie vocale lourde, tolérant nativement `SPEAKER_UNKNOWN`. |
| **Modes continus (Passive / Assisted)** | **Common Capability (Execution Focus)** | Offrir une assistance sans imposer de contrainte d'usage en séance. |
| **Microphones distribués (Swarm)** | **High-Risk R&D** | Problème de dérive d'horloge. Différé en R&D future. |
| **Module Conférences / Q&A grand public** | **Future Extension** | Extension modulaire du moteur de séance, hors focus du MVP gouvernance. |

---

## 13. Définition des POCs Recommandés & Critères Révisés

Avant d'engager le développement, trois expérimentations techniques ciblées sont recommandées :

### POC-1 : Résilience de la Capture Mobile en Conditions Réelles
* **Objectif Produit** : *Une interruption de réseau ne doit pas provoquer de perte de l'enregistrement audio capturé localement sur un appareil supporté.*
* **Scénarios de test à éprouver** :
  1. Enregistrement continu de 120 minutes avec écran verrouillé (Doze Mode Android / Background iOS).
  2. Coupure brutale du réseau (passage en mode avion) pendant 30 minutes, puis reconnexion.
  3. Interruption par appel téléphonique entrant ou alarme système.
  4. Simulation d'un crash de l'application ou arrêt forcé, avec vérification de la reprise et de l'intégrité des chunks enregistrés.
  5. Comportement en contexte de stockage résiduel faible et batterie faible.

### POC-2 : Moteur Documentaire 4D & Séparation Déterministe / Narratif
* **Objectif Produit** : Valider l'assemblage sans rupture d'un document DOCX/PDF officiel à partir d'un JSON *Meeting Record*.
* **Critères mesurés** :
  1. Injection exacte et non altérée des champs déterministes (tableaux de présence, quorum, votes).
  2. Insertion des sections narratives assistées par IA.
  3. Évaluation du rendu visuel et respect de la charte graphique sans intervention manuelle post-génération.

### POC-3 : Extraction Structurée & Comportement Face à l'Ambiguïté
* **Objectif Produit** : Évaluer la fidélité de l'extraction assistée par IA sur des enregistrements de réunions réelles.
* **Critères mesurés** :
  1. Taux de décisions et actions correctement identifiées.
  2. Taux de faux positifs (décisions inventées ou inférées sans accord explicite).
  3. Taux de couverture de la provenance (chaque action est-elle correctement reliée à son extrait source ?).
  4. Capacité du système à s'abstenir ou à marquer une incertitude lorsque le débat n'aboutit pas à une conclusion claire.

---

## 14. Principaux Risques Résiduels & Atténuation

1. **Risque de Charge Cognitive pour le Secrétaire** : Risque que la console d'assistance détourne l'attention de la séance.
   * *Atténuation* : Principe cardinal garanti — le mode *Passive* fonctionne de bout en bout sans aucune interaction requise en séance.
2. **Risque de Dérive Fonctionnelle vers la Gestion de Projet** : Risque de vouloir traiter l'exécution fine des tâches dans Reunitool.
   * *Atténuation* : Verrouillage strict du registre aux engagements de séance (responsable, échéance, statut simple), délégation de l'exécution détaillée aux outils spécialisés.
3. **Risque d'Instabilité sur les Écosystèmes Mobiles Hétérogènes** : Risque de disparités de gestion d'énergie selon les constructeurs Android.
   * *Atténuation* : Validation ciblée sur les versions majeures d'OS via le POC-1 avant déploiement général.

---

## 15. Recommandations d'Ajustement du Product Brief

1. **Intégration formelle des deux arbitrages PO** :
   * Capture visio MVP cantonnée à l'import de fichiers / transcripts et à la capture locale, sans bots natifs.
   * Registre d'actions borné aux engagements de séance avec boucle N $\rightarrow$ N+1, sans modules de gestion de projet avancés.
2. **Harmonisation de la conformité statutaire** :
   * Remplacement de toute mention de "conformité garantie" par le concept de **Rule Packs** d'assistance à la gouvernance.
3. **Régularisation terminologique** :
   * Utilisation systématique de termes qualifiés (*document officiel*, *document auditable*, *document validé*).

---

## 16. Verdict sur la Préparation au PRD

**Avis BMAD** : **READY (FEU VERT)** pour l'engagement du PRD ([`bmad-prd`](file:///home/carlos-simpore/StudioProjects/reunitool/.agents/skills/bmad-prd/SKILL.md)).

Les arbitrages stratégiques sont arrêtés, les formulations juridiques et concurrentielles sont assainies, et les limites du périmètre MVP sont solidement bornées.
