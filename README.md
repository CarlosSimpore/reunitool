# Reunitool

Plateforme unifiée de gouvernance et de gestion opérationnelle des réunions (physiques, virtuelles et hybrides).

Reunitool structure l'intégralité du cycle de vie d'une réunion :
$$\text{Plan} \rightarrow \text{Meet} \rightarrow \text{Capture} \rightarrow \text{Structure} \rightarrow \text{Validate} \rightarrow \text{Document} \rightarrow \text{Execute} \rightarrow \text{Remember} \rightarrow \text{Prepare Next}$$

## Principe fondateur

Reunitool sépare les niveaux de vérité :
$$\text{DETECTED BY AI} \neq \text{CONFIRMED BY HUMAN} \neq \text{OFFICIAL / APPROVED}$$

Le cœur du système est le **Meeting Record**, qui relie chaque décision et action à sa source probante.

## Surfaces du dépôt

Les surfaces sont indépendantes. Leur présence dans cette carte ne signifie pas qu'un bootstrap existe.

| Surface | Propriétaire | État | Point d'entrée |
| --- | --- | --- | --- |
| API et workers | `apps/api/` | Pas encore bootstrappés | Story 1.11 ; aucune commande de démarrage disponible |
| Web workstation | `apps/web/` | Pas encore bootstrappée | Story 1.13 ; aucune commande de démarrage disponible |
| Mobile | `apps/mobile/` | Coquille Flutter existante | `cd apps/mobile && fvm flutter run` (Flutter 3.47.5 via `.fvmrc`) |

Les contrats TypeScript installables vivent dans `packages/contracts/`. Ils ne constituent pas une quatrième application.

## Contribuer

- Politique de versions et commandes : [`TOOLCHAIN.md`](TOOLCHAIN.md).
- Installer depuis le lockfile : `npm ci`.
- Vérifier pins et points d'entrée : `npm run verify:workspace`.
- Valider l'inventaire d'exemple : `npm run check:env -- --sample`.
- Exécuter les vérifications ciblées : `npm test`.

Ce Story n'installe ni ne démarre API, Web, bases de données, CI ou services locaux. n8n est une intégration périphérique facultative et n'est pas requis par les vérifications du workspace.

Les documents de conception et de décision BMAD sont conservés sous [`_bmad-output/`](_bmad-output/).

- [Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/brief.md)
- [Addendum du Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/addendum.md)
- [Journal des décisions du Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/.memlog.md)
