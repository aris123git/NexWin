# Architecture ScratchWin

## Vision

ScratchWin est une plateforme B2C + B2B de tickets à gratter digitaux :

- **Particuliers** : grattent des tickets, gagnent points / crédit / bons / cadeaux.
- **Entreprises** : créent des campagnes promotionnelles avec lots et probabilités contrôlés.

Cible initiale : **Burkina Faso** (`+226`, XOF), puis Afrique de l'Ouest.

## Couches applicatives (Flutter)

```
presentation  →  UI, Riverpod providers, go_router
data          →  repositories Supabase / démo, models
domain        →  entités / use-cases (extension future)
core          →  thème, config, erreurs, formatters
```

## Modèle de données

| Table | Rôle |
|-------|------|
| `users` | Profil, solde points, tickets dispo, referral |
| `companies` | Entreprises / partenaires |
| `campaigns` | Campagnes promo + `no_win_weight` |
| `rewards` | Lots + poids de probabilité + stock |
| `tickets` | Instances de tickets (1 scratch max) |
| `user_rewards` | Gains attribués à un user |
| `transactions` | Mouvements wallet points |
| `scratch_history` | Historique des grattages |
| `audit_logs` | Anti-fraude / conformité |

## Flux de grattage sécurisé

```mermaid
sequenceDiagram
  participant U as Utilisateur
  participant App as Flutter
  participant EF as Edge Function
  participant DB as Postgres RPC

  U->>App: Gratte le ticket (doigt)
  App->>App: Seuil 55% atteint
  App->>EF: POST scratch-ticket {ticket_id}
  EF->>EF: Vérifie JWT
  EF->>DB: scratch_ticket_secure()
  DB->>DB: LOCK ticket FOR UPDATE
  DB->>DB: Tirage gen_random_bytes
  DB->>DB: Stock / points / history / audit
  DB-->>EF: {is_winner, reward}
  EF-->>App: Résultat
  App->>U: Révélation + confetti si gain
```

## Anti-fraude

- Tirage **uniquement** en `SECURITY DEFINER` côté Postgres
- Pas d'`UPDATE`/`INSERT` client sur `tickets` (RLS)
- Contrainte + verrou : un ticket = un scratch
- `audit_logs` pour actions sensibles
- Métadonnées client (device hash, version) stockées dans `scratch_history.client_meta`
- Préparation commit-reveal via colonne `tickets.outcome_commit`

## Design system

Palette **Sahel Night** : nuit profonde, or, orange coucher de soleil.

- Fonts : Syne (display) + Manrope (UI) via Google Fonts
- Motions : fade/slide entrée, confetti gain, progress grattage

## Extensibilité pays

- `country_code` sur `users` / `companies`
- Préfixe téléphone configurable (`Env.defaultPhonePrefix`)
- Devise affichée XOF (prête pour multi-devise)
