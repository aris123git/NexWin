# Architecture ScratchWin — Loterie numérique

## Positionnement

ScratchWin est une **plateforme de loterie digitale** (Burkina Faso → Afrique de l'Ouest) :

1. Inscription / OTP / KYC
2. Achat de tickets (Orange Money, Moov Money, Wave, carte)
3. Génération sécurisée des tickets **côté serveur**
4. Grattage in-app + révélation instantanée
5. Crédit des gains monétaires dans le **portefeuille**
6. Retrait vers Mobile Money ou compte bancaire (après règles / KYC)

## Flux achat → grattage → portefeuille

```mermaid
sequenceDiagram
  participant U as Joueur
  participant App as Flutter
  participant Pay as OM/Moov/Wave/Carte
  participant API as Edge Functions
  participant DB as Postgres

  U->>App: Choisit jeu + quantité
  App->>API: purchase-tickets
  API->>DB: purchase_lottery_tickets
  DB->>DB: Limites + anti-fraude
  DB->>Pay: payment_intent (stub/webhook)
  DB->>DB: Génère tickets (codes uniques)
  API-->>App: ticket_ids
  U->>App: Gratte
  App->>API: scratch-ticket
  API->>DB: scratch_ticket_secure
  DB->>DB: Tirage + crédit wallet_ledger
  API-->>App: gain + solde
  U->>App: Demande retrait
  App->>DB: request_cash_withdrawal (KYC check)
```

## Tables clés loterie

| Table | Rôle |
|-------|------|
| `lottery_games` | Jeux commercialisés (prix ticket) |
| `ticket_purchases` | Historique achats |
| `wallet_ledger` | Mouvements cash |
| `users.wallet_balance_xof` | Solde portefeuille |
| `kyc_submissions` | Vérification d'identité |
| `fraud_events` | Détection fraude |
| `platform_settings` | Limites réglementaires |
| `audit_logs` | Journal complet |

## Anti-fraude & conformité

- Limite dépense journalière / max tickets par achat
- Détection achats rapides → compte `restricted`
- Un ticket = un scratch (RPC verrouillée)
- KYC obligatoire pour retraits (configurable)
- Audit de chaque achat / scratch / retrait / KYC

## Admin

- Rapport financier (`admin_financial_report`)
- Validation retraits & KYC
- Alertes fraude
- Gestion lots / probabilités (espace entreprise)
