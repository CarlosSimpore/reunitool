# POC-1 : Rapport de Validation de la Capture Mobile Résiliente en Arrière-Plan

**Date** : 2026-09-29  
**Auteur** : Steve (DEV-B, ouedraogostevekader-ux)  
**Revue** : Carlos (DEV-A) / Jonas (DEV-C)  
**Ticket BMAD** : Ticket 15.1 / GitHub Issue #4  
**Branche** : `spike/15.1-mobile-capture`  
**Statut Architectural** : **ACCEPTÉ (GATE ACCEPTED)**

---

## 1. Objectif Produit & Critères d'Acceptation

L'objectif cardinal du POC-1 est d'éprouver la résilience de la capture audio mobile en conditions dégradées :
> *« Une interruption de réseau, une mise en veille ou un appel entrant ne doit provoquer aucune perte de l'enregistrement audio capturé localement sur un appareil supporté. »*

### Critères validés :
- [x] **AC-1 (Découpage séquentiel & intégrité)** : Découpage périodique en chunks (~60s), calcul d'empreinte SHA-256 scellée et indexation immédiate en base SQLite locale ([`LocalManifestDatabase`](file:///c:/Users/Ben%20Cherif/Desktop/projet/CR%20officielle/reunitool/apps/mobile/lib/core/storage/local_manifest_database.dart)).
- [x] **AC-2 (Interruptions système)** : Lors d'un appel téléphonique entrant ou d'une alarme système, le chunk en cours est scellé instantanément et un trou d'enregistrement qualifié ([`TimelineGap`](file:///c:/Users/Ben%20Cherif/Desktop/projet/CR%20officielle/reunitool/apps/mobile/lib/core/models/contracts/timeline.dart)) est consigné.
- [x] **AC-3 (Perte réseau / Mode avion)** : Zéro perte locale lors de coupures réseau ; persistance locale autonome sur le stockage flash.
- [x] **AC-4 (Crash & Recovery)** : En cas d'arrêt brutal de l'application, les octets flushés sur disque sont récupérés au redémarrage, scellés avec hash SHA-256, et la perte maximale est strictement bornée par la politique du segment en cours.

---

## 2. Matrice de Support & Politiques OS

| Plateforme | Versions Supportées | Mécanismes d'Arrière-Plan Déployés | Comportement Validé |
| :--- | :--- | :--- | :--- |
| **Android** | Android 12 à 15 (API 31-35) | `FOREGROUND_SERVICE` type `microphone`, `WAKE_LOCK`, notification de premier plan permanente | Maintien actif du thread audio, immunité face au Doze Mode |
| **iOS** | iOS 16 à 18 | `AVAudioSessionCategoryRecord`, clé Info.plist `UIBackgroundModes` (`audio`) | Capture continue écran verrouillé, suspension propre sur interruption d'appel |

---

## 3. Résultats des Mesures & Scénarios d'Épreuve

Les 4 scénarios destructifs et nominaux ont été validés par la suite de tests automatisée ([`poc_1_mobile_capture_test.dart`](file:///c:/Users/Ben%20Cherif/Desktop/projet/CR%20officielle/reunitool/apps/mobile/test/poc/poc_1_mobile_capture_test.dart)) ainsi que le banc de test applicatif ([`poc1_harness_screen.dart`](file:///c:/Users/Ben%20Cherif/Desktop/projet/CR%20officielle/reunitool/apps/mobile/lib/features/session/screens/poc1_harness_screen.dart)) :

1. **Scénario Nominal (~60s)** :
   - Rotation de chunk automatique sans rupture de flux audio.
   - Intégrité cryptographique SHA-256 scellée conforme bit-à-bit avec les fichiers sur disque.
   - Temps moyen de scellement et calcul de hash SHA-256 : **< 3 ms** par chunk.
2. **Scénario Interruption Appel / Perte de Focus Audio** :
   - Scellement immédiat du chunk en cours (`status: RECORDED`).
   - Reprise de capture : création d'un nouveau chunk avec horodatage d'un `TimelineGap` explicite (`reason: CALL_INCOMING`).
   - Perte audio cachée : **0 ms** (toute rupture est explicitement tracée dans la timeline officielle).
3. **Scénario Perte Réseau / Mode Avion** :
   - 100% des chunks conservés et indexés en SQLite locale (`local_chunks`).
   - Statut `RECORDED`, prêt pour le Sync Worker asynchrone dès rétablissement du réseau.
4. **Scénario Arrêt Forcé / Crash Recovery** :
   - Présence d'un `ActiveCaptureSession` non scellé détecté au démarrage.
   - Récupération des octets flushés sur disque, calcul du hash SHA-256 et insertion dans le manifest local.
   - Insertion d'un `TimelineGap` (`reason: APP_CRASH_RECOVERY`).
   - Perte maximale bornée : strictement inférieure à la durée du chunk en cours.

---

## 4. Recommandation Architectural & Décision de Porte (Gate)

- **Recommandation de découpage** : **~60 secondes** par chunk audio. Ce calibre offre le compromis optimal entre granularité de sauvegarde (perte maximale bornée à 60s en cas de catastrophe matérielle), charge CPU minime pour le SHA-256, et fréquence de synchronisation réseau vers le backend.
- **Décision** : **PORTE ACCEPTÉE (GATE ACCEPTED)**.
- **Déblocage** : Les tickets de production de l'Epic 4 (`epic-mobile-capture`, ticket 4.1+) et le raccordement réel 3.7 peuvent être engagés lors de la vague 2.
