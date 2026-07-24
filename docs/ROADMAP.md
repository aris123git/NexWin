# Roadmap ScratchWin — produit prêt au lancement

## Priorité 1 — Authentification ✅
- [x] OTP Supabase (`signInWithOtp` / `verifyOTP`)
- [x] `ensure_user_profile` (création auto + parrainage)
- [x] Gestion de session (`AuthController` + redirect go_router)
- [x] Déconnexion

## Priorité 2 — Tickets réels ✅
- [x] Attribution `claim_campaign_ticket`
- [x] Appel Edge Function / RPC `scratch_ticket_secure`
- [x] Affichage du gain réel + confetti
- [x] Historique `scratch_history`

## Priorité 3 — Récompenses ✅
- [x] Catalogue `reward_catalog` + écran Marketplace
- [x] Conversion points (`convert_catalog_item`)
- [x] Demande de retrait Mobile Money
- [x] Validation admin (`admin_review_withdrawal`)

## Priorité 4 — Espace entreprise ✅
- [x] Création de campagnes
- [x] Définition des lots + poids
- [x] Stats campagne (`company_campaign_stats`)

## Priorité 5 — Paiements ✅ (intents prêts)
- [x] Intents Orange Money / Moov Money / Wave
- [x] Historique `payment_intents` + `transactions`
- [ ] SDK opérateurs (checkout réel) — à brancher

## Priorité 6 — Lancement ✅ (socle)
- [x] Push tokens (table + enregistrement stub FCM)
- [x] Parrainage (code + RPC)
- [x] Classement (`leaderboard`)
- [x] QR magasin (`redeem_store_qr`)
- [x] Dashboard admin retraits

## Reste avant prod BF
- [ ] Provider SMS OTP (Twilio / MessageAfrica / Orange SMS)
- [ ] Clés API OM / Moov / Wave + webhooks
- [ ] Firebase Cloud Messaging
- [ ] Scanner caméra QR (package `mobile_scanner`)
- [ ] Hardening anti-fraude device attestation
- [ ] Publication Play Store / App Store
