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
| API et workers | `apps/api/` | Coquille locale Fastify/worker, sans endpoints métier | `npm run api:dev` / `npm run worker:dev` |
| Web workstation | `apps/web/` | Pas encore bootstrappée | Story 1.13 ; aucune commande de démarrage disponible |
| Mobile | `apps/mobile/` | Coquille Flutter existante | `cd apps/mobile && fvm flutter run` (Flutter 3.47.5 via `.fvmrc`) |

Les contrats TypeScript installables vivent dans `packages/contracts/`. Ils ne constituent pas une quatrième application.

## Contribuer

- Politique de versions et commandes : [`TOOLCHAIN.md`](TOOLCHAIN.md).
- Installer depuis le lockfile : `npm ci`.
- Vérifier pins et points d'entrée : `npm run verify:workspace`.
- Valider l'inventaire d'exemple : `npm run check:env -- --sample`.
- Vérifier les contrats, API et workspace : `npm test`.
- Démarrer les services locaux : copier `.env.example` vers `.env`, renseigner les valeurs locales, puis `npm run services:up`.
- Démarrer l'API/worker et lancer la répétition de migration : voir [`apps/api/README.md`](apps/api/README.md).

L'API/worker et PostgreSQL, Redis, MinIO sont des services de développement locaux uniquement; aucun identifiant fourni n'est une valeur de production. n8n reste une intégration périphérique facultative et n'est pas requis au démarrage du cœur.

Les documents de conception et de décision BMAD sont conservés sous [`_bmad-output/`](_bmad-output/).

- [Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/brief.md)
- [Addendum du Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/addendum.md)
- [Journal des décisions du Product Brief](_bmad-output/planning-artifacts/briefs/brief-reunitool-2026-09-28/.memlog.md)
