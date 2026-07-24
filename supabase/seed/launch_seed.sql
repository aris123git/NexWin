-- Seed catalogue, QR magasin, leaderboard démo

insert into public.reward_catalog (
  id, name, description, type, points_cost, value_amount, partner_name, stock
) values
  ('44444444-4444-4444-4444-444444444401', 'Crédit Orange 500 F',
   'Recharge téléphonique Orange', 'airtime', 500, 500, 'Orange Burkina', 200),
  ('44444444-4444-4444-4444-444444444402', 'Bon Marina 2 000 F',
   'Valable en magasin Ouagadougou', 'voucher', 2000, 2000, 'Marina Market', 80),
  ('44444444-4444-4444-4444-444444444403', 'Réduction 15% Chez Awa',
   'Sur votre prochain achat mode', 'discount', 800, null, 'Chez Awa Fashion', 150),
  ('44444444-4444-4444-4444-444444444404', 'Cash Wave 5 000 F',
   'Retrait via Wave après validation', 'promoLot', 5000, 5000, 'Wave', 40)
on conflict (id) do nothing;

insert into public.store_qr_codes (
  id, code, campaign_id, company_id, label, tickets_per_scan, max_redemptions
) values (
  '55555555-5555-5555-5555-555555555501',
  'MARINA-OUAGA-01',
  '22222222-2222-2222-2222-222222222201',
  '11111111-1111-1111-1111-111111111103',
  'Marina Market · Caisse 1',
  1,
  5000
) on conflict (code) do nothing;
