# I24H — infrastructure Cloudflare

Le backend cible de l'application I24H utilise Cloudflare Workers, D1 et R2. Le code mobile Flutter communique avec l'API Worker ; aucun SDK Supabase n'est requis dans l'application.

## Ressources Cloudflare créées

- D1 : `i24h-db`
- R2 : `i24h-media`
- Worker API : `i24h-api`
- URL API : `https://i24h-api.ccds22431.workers.dev`
- Binding D1 : `DB`
- Binding R2 : `MEDIA`
- Secret Worker : `JWT_SECRET` (conservé dans les secrets Cloudflare, jamais dans Git)

Le Worker `i24h` historique est distinct du nouveau Worker `i24h-api`. Ne pas le supprimer avant d'avoir vérifié qu'aucun ancien client ne l'utilise encore.

## Schéma D1

La migration `migrations/0001_initial.sql` crée les tables :
- `users`, `revoked_tokens` et `audit_logs`
- `programs` et `replays`
- `intentions`
- `donations`
- `live_sessions` et `notifications`

## Routes API actuellement implémentées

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

Les routes protégées nécessitent un jeton Bearer. Les mots de passe sont dérivés avec PBKDF2 côté Worker ; les jetons d'accès expirent après sept jours et la déconnexion révoque le jeton courant.

## Interfaces Flutter raccordées à l'API

- Inscription, connexion, session et déconnexion
- Tableau de bord administrateur : statistiques calculées à partir des comptes, programmes et dons
- Utilisateurs : liste D1 et changement de rôle
- Animateurs : liste des comptes avec le rôle `animateur`
- Planning administrateur : lecture et création des programmes D1
- Dons administrateur : lecture des enregistrements D1
- Replays administrateur et animateur : lecture des replays publiés
- Espace membre : profil, programmes, replays et dépôt d'intentions

Les interfaces qui affichent encore des préférences locales, des paramètres de notification ou des informations de studio ne doivent pas être considérées comme des fonctionnalités serveur terminées.

## Fonctionnalités qui restent à activer

- **Radio en direct et enregistrements :** Cloudflare Stream Live Inputs et lecture HLS. Les ressources Stream ne sont pas provisionnées ; vérifier les tarifs et activer le service avant toute diffusion.
- **Paiements :** choisir et configurer un prestataire, ajouter ses secrets côté Worker et valider les paiements par webhook signé. Aucune contribution ne doit être affichée comme payée sans confirmation du prestataire.
- **Notifications push :** terminer l'intégration FCM pour Android et APNs pour iOS, puis créer les routes d'inscription et d'envoi côté Worker.
- **Modération des intentions :** les routes API de lecture et de modération existent, mais l'interface d'administration dédiée reste à raccorder.
- **Migration des données historiques :** aucune donnée Supabase n'a encore été importée dans D1. Prévoir un export, une transformation et une vérification des volumes avant bascule définitive.

## Sécurité et déploiement

- Ne jamais ajouter `JWT_SECRET`, les secrets de paiement ou les clés FCM au dépôt Git.
- Garder les contrôles de rôle côté Worker : masquer un bouton dans Flutter ne constitue pas une autorisation.
- Appliquer les migrations D1 avant tout nouveau déploiement.
- Tester les routes protégées avec des comptes membre, animateur et administrateur.
- Vérifier les sauvegardes et l'export des données avant la suppression de toute ancienne infrastructure.
