# ScratchWin

**Loterie numérique** pour le Burkina Faso (extensible Afrique de l'Ouest) : achat de tickets, grattage, portefeuille, retraits Mobile Money.

## Stack

- **Mobile** : Flutter (Android / iOS)
- **Backend** : Supabase (PostgreSQL, Auth OTP, Storage, Realtime, Edge Functions)
- **État** : Riverpod
- **Navigation** : go_router

## Démarrage rapide (mode démo)

```bash
flutter pub get
flutter run
```

Parcours démo : Auth → **Acheter des tickets** → Gratter → **Portefeuille** → Retrait / KYC → **Admin** (rapports & fraude).

## Brancher Supabase

```bash
flutter run --dart-define=DEMO_MODE=false \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
```

```bash
supabase db push
psql "$DATABASE_URL" -f supabase/seed/demo_seed.sql
psql "$DATABASE_URL" -f supabase/seed/launch_seed.sql
psql "$DATABASE_URL" -f supabase/seed/lottery_seed.sql
supabase functions deploy scratch-ticket
supabase functions deploy purchase-tickets
```

## Fonctionnalités loterie

| Domaine | Détail |
|---------|--------|
| Achat | OM / Moov / Wave / carte · génération tickets serveur |
| Grattage | `scratch_ticket_secure` · crédit wallet cash |
| Portefeuille | Solde XOF · ledger · retraits |
| Limites | Dépense journalière · max tickets / achat |
| Fraude | Achats rapides · restriction compte · `fraud_events` |
| KYC | Soumission + validation admin |
| Admin | Rapport financier · retraits · KYC · alertes |
| Audit | `audit_logs` sur achats / scratch / retraits / KYC |

Docs : [docs/LOTTERY.md](docs/LOTTERY.md) · [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) · [docs/ROADMAP.md](docs/ROADMAP.md).
