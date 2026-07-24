-- Seed jeu de loterie ScratchWin BF

insert into public.lottery_games (
  id, campaign_id, slug, title, description, ticket_price_xof, max_tickets_per_user_day, is_active
) values (
  '66666666-6666-6666-6666-666666666601',
  '22222222-2222-2222-2222-222222222201',
  'sahel-gold',
  'Sahel Gold',
  'Loterie ScratchWin · ticket 200 F CFA · gains jusqu''à 50 000 F',
  200,
  50,
  true
) on conflict (slug) do nothing;

insert into public.lottery_games (
  id, campaign_id, slug, title, description, ticket_price_xof, max_tickets_per_user_day, is_active
) values (
  '66666666-6666-6666-6666-666666666602',
  '22222222-2222-2222-2222-222222222201',
  'jackpot-ouaga',
  'Jackpot Ouaga',
  'Ticket premium 500 F CFA · plus de chances sur les gros lots',
  500,
  20,
  true
) on conflict (slug) do nothing;
