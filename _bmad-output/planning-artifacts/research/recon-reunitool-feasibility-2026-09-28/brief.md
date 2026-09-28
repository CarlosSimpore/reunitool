---
title: "Deep Recon Brief: Reunitool Feasibility & Market Validation"
topic: "reunitool-feasibility-recon"
date: "2026-09-28"
status: "in-progress"
author: "Mary (Business Analyst) & Research Director"
---

# Deep Recon Brief: Reunitool Feasibility & Market Validation

## 1. Objectif du Recon
Évaluer la faisabilité technique, la réalité concurrentielle et les contraintes réglementaires/terrain entourant les hypothèses fondamentales du Product Brief de Reunitool avant tout engagement de rédaction du PRD.

## 2. Périmètre d'Investigation (12 Axes Majeurs)
1. **Axe A — Visioconférence (Meet / Zoom / Teams)** : APIs, SDKs, bots, side panels, accès aux flux bruts et restrictions de marketplace.
2. **Axe B — Paysage Concurrentiel Meeting Intelligence** : Otter, Fireflies, Fathom, Zoom AI Companion, Teams Copilot, Google Meet Gemini, tl;dv, Avoma, Read AI, Granola, et portails de gouvernance (Diligent, Sherpany).
3. **Axe C — Réunions Physiques** : Capture mobile longue, résilience offline, micro-arrays, smartphones distribués.
4. **Axe D — Multi-Sources & Hybride** : Faisabilité de `1 MeetingSession -> N CaptureSources`, clock drift, alignement temporel, duplication.
5. **Axe E — Identification des Locuteurs** : Diarisation vs biométrie vocale vs attribution manuelle, contraintes RGPD / Convention de Malabo.
6. **Axe F — Vérité & Traçabilité (Truth Tiering)** : Human-in-the-loop, chaîne de confiance `DRAFT_AI -> CONFIRMED -> OFFICIAL`, lutte contre l'hallucination.
7. **Axe G — Génération Documentaire** : Moteur 4 dimensions (Présentation, Structure, Data Mapping, Règles de génération) sur DOCX / PDF.
8. **Axe H — Actions & Continuité Inter-Séances** : Boucle séance N $\rightarrow$ N+1 vs outils de ticketing (Jira/Asana).
9. **Axe I — Mémoire Organisationnelle** : Graphes de connaissances temporels (GraphRAG) vs vector RAG naïf.
10. **Axe J — Sécurité, Confidentialité & Droit OHADA** : Exigences de tenue de PV statutaires (AUSCGIE Art. 458), souveraineté et chiffrement.
11. **Axe K — Contraintes Mobiles & Offline** : Foreground services Android, Background audio iOS, reprise sur crash, upload chunké.
12. **Axe L — Contextes Émergents & Connectivité Variable** : Dominance Android, coûts data, réunions physiques majoritaires.

## 3. Méthode & Épistémologie
- Distinguer rigoureusement : faits vérifiés, capacités annoncées mais limitées, hypothèses, inconnues et éléments nécessitant un POC.
- Tolérance zéro pour les affirmations gratuites : ancrage dans les documentations officielles développeurs, réglementations juridiques et tests acoustiques réels.
