---
title: "Product Brief: Reunitool"
status: draft
created: 2026-09-28
updated: 2026-09-28
author: Mary (Business Analyst) & Product Team
---

# Product Brief: Reunitool

## 1. Executive Summary

Reunitool est une plateforme unifiée de gouvernance et de gestion opérationnelle des réunions (physiques, virtuelles et hybrides). Contrairement aux outils traditionnels de transcription automatique ou aux assistants IA génériques qui se contentent de résumer du texte brut souvent halluciné, Reunitool formalise le cycle de vie complet de la réunion en une structure vérifiable : le **Meeting Record**.

Reunitool adresse le gouffre existant entre la tenue d'une réunion, la production de documents légitimes/opposables (procès-verbaux, relevés de décisions, plans d'actions) et le suivi rigoureux de leur exécution. En s'appuyant sur un principe d'intégrité strict — **DETECTED BY AI ≠ CONFIRMED BY HUMAN ≠ OFFICIAL / APPROVED** —, le produit outille les secrétaires de séance, présidents et comités de direction pour préparer, capturer en environnement réel (y compris offline), certifier les décisions avec traçabilité probante, et assurer le suivi des actions d'une session à l'autre.

Reunitool ne remplace pas Zoom, Teams ou Google Meet, mais s'établit comme le système d'enregistrement, de mémoire institutionnelle et de pilotage d'actions de l'organisation.

---

## 2. Le Problème & La Réalité Terrain

### 2.1 Le Gouffre Opérationnel des Réunions
Aujourd'hui, les organisations souffrent de dysfonctionnements récurrents :
1. **Lenteur et charge mentale de restitution** : Rédiger un compte rendu fidèle ou un PV formel prend des heures voire des jours aux secrétaires de séance, retardant la diffusion des décisions.
2. **La "mort" des décisions dans les PV statiques** : Une fois le PDF archivé ou envoyé par email, les actions sont oubliées. La réunion suivante commence sans visibilité sur l'état d'avancement des engagements passés.
3. **Le piège des résumés IA "boîte noire"** : Les solutions actuelles (bots de réunion, LLM naïfs) hallucinent, gomment les nuances juridiques/stratégiques, ou attribuent faussement des propos. En contexte officiel (CODIR, CA, comités de pilotage), une approximation est inacceptable.
4. **La fiction de la réunion idéale** : Les outils existants supposent une connexion haut débit parfaite et un audio de studio avec diarisation magique. Sur le terrain (notamment dans les contextes émergents ou les salles de réunion réelles), les débits sont instables, plusieurs personnes parlent en même temps (*overlapping speech*), et un micro central ne sait pas identifier qui parle.

### 2.2 Coût du Statu Quo
- Perte de mémoire institutionnelle et contestations a posteriori ("ce n'est pas ce que j'ai dit / décidé").
- Dilution de la responsabilité et retards chroniques sur les projets faute de suivi proactif des actions.
- Risque légal et de gouvernance sur les instances statutaires (manque de traçabilité et de quorum formel).

---

## 3. La Solution Reunitool

Reunitool propose un workflow de bout en bout en 9 étapes :
$$\text{Plan} \rightarrow \text{Meet} \rightarrow \text{Capture} \rightarrow \text{Structure} \rightarrow \text{Validate} \rightarrow \text{Document} \rightarrow \text{Execute} \rightarrow \text{Remember} \rightarrow \text{Prepare Next}$$

### 3.1 Cœur de Solution : Le *Meeting Record*
La réunion n'est plus un fichier audio ou une transcription texte, mais un objet métier riche et auditable :
- **Métadonnées & Rôles** : Instance, ordre du jour, participants, présences, droits configurables (Président, Secrétaire, Membre, Invité).
- **Session & Capture** : Flux audio résilients (support offline local d'abord sur mobile), marqueurs temporels, notes humaines en direct.
- **Registre des Débats & Interventions** : Gestion réaliste des locuteurs (`CONFIRMED`, `INFERRED`, `SPEAKER_UNKNOWN`, `OVERLAPPING_SPEECH`).
- **Noyau Décisionnel** : Décisions, résolutions, votes, et actions reliés à leurs preuves (timestamp, source, extrait de débat).
- **Moteur Documentaire Matriciel** : Génération de documents multi-formats (PV, relevé de décisions, synthèse exécutif) selon 4 dimensions (Présentation, Structure, Data Mapping, Règles de génération).

---

## 4. Dénonciation du Statu Quo & Différenciateurs Clés

| Dimension | Solutions Existantes (Otter, Fireflies, Teams Copilot, etc.) | Reunitool |
| :--- | :--- | :--- |
| **Philosophie de Vérité** | Fait confiance aveuglément à l'IA générative (résumé = vérité). | **Trinité stricte** : Détecté par IA $\neq$ Confirmé par Humain $\neq$ Officiel / Approuvé. |
| **Preuve & Auditabilité** | Texte non sourcé ou liens vagues. | **Traçabilité probante** : Chaque décision/action pointe vers sa source (audio, note, intervenant). |
| **Après la Réunion** | Document PDF statique envoyé par email ; fin de l'utilité de l'outil. | **Boucle d'exécution active** : Les actions vivent, se mettent à jour et alimentent automatiquement la réunion suivante. |
| **Réalité Terrain** | Cloud-only, sensible aux coupures, diarisation purement acoustique. | **Offline-capable** sur mobile, attribution manuelle/assistée, tolérance aux bruits réels. |
| **Gouvernance & Métier** | Note de réunion informelle / conversationnelle. | **Conformité & Formalisme** : Types de réunions (CODIR, CA, Comités techniques), respect des ordres du jour et validation officielle. |

---

## 5. Personas & Utilisateurs Cibles

### 5.1 Persona Primaire : L'Organisateur / Secrétaire de Séance ("Le Garant du Registre")
- **Profil** : Assistant(e) de direction, secrétaire général(e), PMO, chef de cabinet.
- **Douleur** : Passe 4 à 8h à réécouter des bandes, déchiffrer des notes manuscrites, rédiger le PV et courir après les validations.
- **Succès** : Termine le PV consolidé et validé 30 minutes après la fin de la séance, sans risque d'erreur d'attribution.

### 5.2 Persona Secondaire : L'Autorité Décisionnelle / Président de Séance ("Le Décideur")
- **Profil** : Directeur Général, Président de Conseil, Directeur de Département, Chef de Projet.
- **Douleur** : Ne veut pas lire 20 pages de transcription ; veut s'assurer que les décisions sont arrêtées, que les arbitrages sont gravés dans le marbre et que les engagements sont tenus.
- **Succès** : Relecture rapide du relevé de décisions, signature/approbation officielle, tableau de bord des actions en retard.

### 5.3 Persona Tertiaire : Le Participant / Porteur d'Actions
- **Profil** : Cadre, responsable d'équipe, intervenant.
- **Douleur** : Reçoit des emails flous, oublie ses actions, perd le fil entre deux séances mensuelles.
- **Succès** : Notification claire de ses actions assignées avec échéance et contexte direct de l'échange.

---

## 6. Périmètre Produit & Découpage

### 6.1 Cœur de Valeur (Must-Have V1 / MVP)
1. **Préparation Structurée** : Création de réunion, type de séance, ordre du jour, liste de participants, assignation Président / Secrétaire.
2. **Meeting Control & Capture Mobile/Web** :
   - Enregistrement audio local résilient (fail-safe offline sur mobile, synchronisation dès retour réseau).
   - Console de séance (marquage en direct : point d'ordre du jour actif, note humaine, signalement de décision/action).
   - Gestion des intervenants robuste (sélection de l'orateur, support explicite de `SPEAKER_UNKNOWN` et `OVERLAPPING_SPEECH`).
3. **Pipeline d'Ingestion & Transcriptions/Suggestions IA** :
   - Ingestion audio sécurisée, transcription horodatée.
   - Extraction assistée par IA de propositions de décisions et d'actions (avec statut `DRAFT_AI`).
4. **Validation Humaine & Traçabilité (Truth Tiering)** :
   - Interface de revue du secrétaire : conversion explicite `DRAFT_AI` $\rightarrow$ `CONFIRMED_HUMAN`.
   - Lien de preuve (citation, timestamp audio, note).
5. **Génération Documentaire Structurée** :
   - Au minimum 2 templates configurables : Relevé de Décisions (synthétique) et Compte Rendu / PV standard (détaillé).
   - Workflow d'approbation : `REVIEWED` $\rightarrow$ `OFFICIAL / APPROVED` avec export PDF/DOCX propre.
6. **Registre d'Actions Vivant & Pont inter-séances** :
   - Statut des actions (`OPEN`, `IN_PROGRESS`, `DONE`, `BLOCKED`, `CANCELLED`).
   - Importation automatique des actions pendantes de la séance précédente dans la nouvelle réunion.

### 6.2 Post-MVP (V1.5 - V2)
- Gestion avancée des microphones distribués (swarm de smartphones utilisés comme micros de table).
- Module Conférences & Panels (Q&A public, modération et regroupement de questions).
- Diarisation vocale biométrique multi-locuteurs avancée.
- Recherche transversale avancée dans la mémoire organisationnelle ("Qu'avons-nous arbitré sur le projet X ?").
- Signatures électroniques certifiées et paraphes juridiques avancés.
- Connecteurs automatiques bots Zoom/Teams/Meet sans passage par le navigateur/mobile.

### 6.3 Hors Périmètre (Out of Scope)
- Devenir un outil de visioconférence propriétaire concurrent de Teams/Zoom.
- Devenir un ERP complet ou un gestionnaire de tickets généraliste (type Jira / Asana / ClickUp complet).
- Remplacement des systèmes de GED d'entreprise (Alfresco, SharePoint) : intégration plutôt que réinvention.

---

## 7. Critères de Succès & Métriques

1. **Efficacité Opérationnelle** : Réduction de plus de 70% du temps nécessaire à la production et diffusion du PV officiel après clôture de séance.
2. **Taux de Fiabilité des Décisions** : 100% des décisions officielles rattachées à un élément probant vérifiable (zéro décision orpheline non sourcée).
3. **Résilience Réseau** : Zéro perte d'enregistrement audio lors de sessions coupées ou hors-ligne.
4. **Suivi d'Exécution** : Plus de 80% des actions issues d'une réunion révisées ou clôturées avant ou pendant la réunion suivante.

---

## 8. Vision à Long Terme (2-3 Ans)

Faire de Reunitool le **Système d'Exploitation de la Gouvernance Institutionnelle et d'Entreprise**. Toute organisation pourra reconstituer l'historique complet de ses choix stratégiques, auditer la chaîne de responsabilité de n'importe quel projet et automatiser la continuité opérationnelle entre comités successifs.
