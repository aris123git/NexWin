# ScratchWin

Plateforme de tickets à gratter digitaux pour le Burkina Faso, extensible à l'Afrique de l'Ouest.

## Stack

- **Mobile** : Flutter (Android / iOS)
- **Backend** : Supabase (PostgreSQL, Auth OTP, Storage, Realtime, Edge Functions)
- **État** : Riverpod
- **Navigation** : go_router

## Démarrage rapide (mode démo)

Le mode démo est activé par défaut (`DEMO_MODE=true`) — aucune clé Supabase requise.

```bash
flutter pub get
flutter run
```

## Brancher Supabase

```bash
flutter run --dart-define=DEMO_MODE=false \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
```

Puis appliquer les migrations :

```bash
supabase db push
# ou
psql "$DATABASE_URL" -f supabase/migrations/20260723000001_init_scratchwin.sql
psql "$DATABASE_URL" -f supabase/seed/demo_seed.sql
supabase functions deploy scratch-ticket
```

## Architecture

```
lib/
  core/           # config, thème, constantes, erreurs
  data/           # models, repositories, demo data
  domain/         # (prêt pour use-cases)
  presentation/   # écrans, widgets, providers, router
supabase/
  migrations/     # schéma + RPC scratch_ticket_secure
  functions/      # Edge Function scratch-ticket
  seed/           # données démo BF
```

## Sécurité du tirage

1. Le client **ne calcule jamais** le gain.
2. Au seuil de grattage (~55 %), l'app appelle `scratch-ticket`.
3. L'Edge Function vérifie le JWT puis exécute `scratch_ticket_secure`.
4. La RPC verrouille le ticket (`FOR UPDATE`), tire via `gen_random_bytes`, décrémente le stock, crédite les points, écrit `scratch_history` + `audit_logs`.
5. Un ticket ne peut être gratté **qu'une seule fois**.

## Écrans

| Écran | Route | Rôle |
|-------|-------|------|
| Auth OTP | `/auth` | Inscription / connexion + session |
| Accueil | `/` | Tickets + claim campagnes |
| Grattage | `/scratch/:id` | Animation + tirage serveur |
| Récompenses | `/rewards` | Gains + historique |
| Marketplace | `/marketplace` | Conversion points |
| Retrait | `/withdraw` | Demande Mobile Money |
| Paiements | `/payments` | Intents OM / Moov / Wave |
| QR magasin | `/qr-claim` | Tickets en caisse |
| Classement | `/leaderboard` | Top points |
| Entreprise | `/company` | Campagnes / lots / stats |
| Admin | `/admin` | Validation retraits |
| Partenaires | `/partners` | Réseau marchands |
| Profil | `/profile` | Solde, parrainage, push, logout |

## Préparé / à brancher en prod

- SDK Orange Money, Wave, Moov Money (intents déjà créés serveur)
- FCM (table `push_tokens` + enregistrement stub)
- Scanner caméra QR (`mobile_scanner`)
- Provider SMS OTP Supabase

Voir [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) et [docs/ROADMAP.md](docs/ROADMAP.md).
