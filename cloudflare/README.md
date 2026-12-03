# i24h — infrastructure Cloudflare

Le backend cible utilise exclusivement les services Cloudflare pour les données et le média applicatif.

## Ressources de production préparées

- D1 : `i24h-db` (juridiction UE, réplication de lecture automatique)
- R2 : `i24h-media`
- Worker existant `i24h` : ancien service de jetons LiveKit/Supabase, à remplacer après validation du nouveau backend.
- Worker cible : `i24h-api` (à déployer après ajout des secrets et bindings).

## Déploiement

Créer les bindings Worker :
- `DB` → D1 `i24h-db`
- `MEDIA` → bucket R2 `i24h-media`

Ajouter le secret `JWT_SECRET` (généré aléatoirement, jamais commité).
Appliquer `migrations/0001_initial.sql` à la base D1 avant le déploiement.

## Routes initiales

- `GET /api/health`
- `POST /api/auth/register`
- `POST /api/auth/login`
- `GET /api/auth/me`
- `POST /api/auth/logout`
- `GET|POST /api/programs`
- `GET /api/replays`
- `GET|POST /api/intentions`
- `PATCH /api/intentions/:id` (admin/animateur)
- `GET /api/admin/users` (admin)
- `PATCH /api/admin/users/role` (admin)
- `GET /api/admin/donations` (admin)

Les paiements doivent être confirmés par webhook signé du prestataire de paiement. Les notifications push mobiles continuent de passer par les passerelles natives FCM/APNs. Les clés de ces prestataires restent dans des secrets Worker.

## Directs et réunions

- Cloudflare Stream Live Inputs : diffusion un-vers-plusieurs et enregistrement automatique.
- Cloudflare RealtimeKit : réunions audio/vidéo interactives et participants avec rôles.
- Les identifiants et jetons temporaires sont générés côté Worker, jamais dans l'application mobile.

Les ressources Stream et RealtimeKit ne sont pas encore provisionnées ; leur activation est une étape distincte à valider avec les tarifs d'usage.
