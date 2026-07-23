-- Seed de démonstration ScratchWin (Burkina Faso)

insert into public.companies (id, name, country_code, city, category, description, is_verified, is_partner)
values
  ('11111111-1111-1111-1111-111111111101', 'Orange Burkina', 'BF', 'Ouagadougou', 'Télécom', 'Opérateur mobile', true, true),
  ('11111111-1111-1111-1111-111111111102', 'Moov Africa BF', 'BF', 'Ouagadougou', 'Télécom', 'Opérateur mobile', true, true),
  ('11111111-1111-1111-1111-111111111103', 'Marina Market', 'BF', 'Ouagadougou', 'Supermarché', 'Grande distribution', true, true),
  ('11111111-1111-1111-1111-111111111104', 'Chez Awa Fashion', 'BF', 'Ouagadougou', 'Mode', 'Prêt-à-porter', true, true),
  ('11111111-1111-1111-1111-111111111105', 'TotalEnergies BF', 'BF', 'National', 'Énergie', 'Stations-service', true, true)
on conflict (id) do nothing;

insert into public.campaigns (
  id, company_id, title, description, total_tickets, remaining_tickets,
  status, no_win_weight, starts_at, ends_at
) values (
  '22222222-2222-2222-2222-222222222201',
  '11111111-1111-1111-1111-111111111101',
  'Orange Faso · Grattez & Gagnez',
  'Crédit téléphonique et bons d''achat chaque jour.',
  10000, 6420, 'active', 30,
  now() - interval '10 days', now() + interval '50 days'
) on conflict (id) do nothing;

insert into public.rewards (
  id, campaign_id, name, type, quantity_total, quantity_remaining,
  probability_weight, value_amount, value_points, partner_name
) values
  ('33333333-3333-3333-3333-333333333301', '22222222-2222-2222-2222-222222222201',
   '50 points ScratchWin', 'points', 5000, 4200, 45, null, 50, null),
  ('33333333-3333-3333-3333-333333333302', '22222222-2222-2222-2222-222222222201',
   'Crédit 500 F CFA', 'airtime', 1000, 640, 25, 500, null, null),
  ('33333333-3333-3333-3333-333333333303', '22222222-2222-2222-2222-222222222201',
   'Bon d''achat 2 000 F', 'voucher', 200, 120, 12, 2000, null, 'Marina Market'),
  ('33333333-3333-3333-3333-333333333304', '22222222-2222-2222-2222-222222222201',
   'Réduction 15% partenaire', 'discount', 300, 210, 10, null, null, 'Chez Awa Fashion'),
  ('33333333-3333-3333-3333-333333333305', '22222222-2222-2222-2222-222222222201',
   'T-shirt Orange édition limitée', 'physicalGift', 50, 28, 5, null, null, null),
  ('33333333-3333-3333-3333-333333333306', '22222222-2222-2222-2222-222222222201',
   'Jackpot 50 000 F CFA', 'promoLot', 5, 2, 1, 50000, null, null)
on conflict (id) do nothing;
