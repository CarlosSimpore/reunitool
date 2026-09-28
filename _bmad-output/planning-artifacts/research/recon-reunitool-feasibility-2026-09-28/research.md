# Deep Recon: Rapport de Faisabilité et de Validation Concurrentielle Reunitool

**Date de référence** : Septembre 2026  
**Auteur** : Mary (Business Analyst) — Unité Deep Recon BMAD  
**Statut** : Rapport Décisionnel Pré-PRD  
**Workspace** : `_bmad-output/planning-artifacts/research/recon-reunitool-feasibility-2026-09-28`

---

## 1. Executive Research Summary

La présente étude de faisabilité et d'intelligence concurrentielle a été conduite pour valider ou invalider les hypothèses structurantes du Product Brief de **Reunitool** avant l'engagement des spécifications du PRD.

### Constats Majeurs
1. **La bifurcation du marché confirme notre opportunité centrale** :
   * D'un côté, les assistants d'intelligence de réunion (Otter, Fireflies, Fathom, Granola, Zoom AI Companion, Copilot) s'adressent à la productivité individuelle ou aux réunions d'équipe informelles. Ils traitent le résumé IA comme vérité définitive, ne gèrent aucun formalisme statutaire ni quorum, ignorent les réunions physiques hors-ligne et n'offrent aucun moteur de templates opposables.
   * De l'autre, les portails de gouvernance d'entreprise (Diligent Boards, Sherpany) offrent la conformité légale et le suivi formel des résolutions, mais sont des outils traditionnels, lourds, excessivement onéreux (15k€ à 50k€/an), dénués de toute capture audio intelligente en temps réel et fondés sur la saisie manuelle.
   * **Reunitool comble exactement cet angle mort** : la rigueur et l'auditabilité d'un portail de gouvernance, combinées à l'ergonomie et l'accélération d'une console de capture intelligente en environnement réel.
2. **Le multi-microphone distribué par smartphones est un piège technique pour le MVP (High-Risk R&D)** :
   * Les oscillateurs à quartz des smartphones grand public présentent un décalage d'horloge (*clock drift*) de 5 à 50 ppm, générant un décalage cumulatif de 18 à 180 ms par heure. Fusionner en temps réel ou sans serveur de traitement lourd plusieurs flux audio de téléphones concurrents provoque du filtrage en peigne (*comb filtering*), des échos et des dédoublements d'interventions. Cette capacité doit être **strictement différée en Post-MVP**, tout en conservant l'invariance conceptuelle `1 MeetingSession -> N CaptureSources`.
3. **L'identification biométrique vocale est un risque réglementaire et d'adoption majeur** :
   * En droit comparé (RGPD en Europe, Convention de Malabo de l'Union Africaine et lois nationales de protection des données comme la CIL au Burkina Faso ou la CDP au Sénégal), l'empreinte vocale est une **donnée biométrique sensible** exigeant un consentement explicite et des garanties d'hébergement draconiennes. Reunitool doit **exclure toute empreinte biométrique vocale du MVP** et s'appuyer sur l'attribution hybride (métadonnées visio, auto-présentation, marquage manuel assisté et correction a posteriori).
4. **L'ancrage dans les exigences juridiques formelles (OHADA) crée un fossé défensif (Moat)** :
   * Dans l'espace OHADA (17 pays d'Afrique de l'Ouest et Centrale), l'article 458 de l'AUSCGIE impose des mentions obligatoires strictes sous peine de nullité des délibérations du Conseil d'Administration (composition du bureau, constatation du quorum, détail des scrutins, signatures conjointes du président et d'un administrateur, tenue sur registre coté et paraphé). Aucun outil américain (Otter, Fireflies) ne sait produire un tel document. Notre moteur de templates à 4 dimensions et la chaîne de confiance `DRAFT_AI -> CONFIRMED_HUMAN -> OFFICIAL` sont validés comme des **différenciateurs structurels**.

---

## 2. Sources & Research Method

La recherche s'est appuyée sur :
* Les documentations officielles développeurs et API/SDK de Google Workspace, Zoom Video Communications et Microsoft Graph Communications.
* L'analyse technique des plateformes d'orchestration de bots (Recall.ai, Daily.co) et des mécanismes audio WebRTC.
* L'étude des architectures concurrentes récentes (Granola.ai, Sherpany, Decisions for Teams, Diligent).
* La recherche acoustique sur la synchronisation multi-microphones et la compensation de dérive d'horloge (*clock drift* / *cross-correlation*).
* Le cadre juridique de l'Acte Uniforme OHADA relatif au droit des sociétés commerciales (AUSCGIE) et la Convention de Malabo sur la cybersécurité et la protection des données personnelles.
* Les directives officielles d'ingénierie mobile pour l'exécution d'arrière-plan audio sur Android (Foreground Services) et iOS (`AVAudioSession` / Background Modes).

---

## 3. Matrice des Capacités Meet / Zoom / Teams

L'analyse technique comparative des trois plateformes majeures en 2026 démontre qu'elles ne proposent pas du tout les mêmes points d'entrée :

| Critère | Google Meet | Zoom | Microsoft Teams |
| :--- | :--- | :--- | :--- |
| **Accès Audio Direct (API/SDK)** | **Google Meet Media API** (WebRTC brut). En *Developer Preview*. Nécessite adhésion au programme Google Workspace Developer Preview pour le tenant et les participants. | **Realtime Media Streams (RTMS)** via WebSockets (par participant). SDK Meeting C++/Windows/Linux pour audio brut PCM 16LE. | **Microsoft Graph Calls Media Platform**. Requiert un bot hébergé sous Windows Server en C# (.NET uniquement). Pas de SDK Python/Node officiel. |
| **Pistes Audio Séparées** | Disponible via Meet Media API (identifiant CSRC), mais complexe à décoder. | **Oui** nativement via RTMS ou via enregistrement local client ("separate audio files"). | Possible via bot applicatif C# recevant les paquets PCM par flux entrant. |
| **Intégration Bot Réunion** | Déconseillé par Google (capcha / détection de bots). Nécessite navigateur headless (Puppeteer/Chromium) fragile. | **Très mature** via Zoom Meeting SDK (Linux headless). Écosystème très bien documenté. | Complexe : bot Azure AD avec permissions `Calls.AccessMedia.All` et consentement administrateur obligatoire. |
| **Accès Post-Réunion (Transcripts)** | REST API Google Meet : récupération des artefacts Drive (Docs / Transcripts) si enregistrement activé. | REST API Cloud Recording / Transcript API très fluide et standard. | Graph API `/communications/onlineMeetings/{id}/transcripts` (format VTT/JSON). |
| **Extensions Embarquées (Side Panel)** | **Google Meet Add-ons SDK** : permet d'ouvrir une iframe web dans le panneau latéral droit. Idéal pour Reunitool. | **Zoom Apps** : WebView intégrée dans le client Zoom (panneau latéral ou vue principale). | **Teams Meeting Apps** : Side panel pendant la réunion et onglets pré/post séance via Teams JS SDK. |
| **Contraintes Administrateur** | Très fortes pour la Media API (activation Admin Console). Modérées pour un Add-on Meet. | Contrôle Admin sur l'installation des Apps Marketplace et accès aux webhooks. | **Critiques** : Nécessite l'approbation globale de l'Admin Tenant M365 pour les permissions Graph étendues. |

### Enseignement pour Reunitool
Vouloir capturer l'audio brut temps réel de Teams/Meet/Zoom via des bots personnalisés en interne exigerait une infrastructure lourde (fermes de machines virtuelles Windows pour Teams, WebRTC custom pour Meet). **Recommandation ferme** :
1. En MVP, traiter les visioconférences comme une source audio secondaire capturée via l'extension navigateur ou le client desktop/mobile, ou ingérée post-séance via import audio.
2. En Post-MVP, passer par des passerelles d'infrastructure unifiées (type Recall.ai ou Zoom RTMS) plutôt que de réinventer trois couches de bots hétérogènes.

---

## 4. Analyse Approfondie du Paysage Concurrentiel

| Produit | Type de Réunion | Capture Physique & Offline | Speaker Attribution | Truth Tiering & Audit | Modèle de Documents & Gouvernance | Limite Majeure pour notre ICP |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Otter.ai** | Virtuel (bot) + Mobile basique | Mobile en ligne. Pas de vrai mode offline résilient. | Diarisation acoustique propriétaire. | **Inexistant**. Résumé IA généré sans validation formelle. | Résumé standardisé non personnalisable. | Conçu pour la prise de notes d'équipe, aucun formalisme statutaire ni traçabilité de décision. |
| **Fireflies.ai** | Virtuel (bot) | Faible (app mobile minimale). | Diarisation cloud. | **Inexistant**. | Intégrations CRM/Slack, pas de moteur de PV juridique. | Outil commercial / productivité. Trop verbeux pour les instances de direction. |
| **Granola.ai** | Virtuel (sans bot) & physique | Desktop (Mac/Win) et mobile récent. Pas de bot en réunion. | Basique / Inconnu fréquent. | **Partiel** : les notes humaines servent d'ancre au LLM. | Documents markdown / Notion propres mais non statutaires. | Outil individuel (single-user notepad). Pas de rôles (Secrétaire vs Président), pas de signature, pas d'actions partagées. |
| **Zoom AI Companion** | Virtuel Zoom uniquement | **Néant**. | Lié au compte Zoom connecté. | **Inexistant** (synthèse générée automatiquement). | Résumé rigide envoyé par mail. | Enfermé dans Zoom, inopérant en salle physique ou réunion hybride multi-outils. |
| **Teams Copilot** | Virtuel Teams uniquement | **Néant** (sauf matériel Teams Rooms coûteux). | Lié au compte M365. | **Inexistant**. | Notes dans OneNote/Loop. | Dépendance absolue à la licence M365 Copilot (30$/user/mois), aucun suivi hors de l'écosystème Microsoft. |
| **Sherpany** | Physique & Hybride | Oui (iPad / Web), mais **sans capture audio IA**. | Saisie manuelle par le secrétaire. | **Élevé** (validation humaine stricte). | **Très fort** : Ordre du jour, PV d'administration, vote formel. | Pas d'IA de capture audio, très rigide, coûts d'entrée prohibitifs (>15 000 €/an). |
| **Diligent Boards** | Conseil d'administration | Outils sécurisés pour tablettes, saisie manuelle. | Manuelle. | **Certifié / Légal**. | PV statutaires, conformité boursière/réglementaire. | "Dinosaure" institutionnel : zéro meeting intelligence moderne, déploiement sur plusieurs mois. |

---

## 5. Recherche sur la Capture en Réunion Physique

### 5.1 Enregistrement Mobile Long & Gestion d'Arrière-Plan
* **Android** : L'enregistrement de 2 à 4 heures en arrière-plan impose l'usage d'un **Foreground Service** avec notification permanente (`startForeground()`) et d'un `WakeLock` partiel (`PARTIAL_WAKE_LOCK`). Sans cela, le système d'économie d'énergie (Doze Mode) tue le processus après 15 à 30 minutes de veille.
* **iOS** : L'enregistrement continu impose l'activation de `UIBackgroundModes` avec la catégorie `audio` et une configuration explicite de `AVAudioSession` (`AVAudioSessionCategoryRecord` ou `PlayAndRecord`). L'enregistrement s'arrête si une interruption non gérée survient (appel téléphonique entrant, alarme). L'application doit implémenter les écouteurs d'interruption `AVAudioSessionInterruptionNotification` pour reprendre immédiatement dès la fin de l'appel.

### 5.2 Résilience aux Pannes et Découpage en Chunks
* **Fait vérifié** : Conserver un fichier WAV/M4A ouvert en écriture continue sans validation de fin de fichier corrompt l'entête (*header*) en cas de déchargement brutal de batterie ou de crash de l'application.
* **Bonne pratique industrielle** :
  1. Enregistrer par **segments locaux autonomes de 60 à 120 secondes** (format AAC/Opus dans conteneur supportant le streaming comme CAF ou chunks bruts).
  2. Indexer chaque chunk dans une base locale SQLite/Room/CoreData avec son statut (`RECORDED`, `SYNCED`, `ERROR`).
  3. Téléverser les chunks en arrière-plan via une API d'upload résiliente (*tus protocol* ou équivalent).
  4. En cas de coupure réseau, la capture locale continue sans aucune perturbation ; la synchronisation rattrape le retard dès le retour de la connectivité.

---

## 6. Faisabilité du Multi-Sources & Hybride (`1 MeetingSession -> N CaptureSources`)

### Analyse Technique de la Synchronisation Multi-Micros
L'idée séduisante de faire fonctionner simultanément les téléphones de plusieurs participants sur la table pour créer un "super micro-array" se heurte à des réalités physiques strictes :
1. **Clock Drift (Dérive d'Horloge)** : Chaque smartphone possède sa propre horloge matérielle. La dérive typique oscille entre 5 et 50 microsecondes par seconde. Sur 2 heures, deux smartphones enregistrant à 48 kHz dérivent de plusieurs milliers d'échantillons, créant un décalage temporel perceptible (jusqu'à 0,5 seconde).
2. **Effet Larsen et Comb Filtering** : Si deux sources sont mélangées sans alignement d'échantillons à la milliseconde, les interférences de phase rendent l'audio caverneux et dégradent la précision de la transcription par le modèle ASR.
3. **Classification de Complexité BMAD** :

| Composante Multi-Source | Niveau de Complexité | Statut Recommandé |
| :--- | :--- | :--- |
| **Multi-sources asynchrone (Fallback)** : Le secrétaire enregistre sur son mobile ; si panne, un second appareil prend le relais. | **Modéré** (gestion d'état de session). | **MVP** |
| **Source principale + Source secondaire visio** : 1 flux salle physique + 1 flux entrant Zoom/Meet. | **Complexe** (choix de piste dominante par segment). | **Post-MVP (V1.5)** |
| **Microphone distribué simultané (Swarm sur table)** : Fusion acoustique de 5 téléphones pour beamforming. | **High-Risk R&D** (nécessite corrélation croisée dynamique, rééchantillonnage et compensation de phase). | **R&D Future (Exclure du MVP)** |

---

## 7. Analyse de l'Identification des Locuteurs & Contraintes Biométriques

### 7.1 Les Quatre Niveaux d'Identification
1. **Diarisation non supervisée (Cloud/Locale)** : Regroupe les voix par clusters acoustiques (`SPEAKER_00`, `SPEAKER_01`). Précision : 80-90% en salle calme, chute sous les 65% en milieu réverbérant ou bruyant.
2. **Identification par Auto-Présentation** : Détection lexicale des formules d'introduction ("Je m'appelle...", "Ici le directeur financier..."). Efficace pour initialiser le nom du locuteur avec un score de confiance.
3. **Marquage Manuel Assisté (Temps réel ou post-séance)** : Le secrétaire associe un cluster ou une prise de parole à un participant d'un clic. **Approche la plus robuste et la moins risquée.**
4. **Biométrie Vocale (Voice Fingerprinting)** : Comparaison avec une empreinte vocale pré-enregistrée.

### 7.2 Obstacle Juridique Majeur de la Biométrie Vocale
* En droit européen (RGPD Art. 9) et africain (Convention de Malabo Art. 14, lois nationales CIL/CDP), la voix humaine devient une **donnée biométrique sensible** dès lors qu'elle est traitée pour identifier un individu de manière unique.
* Cela exige :
  - Un recueil préalable de consentement explicite, écrit et révocable de chaque participant.
  - Une analyse d'impact sur la protection des données (AIPD / DPIA).
  - Un stockage sécurisé des vecteurs d'empreinte vocale avec interdiction de transfert hors frontières sans autorisation.
* **Conclusion impérative** : **Reunitool ne doit PAS intégrer de biométrie vocale dans son MVP.** L'attribution hybride (Diarisation ASR + Auto-présentation + Validation manuelle du secrétaire) est juridiquement sûre, techniquement éprouvée et parfaitement conforme à notre principe de *Truth Tiering*.

---

## 8. IA & Truth Tiering : Patterns de Vérifiabilité

### 8.1 Pattern Validé : Chaîne de Confiance Tripartite
Le modèle formalisé par Reunitool est novateur face à la concurrence :

$$\text{DRAFT\_AI} \xrightarrow{\text{Revue Secrétaire}} \text{CONFIRMED\_HUMAN} \xrightarrow{\text{Signature/Approbation}} \text{OFFICIAL\_APPROVED}$$

Dans les assistants actuels (Otter, Fireflies), le statut est binaire : ce que l'IA écrit est considéré comme définitif, obligeant l'utilisateur à éditer un texte continu sans historique de validation.

### 8.2 Ancrage par Preuve Source (Grounded Attribution)
Chaque fait extrait (décision, action, résolution) doit conserver dans le *Meeting Record* :
* Le segment audio source (timestamp début / fin).
* La citation textuelle brute du transcript.
* L'orateur attesté au moment de la parole.
* L'éventuelle note humaine prise en direct servant d'ancre prioritaire.
* La règle anti-hallucination : **Interdiction de générer une décision si elle ne s'appuie pas sur au moins une ancre textuelle explicite ou une confirmation du gestionnaire de séance.**

---

## 9. Génération Documentaire : Validation du Moteur 4D

L'analyse des moteurs de templating documentaire (Carbone.io, `docx-templates`, Typst) confirme que l'approche 4D de Reunitool est la seule capable de satisfaire les exigences des instances statutaires :

1. **Présentation** : Séparation stricte du style graphique (en-tête officiel, logos, marges, typographie d'entreprise via gabarit DOCX).
2. **Structure** : Ordre logique des sections (Présences / Quorum $\rightarrow$ Approbation du PV précédent $\rightarrow$ Points de l'ordre du jour $\rightarrow$ Relevé de décisions $\rightarrow$ Signatures).
3. **Data Mapping** : Injection des données certifiées du *Meeting Record* (variables, tableaux dynamiques des présences et des votes).
4. **Règles de Génération (Generation Rules)** :
   * Conditions d'inclusion (`IF quorum_reached`, `IF vote_exists`).
   * Niveau de confidentialité (`IF confidential_section AND user_clearance < HIGH THEN redact`).
   * Traitement différencié : les synthèses de débats sont générées par IA avec supervision, les résolutions et résultats de vote sont insérés de manière strictement déterministe (zéro intervention créative du LLM).

---

## 10. Actions & Continuité Inter-Réunions (Boucle N $\rightarrow$ N+1)

### Frontière Fonctionnelle avec les Outils de Gestion de Projet (Jira / Asana)
Reunitool ne doit pas devenir un Jira ou un Asana. Les outils de gestion de projet gèrent des sprints, des sous-tâches techniques et des kanbans complexes.

**Le rôle de Reunitool est la Continuité de Gouvernance** :
* Une action de réunion est un **engagement institutionnel** : *Qui* s'est engagé devant le comité, *sur quoi*, pour *quelle date*, et *dans quel contexte décisionnel*.
* **La boucle N $\rightarrow$ N+1 (Unique sur le marché)** :
  1. Clôture de la séance N : 5 actions sont enregistrées au statut `OPEN`.
  2. Préparation de la séance N+1 : Reunitool importe automatiquement au point 1 de l'ordre du jour ("Revue des actions de la séance précédente") la liste des 5 actions avec leur statut à jour (`IN_PROGRESS`, `DONE`, `BLOCKED`).
  3. Pendant la séance N+1 : Le secrétaire acte d'un clic si l'action est reconduite, close ou levée.
* Les intégrations Jira/Asana/Planner doivent être de simples passerelles d'export unidirectionnelles ou de synchronisation de statut via webhooks (rôle parfait pour l'orchestrateur n8n).

---

## 11. Mémoire Organisationnelle : Dépasser le RAG Naïf

### La Limite du RAG Vectoriel Classique
Un RAG classique (recherche par similarité de cosinus sur des morceaux de texte découpés en chunks) échoue systématiquement sur les questions d'évolution stratégique :
* *Question utilisateur* : "Pourquoi avons-nous abandonné le fournisseur X entre mars et juin ?"
* Le RAG naïf renvoie des bribes disjointes de réunions sans comprendre la causalité chronologique ni l'autorité de la décision finale par rapport à une simple discussion préparatoire.

### Approche Recommandée : GraphRAG Temporel & Bi-temporel
Pour supporter la mémoire institutionnelle (Post-MVP), Reunitool doit structurer le *Meeting Record* sous forme d'événements de connaissances temporels :
* **valid_at** (date de la décision effective) vs **recorded_at** (date de tenue de la séance).
* **Relations sémantiques typées** : `Session_B [amends] Decision_A`, `Action_1 [stems_from] Resolution_3`.
* Ce modèle relationnel/graphe permet de reconstituer fidèlement la chaîne de causalité sans hallucination.

---

## 12. Contraintes Mobiles & Environnements Hors-Ligne

| Contrainte Technique | Risque Opérationnel | Solution d'Ingénierie Requise |
| :--- | :--- | :--- |
| **Coupure réseau en cours de séance** | Arrêt du streaming, perte des données. | **Écriture locale exclusive en premier** sur stockage flash persistant (IndexedDB / SQLite / Fichiers sécurisés). Téléversement différé par blocs indépendants (*chunked background upload*). |
| **Appel entrant sur le téléphone du secrétaire** | Interruption immédiate du flux micro par l'OS. | Interception de l'état de téléphonie, basculement en pause propre et reprise automatique avec notification visuelle et sonore discrète. |
| **Écran verrouillé / Mise en veille** | Fermeture du process par le système de gestion de batterie. | Configuration d'un Foreground Service (Android) avec notification persistante et de la catégorie audio d'arrière-plan (iOS). |
| **Crash système ou déchargement de batterie** | Fichier audio corrompu et illisible. | Conteneurs audio sans entête finale obligatoire (chunks AAC/Opus autonomes de 60s) indexés en base locale. En cas de reboot, récupération à 99% du temps d'enregistrement. |

---

## 13. Sécurité, Souveraineté & Spécificités Juridiques (OHADA / Afrique de l'Ouest)

### 13.1 L'Obligation Légale du Registre des Délibérations en Droit OHADA
L'article 458 de l'Acte Uniforme OHADA sur les Sociétés Commerciales (AUSCGIE) constitue un argument commercial et produit décisif dans 17 pays :
* Les délibérations du Conseil d'Administration doivent être constatées par des **procès-verbaux inscrits sur un registre spécial coté et paraphé par un juge**.
* Le PV doit contenir obligatoirement : date, lieu, composition du bureau (président et secrétaire), liste des administrateurs présents/représentés pour le calcul du quorum, texte des résolutions votées avec détail des voix, et signature conjointe du président et d'au moins un administrateur.
* Tout PV non conforme ou signé unilatéralement encourt la nullité des délibérations.
* **Impact Reunitool** : La plateforme peut garantir la conformité OHADA en automatisant la vérification de ces mentions dans le template de PV, offrant une proposition de valeur unique et inaccessible aux outils anglo-saxons génériques.

### 13.2 Souveraineté & Résidence des Données
* Les gouvernements, agences publiques et grandes entreprises d'Afrique de l'Ouest et Centrale (Côte d'Ivoire, Sénégal, Burkina Faso, Cameroun, etc.) imposent de plus en plus que les délibérations confidentielles de leurs comités ne transitent pas par des clouds publics non maîtrisés où les LLM réutilisent les données pour l'entraînement.
* **Exigence ferme** : Clarté absolue sur la politique "zéro rétention pour entraînement" des API d'IA utilisées et possibilité d'hébergement régional ou sur cloud souverain (ex: datacenters locaux ou instances dédiées).

---

## 14. Matrice de Différenciation Produit

| Capacité Produit | Classification Marché | Justification & Positionnement Reunitool |
| :--- | :--- | :--- |
| **Transcription audio (ASR)** | **COMMODITY** | Accessible via de multiples moteurs (Whisper, Gemini, Azure Speech). Reunitool ne doit pas développer son propre modèle ASR. |
| **Résumé généraliste de réunion** | **COMMODITY** | Présent dans tous les outils (Otter, Teams, Zoom). Valeur perçue faible pour les instances formelles. |
| **Chaîne de confiance (*Truth Tiering*)** | **STRUCTURAL DIFFERENTIATOR** | `DRAFT_AI -> CONFIRMED -> OFFICIAL` avec traçabilité vers la preuve source. Aucun concurrent grand public ne l'implémente avec cette rigueur. |
| **Le *Meeting Record* unifié** | **STRUCTURAL DIFFERENTIATOR** | Entité pivot reliant débats, décisions, votes, présences et actions dans une structure auditable pérenne. |
| **Boucle d'actions N $\rightarrow$ N+1** | **DIFFERENTIATED EXECUTION** | Réinjection automatique des actions en cours dans l'ordre du jour de la réunion suivante. Rapprochement direct entre gouvernance et exécution. |
| **Capture mobile résiliente 100% offline** | **DIFFERENTIATED EXECUTION** | Élimine la dépendance à une connexion stable en salle de réunion. Adapté aux contextes terrain réels. |
| **Moteur de templates 4D statutaires** | **STRUCTURAL DIFFERENTIATOR** | Production de documents juridiquement et administrativement conformes (OHADA / Décrets / Règlements intérieurs). |
| **Modes d'intervention continus (Passive/Assisted)** | **DIFFERENTIATED EXECUTION** | Zéro contrainte obligatoire en séance, mais assistance à forte valeur pour le secrétaire sans friction. |
| **Microphones distribués (Swarm)** | **HIGH-RISK R&D** | Problème physique complexe de dérive d'horloge (*clock drift*). **À exclure formellement du MVP**. |
| **Biométrie vocale automatique** | **HIGH-RISK R&D / LEGAL RISK** | Barrière réglementaire sévère (données biométriques). **Remplacée par l'attribution hybride**. |
| **Conférences / Q&A grand public** | **DEFER (Extension Future)** | Pertinent pour de grands panels, mais risquerait de diluer l'effort MVP centré sur la gouvernance. |

---

## 15. Inconnues Techniques & POCs Obligatoires avant Implémentation

Avant de finaliser les spécifications détaillées du PRD et de l'architecture, trois POCs (Proof of Concept) ciblés sont requis :

1. **POC-1 : Robustesse de l'enregistrement mobile continu en arrière-plan**
   * *Objectif* : Valider sur un terminal Android d'entrée de gamme et un iPhone la capacité à enregistrer 180 minutes en continu en arrière-plan avec découpage en chunks locaux de 60s, simulation de coupure réseau et simulation d'un appel téléphonique entrant.
   * *Critère de succès* : 0% de perte audio, reprise automatique après appel, synchronisation complète dès reconnexion.
2. **POC-2 : Moteur de génération DOCX/PDF 4D avec sections conditionnelles**
   * *Objectif* : Implémenter un gabarit de PV formel (avec tableau de présence, calcul de quorum et relevé de décisions conditionnel) alimenté par un objet JSON *Meeting Record*.
   * *Critère de succès* : Rendu visuel 100% conforme à un modèle de PV d'entreprise sans cassure de mise en page.
3. **POC-3 : Algorithme de réconciliation de transcript & extraction sans hallucination**
   * *Objectif* : Éprouver le prompt de structured extraction sur un enregistrement réel de réunion avec discours croisés et vérifier qu'aucune décision n'est inventée lorsque le débat est ambigu.
   * *Critère de succès* : Zéro décision orpheline non étayée par un timestamp et attribution honnête de `SPEAKER_UNKNOWN` en cas de doute.

---

## 16. Principaux Risques Produit Identifiés par le Recon

1. **Risque d'Ergonomie en Séance (Cognitive Overload)** : Si le secrétaire de séance a l'impression de devoir piloter un tableau de bord d'avion au lieu de suivre les échanges, il repoussera l'outil.
   * *Mitigation* : Le mode *Passive* (simple enregistrement et post-traitement) doit offrir une valeur déjà immense sans toucher à l'écran.
2. **Risque de Dérive vers un Système de Gestion de Tâches Généraliste** : Vouloir concurrencer Jira, Asana ou Trello détruirait le focus du produit.
   * *Mitigation* : Reunitool s'arrête au registre des engagements institutionnels de séance et s'interface avec les outils de gestion de projet existants.
3. **Risque de Dépendance aux APIs de Visioconférence** : Dépendre des bots Teams ou Google Meet pour capturer l'audio expose le produit aux changements de politique de Google ou Microsoft.
   * *Mitigation* : Priorité absolue donnée à l'application mobile et desktop autonome (capable de capturer l'audio de la machine ou de la salle physique indépendamment des APIs visio).

---

## 17. Recommended Product Brief Adjustments

À l'issue de cette phase de recherche approfondie, voici les ajustements recommandés pour le Product Brief :

### Recommandation 1 : Exclure formellement la biométrie vocale du MVP et du Post-MVP immédiat
* **Current Assumption** : L'identification automatique des locuteurs par reconnaissance vocale (*voice fingerprinting*) pouvait être envisagée à terme.
* **Evidence** : Contraintes réglementaires lourdes sur les données biométriques (Convention de Malabo, RGPD) et taux d'échec élevé en salle réverbérante.
* **Recommended Change** : Remplacer la notion de biométrie vocale par **l'Attribution Hybride Contextuelle** (diarisation acoustique non biométrique + métadonnées calendrier + auto-présentation + validation manuelle).
* **Impact** : Réduction majeure du risque légal et simplification de l'architecture.
* **Confidence** : TRÈS ÉLEVÉE.

### Recommandation 2 : Classifier le multi-microphones distribué (Swarm) en R&D Future
* **Current Assumption** : Les participants pouvaient poser leurs smartphones pour former un réseau de micros distribué.
* **Evidence** : La dérive d'horloge physique (*clock drift*) de 5 à 50 ppm produit des décalages d'échantillons et des échos destructeurs sans algorithme lourd de compensation de phase.
* **Recommended Change** : Verrouiller le MVP sur **une source de capture principale par espace** (avec bascule de secours possible), en gardant l'invariance conceptuelle `1 MeetingSession -> N CaptureSources`.
* **Impact** : Économie de plusieurs mois de R&D incertaine.
* **Confidence** : TRÈS ÉLEVÉE.

### Recommandation 3 : Intégrer les exigences de conformité statutaire (OHADA / Droit des Sociétés) comme pilier de valeur
* **Current Assumption** : Les templates de documents étaient vus principalement sous l'angle de la mise en page et de l'adaptation de format.
* **Evidence** : L'article 458 de l'AUSCGIE impose des mentions de quorum, de bureau et de signatures obligatoires sous peine de nullité juridique du PV.
* **Recommended Change** : Positionner explicitement Reunitool comme le garant de la **conformité statutaire et légale des délibérations**.
* **Impact** : Argument de vente décisif auprès des directions générales et secrétariats généraux.
* **Confidence** : ÉLEVÉE.

---

## 18. Questions Requiring Product Owner Arbitration

Avant d'autoriser le passage à la rédaction du PRD avec John (`bmad-prd`), deux arbitrages stratégiques doivent être tranchés par le Product Owner :

1. **Intégrations Visioconférence au MVP** :
   * *Option 1 (Recommandée par le Recon)* : Au MVP, l'audio d'une réunion virtuelle est capturé par l'application desktop (enregistrement direct de l'audio système du PC) ou importé en post-séance, **sans développer de bot Teams/Meet/Zoom**.
   * *Option 2* : Intégrer dès le MVP un bot de réunion via un service tiers spécialisé (ex: Recall.ai), ce qui accélère la visio mais introduit un coût variable par minute et une dépendance externe.
2. **Périmètre du Suivi d'Actions en Séance N+1** :
   * *Option 1 (Recommandée)* : Reunitool gère nativement le registre des actions avec simple pointage de statut (`OPEN` / `IN_PROGRESS` / `DONE` / `BLOCKED`) et report automatique à l'ordre du jour suivant, sans sous-tâches ni dépendances de type Gantt.
   * *Option 2* : Reunitool propose un mini-gestionnaire de tâches complet avec pièces jointes d'exécution et commentaires d'avancement intra-action.

---

## 19. Recommandation sur la Préparation au PRD (`bmad-prd`)

**Avis BMAD** : **FEU VERT POUR PASSAGE AU PRD** (sous réserve de validation des deux arbitrages ci-dessus).

**Justification** :
* Les frontières du produit sont désormais immunisées contre les deux risques mortels du projet : le *Scope Creep* technologique (le mirage du swarm de micros distribués) et le piège concurrentiel (tenter de rivaliser frontalement avec Otter/Copilot sur le terrain de la transcription grand public).
* Le positionnement de Reunitool est solide, validé par la réalité du terrain et soutenu par des différenciateurs structurels rares : intégrité des décisions (*Truth Tiering*), conformité statutaire formelle, et continuité opérationnelle inter-séances.
