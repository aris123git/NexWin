# Roadmap ScratchWin

## Livré (cette itération)

- [x] Architecture Flutter clean + Riverpod
- [x] Schéma Supabase complet + RLS
- [x] RPC `scratch_ticket_secure` (tirage serveur)
- [x] Edge Function `scratch-ticket`
- [x] Écran d'accueil premium
- [x] Composant ScratchCard (grattage au doigt)
- [x] Écrans récompenses / partenaires / profil / auth
- [x] Mode démo offline

## Prochaine itération

- [ ] Auth OTP téléphone réelle (Twilio / message Africa / Orange SMS)
- [ ] Espace admin entreprises (Flutter Web ou dashboard)
  - création campagne
  - lots + probabilités
  - stats temps réel (Supabase Realtime)
- [ ] Génération batch de tickets (`code` unique)
- [ ] Sons de grattage / gain (`assets/sounds`)
- [ ] Attribution tickets (QR, achat, parrainage, campagne)

## Intégrations prévues

| Sujet | Statut |
|-------|--------|
| Orange Money | Stub profil + constante providers |
| Wave | Stub |
| Moov Money | Stub |
| Push FCM | Stub écran profil |
| Parrainage | Colonne `referral_code` + UI |
| Marketplace récompenses | Bouton « Convertir » stub |

## Admin entreprises (contrat API prévu)

```
POST   /campaigns
PATCH  /campaigns/:id
POST   /campaigns/:id/rewards
GET    /campaigns/:id/stats   → tickets scratched, win rate, stock
POST   /campaigns/:id/tickets/generate
```

Les écritures admin passeront par le **service role** ou des policies `company_admin` basées sur `companies.owner_user_id`.
