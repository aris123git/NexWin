-- ScratchWin Lottery Platform
-- Portefeuille cash, achat tickets, KYC, limites, fraude, rapports financiers

-- Étendre providers paiement (carte bancaire)
do $$ begin
  alter type payment_provider add value if not exists 'card';
exception when duplicate_object then null;
when others then null; -- PG < 15 may not support IF NOT EXISTS
end $$;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
do $$ begin
  create type kyc_status as enum (
    'none', 'pending', 'verified', 'rejected', 'expired'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type account_status as enum (
    'active', 'restricted', 'suspended', 'closed'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type fraud_severity as enum ('low', 'medium', 'high', 'critical');
exception when duplicate_object then null; end $$;

do $$ begin
  create type ledger_entry_type as enum (
    'ticket_purchase', 'scratch_win', 'withdrawal', 'withdrawal_refund',
    'deposit', 'adjustment', 'fee', 'bonus'
  );
exception when duplicate_object then null; end $$;

-- ---------------------------------------------------------------------------
-- Extension profil utilisateur (wallet cash + KYC + limites)
-- ---------------------------------------------------------------------------
alter table public.users
  add column if not exists wallet_balance_xof integer not null default 0
    check (wallet_balance_xof >= 0);

alter table public.users
  add column if not exists kyc_status kyc_status not null default 'none';

alter table public.users
  add column if not exists account_status account_status not null default 'active';

alter table public.users
  add column if not exists phone_verified boolean not null default false;

alter table public.users
  add column if not exists daily_spend_xof integer not null default 0;

alter table public.users
  add column if not exists daily_spend_date date;

alter table public.users
  add column if not exists total_spent_xof bigint not null default 0;

alter table public.users
  add column if not exists total_won_xof bigint not null default 0;

-- ---------------------------------------------------------------------------
-- platform_settings (limites réglementaires)
-- ---------------------------------------------------------------------------
create table if not exists public.platform_settings (
  key text primary key,
  value jsonb not null,
  description text,
  updated_at timestamptz not null default now()
);

insert into public.platform_settings (key, value, description) values
  ('lottery.min_ticket_price_xof', '100', 'Prix minimum d''un ticket'),
  ('lottery.max_tickets_per_purchase', '20', 'Max tickets par achat'),
  ('lottery.daily_spend_limit_xof', '50000', 'Limite dépense journalière'),
  ('lottery.weekly_spend_limit_xof', '200000', 'Limite dépense hebdomadaire'),
  ('lottery.min_withdrawal_xof', '500', 'Retrait minimum'),
  ('lottery.max_withdrawal_xof', '500000', 'Retrait maximum par demande'),
  ('lottery.kyc_required_above_xof', '100000', 'KYC obligatoire au-delà'),
  ('lottery.withdrawal_requires_kyc', 'true', 'KYC requis pour retrait'),
  ('lottery.house_edge_percent', '15', 'Marge plateforme indicative')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- lottery_games (tirages / jeux commercialisés)
-- ---------------------------------------------------------------------------
create table if not exists public.lottery_games (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid references public.campaigns(id) on delete set null,
  slug text not null unique,
  title text not null,
  description text,
  ticket_price_xof integer not null check (ticket_price_xof > 0),
  max_tickets_per_user_day integer not null default 50,
  is_active boolean not null default true,
  cover_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger lottery_games_updated_at
  before update on public.lottery_games
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- ticket_purchases
-- ---------------------------------------------------------------------------
create table if not exists public.ticket_purchases (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  game_id uuid not null references public.lottery_games(id) on delete restrict,
  campaign_id uuid not null references public.campaigns(id) on delete restrict,
  quantity integer not null check (quantity > 0),
  unit_price_xof integer not null check (unit_price_xof > 0),
  total_xof integer not null check (total_xof > 0),
  provider payment_provider not null,
  payment_intent_id uuid references public.payment_intents(id) on delete set null,
  status text not null default 'completed'
    check (status in ('pending', 'completed', 'failed', 'refunded')),
  ticket_ids uuid[] not null default '{}',
  created_at timestamptz not null default now()
);

create index if not exists ticket_purchases_user_idx
  on public.ticket_purchases (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- wallet_ledger (double-entry simplifié pour rapports)
-- ---------------------------------------------------------------------------
create table if not exists public.wallet_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  entry_type ledger_entry_type not null,
  direction transaction_direction not null,
  amount_xof integer not null check (amount_xof > 0),
  balance_after integer not null,
  reference_type text,
  reference_id uuid,
  description text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists wallet_ledger_user_idx
  on public.wallet_ledger (user_id, created_at desc);
create index if not exists wallet_ledger_type_idx
  on public.wallet_ledger (entry_type, created_at desc);

-- ---------------------------------------------------------------------------
-- kyc_submissions
-- ---------------------------------------------------------------------------
create table if not exists public.kyc_submissions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  full_legal_name text not null,
  national_id_number text not null,
  id_document_url text,
  selfie_url text,
  date_of_birth date,
  address_line text,
  city text,
  status kyc_status not null default 'pending',
  reviewer_id uuid references public.users(id) on delete set null,
  review_note text,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists kyc_submissions_user_idx
  on public.kyc_submissions (user_id, created_at desc);

create trigger kyc_submissions_updated_at
  before update on public.kyc_submissions
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- fraud_events
-- ---------------------------------------------------------------------------
create table if not exists public.fraud_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.users(id) on delete set null,
  event_type text not null,
  severity fraud_severity not null default 'medium',
  details jsonb not null default '{}'::jsonb,
  resolved boolean not null default false,
  resolved_by uuid references public.users(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists fraud_events_open_idx
  on public.fraud_events (resolved, severity, created_at desc);

-- ---------------------------------------------------------------------------
-- Helpers settings
-- ---------------------------------------------------------------------------
create or replace function public.get_setting_int(p_key text, p_default integer)
returns integer
language sql
stable
as $$
  select coalesce(
    (select (value #>> '{}')::integer from public.platform_settings where key = p_key),
    p_default
  );
$$;

create or replace function public.get_setting_bool(p_key text, p_default boolean)
returns boolean
language sql
stable
as $$
  select coalesce(
    (select (value #>> '{}')::boolean from public.platform_settings where key = p_key),
    p_default
  );
$$;

-- ---------------------------------------------------------------------------
-- credit_wallet (interne)
-- ---------------------------------------------------------------------------
create or replace function public._credit_wallet(
  p_user_id uuid,
  p_amount integer,
  p_entry_type ledger_entry_type,
  p_description text,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_metadata jsonb default '{}'::jsonb
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_balance integer;
begin
  if p_amount <= 0 then
    raise exception 'INVALID_AMOUNT';
  end if;

  update public.users
  set wallet_balance_xof = wallet_balance_xof + p_amount,
      total_won_xof = case
        when p_entry_type = 'scratch_win' then total_won_xof + p_amount
        else total_won_xof
      end
  where id = p_user_id
  returning wallet_balance_xof into v_balance;

  insert into public.wallet_ledger (
    user_id, entry_type, direction, amount_xof, balance_after,
    reference_type, reference_id, description, metadata
  ) values (
    p_user_id, p_entry_type, 'credit', p_amount, v_balance,
    p_reference_type, p_reference_id, p_description, coalesce(p_metadata, '{}'::jsonb)
  );

  insert into public.transactions (
    user_id, type, amount, direction, description, reference_id, metadata
  ) values (
    p_user_id, p_entry_type::text, p_amount, 'credit', p_description,
    p_reference_id, coalesce(p_metadata, '{}'::jsonb)
  );

  return v_balance;
end;
$$;

create or replace function public._debit_wallet(
  p_user_id uuid,
  p_amount integer,
  p_entry_type ledger_entry_type,
  p_description text,
  p_reference_type text default null,
  p_reference_id uuid default null,
  p_metadata jsonb default '{}'::jsonb
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_balance integer;
begin
  if p_amount <= 0 then
    raise exception 'INVALID_AMOUNT';
  end if;

  update public.users
  set wallet_balance_xof = wallet_balance_xof - p_amount
  where id = p_user_id
    and wallet_balance_xof >= p_amount
  returning wallet_balance_xof into v_balance;

  if not found then
    raise exception 'INSUFFICIENT_WALLET';
  end if;

  insert into public.wallet_ledger (
    user_id, entry_type, direction, amount_xof, balance_after,
    reference_type, reference_id, description, metadata
  ) values (
    p_user_id, p_entry_type, 'debit', p_amount, v_balance,
    p_reference_type, p_reference_id, p_description, coalesce(p_metadata, '{}'::jsonb)
  );

  insert into public.transactions (
    user_id, type, amount, direction, description, reference_id, metadata
  ) values (
    p_user_id, p_entry_type::text, p_amount, 'debit', p_description,
    p_reference_id, coalesce(p_metadata, '{}'::jsonb)
  );

  return v_balance;
end;
$$;

-- ---------------------------------------------------------------------------
-- purchase_lottery_tickets — paiement + génération sécurisée serveur
-- ---------------------------------------------------------------------------
create or replace function public.purchase_lottery_tickets(
  p_game_id uuid,
  p_quantity integer,
  p_provider payment_provider,
  p_phone text default null,
  p_client_meta jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_user public.users%rowtype;
  v_game public.lottery_games%rowtype;
  v_campaign public.campaigns%rowtype;
  v_max_qty integer;
  v_daily_limit integer;
  v_total integer;
  v_intent public.payment_intents%rowtype;
  v_purchase_id uuid;
  v_ticket_ids uuid[] := '{}';
  v_i integer;
  v_code text;
  v_ticket_id uuid;
  v_today date := current_date;
  v_rapid_count integer;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  if p_quantity is null or p_quantity < 1 then
    raise exception 'INVALID_QUANTITY';
  end if;

  v_max_qty := public.get_setting_int('lottery.max_tickets_per_purchase', 20);
  if p_quantity > v_max_qty then
    raise exception 'MAX_TICKETS_EXCEEDED';
  end if;

  select * into v_user from public.users where id = v_user_id for update;
  if v_user.account_status <> 'active' then
    raise exception 'ACCOUNT_RESTRICTED';
  end if;

  select * into v_game from public.lottery_games where id = p_game_id for update;
  if not found or not v_game.is_active then
    raise exception 'GAME_UNAVAILABLE';
  end if;

  if v_game.campaign_id is null then
    raise exception 'GAME_NOT_LINKED';
  end if;

  select * into v_campaign from public.campaigns where id = v_game.campaign_id for update;
  if v_campaign.status <> 'active' then
    raise exception 'CAMPAIGN_NOT_ACTIVE';
  end if;
  if v_campaign.remaining_tickets < p_quantity then
    raise exception 'INSUFFICIENT_TICKET_STOCK';
  end if;

  v_total := v_game.ticket_price_xof * p_quantity;
  v_daily_limit := public.get_setting_int('lottery.daily_spend_limit_xof', 50000);

  -- Reset compteur journalier
  if v_user.daily_spend_date is distinct from v_today then
    update public.users
    set daily_spend_xof = 0, daily_spend_date = v_today
    where id = v_user_id;
    v_user.daily_spend_xof := 0;
  end if;

  if v_user.daily_spend_xof + v_total > v_daily_limit then
    insert into public.fraud_events (user_id, event_type, severity, details)
    values (
      v_user_id, 'daily_limit_exceeded', 'medium',
      jsonb_build_object('attempted', v_total, 'daily', v_user.daily_spend_xof, 'limit', v_daily_limit)
    );
    raise exception 'DAILY_SPEND_LIMIT';
  end if;

  -- Détection achats rapides (fraude)
  select count(*) into v_rapid_count
  from public.ticket_purchases
  where user_id = v_user_id
    and created_at > now() - interval '2 minutes';

  if v_rapid_count >= 3 then
    insert into public.fraud_events (user_id, event_type, severity, details)
    values (
      v_user_id, 'rapid_purchases', 'high',
      jsonb_build_object('count_2min', v_rapid_count, 'client_meta', p_client_meta)
    );
    update public.users set account_status = 'restricted' where id = v_user_id;
    raise exception 'FRAUD_SUSPECTED';
  end if;

  -- Intent paiement (OM / Moov / Wave / carte)
  insert into public.payment_intents (
    user_id, provider, purpose, amount_xof, phone, status, external_ref, metadata
  ) values (
    v_user_id, p_provider, 'ticket_purchase', v_total, coalesce(p_phone, v_user.phone),
    'succeeded', -- stub: webhook opérateur confirmera en prod
    'SWLOT-' || upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 10)),
    jsonb_build_object('game_id', p_game_id, 'quantity', p_quantity)
  )
  returning * into v_intent;

  -- Génération tickets côté serveur uniquement
  for v_i in 1..p_quantity loop
    v_code := 'SW-L-' || upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 10));
    insert into public.tickets (
      campaign_id, user_id, code, status, assigned_at, expires_at
    ) values (
      v_campaign.id, v_user_id, v_code, 'assigned', now(), now() + interval '30 days'
    )
    returning id into v_ticket_id;

    v_ticket_ids := array_append(v_ticket_ids, v_ticket_id);
  end loop;

  update public.campaigns
  set remaining_tickets = remaining_tickets - p_quantity
  where id = v_campaign.id and remaining_tickets >= p_quantity;

  if not found then
    raise exception 'INSUFFICIENT_TICKET_STOCK';
  end if;

  update public.users
  set tickets_available = tickets_available + p_quantity,
      daily_spend_xof = daily_spend_xof + v_total,
      daily_spend_date = v_today,
      total_spent_xof = total_spent_xof + v_total,
      phone_verified = true
  where id = v_user_id;

  insert into public.ticket_purchases (
    id, user_id, game_id, campaign_id, quantity, unit_price_xof, total_xof,
    provider, payment_intent_id, status, ticket_ids
  ) values (
    gen_random_uuid(), v_user_id, p_game_id, v_campaign.id, p_quantity,
    v_game.ticket_price_xof, v_total, p_provider, v_intent.id, 'completed', v_ticket_ids
  )
  returning id into v_purchase_id;

  insert into public.wallet_ledger (
    user_id, entry_type, direction, amount_xof, balance_after,
    reference_type, reference_id, description, metadata
  )
  select
    v_user_id, 'ticket_purchase', 'debit', v_total, wallet_balance_xof,
    'ticket_purchase', v_purchase_id,
    format('Achat %s ticket(s) · %s', p_quantity, v_game.title),
    jsonb_build_object('provider', p_provider, 'payment_intent', v_intent.id)
  from public.users where id = v_user_id;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id, 'lottery.purchase', 'ticket_purchase', v_purchase_id,
    jsonb_build_object(
      'quantity', p_quantity,
      'total_xof', v_total,
      'provider', p_provider,
      'ticket_ids', to_jsonb(v_ticket_ids),
      'client_meta', p_client_meta
    )
  );

  return jsonb_build_object(
    'purchase_id', v_purchase_id,
    'payment_intent_id', v_intent.id,
    'external_ref', v_intent.external_ref,
    'quantity', p_quantity,
    'total_xof', v_total,
    'ticket_ids', to_jsonb(v_ticket_ids),
    'message', format('%s ticket(s) générés et prêts à gratter', p_quantity)
  );
end;
$$;

revoke all on function public.purchase_lottery_tickets(uuid, integer, payment_provider, text, jsonb) from public;
grant execute on function public.purchase_lottery_tickets(uuid, integer, payment_provider, text, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- Patch scratch : créditer le portefeuille cash pour gains monétaires
-- ---------------------------------------------------------------------------
create or replace function public.scratch_ticket_secure(
  p_ticket_id uuid,
  p_client_meta jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_ticket public.tickets%rowtype;
  v_campaign public.campaigns%rowtype;
  v_reward public.rewards%rowtype;
  v_total_weight numeric;
  v_roll numeric;
  v_cursor numeric := 0;
  v_is_winner boolean := false;
  v_points integer := 0;
  v_cash integer := 0;
  v_reward_json jsonb := null;
  v_wallet integer;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001';
  end if;

  select * into v_ticket from public.tickets where id = p_ticket_id for update;
  if not found then raise exception 'TICKET_NOT_FOUND' using errcode = 'P0002'; end if;
  if v_ticket.user_id is distinct from v_user_id then
    raise exception 'TICKET_NOT_OWNED' using errcode = 'P0003';
  end if;
  if v_ticket.status = 'scratched' then
    raise exception 'TICKET_ALREADY_SCRATCHED' using errcode = 'P0004';
  end if;
  if v_ticket.status not in ('assigned', 'available') then
    raise exception 'TICKET_NOT_SCRATCHABLE' using errcode = 'P0005';
  end if;
  if v_ticket.expires_at is not null and v_ticket.expires_at < now() then
    update public.tickets set status = 'expired' where id = v_ticket.id;
    raise exception 'TICKET_EXPIRED' using errcode = 'P0006';
  end if;

  select * into v_campaign from public.campaigns where id = v_ticket.campaign_id for update;
  if v_campaign.status <> 'active' then
    raise exception 'CAMPAIGN_NOT_ACTIVE' using errcode = 'P0007';
  end if;

  select coalesce(sum(probability_weight), 0) + v_campaign.no_win_weight
    into v_total_weight
  from public.rewards
  where campaign_id = v_campaign.id and quantity_remaining > 0 and probability_weight > 0;

  if v_total_weight <= 0 then
    raise exception 'NO_REWARDS_CONFIGURED' using errcode = 'P0008';
  end if;

  v_roll := (get_byte(gen_random_bytes(4), 0)::numeric
           + get_byte(gen_random_bytes(4), 1)::numeric * 256
           + get_byte(gen_random_bytes(4), 2)::numeric * 65536
           + get_byte(gen_random_bytes(4), 3)::numeric * 16777216)
           / 4294967296.0;

  for v_reward in
    select * from public.rewards
    where campaign_id = v_campaign.id and quantity_remaining > 0 and probability_weight > 0
    order by id for update
  loop
    v_cursor := v_cursor + (v_reward.probability_weight / v_total_weight);
    if v_roll <= v_cursor then
      v_is_winner := true;
      exit;
    end if;
  end loop;

  if v_is_winner then
    update public.rewards
    set quantity_remaining = quantity_remaining - 1
    where id = v_reward.id and quantity_remaining > 0;
    if not found then
      v_is_winner := false;
      v_reward := null;
    end if;
  end if;

  update public.tickets
  set status = 'scratched', scratched_at = now(), is_winner = v_is_winner,
      reward_id = case when v_is_winner then v_reward.id else null end
  where id = v_ticket.id and status in ('assigned', 'available');

  if not found then
    raise exception 'TICKET_ALREADY_SCRATCHED' using errcode = 'P0004';
  end if;

  update public.users
  set tickets_available = greatest(tickets_available - 1, 0)
  where id = v_user_id;

  if v_is_winner then
    insert into public.user_rewards (user_id, reward_id, ticket_id, status)
    values (
      v_user_id, v_reward.id, v_ticket.id,
      case
        when v_reward.type in ('points', 'airtime', 'promoLot', 'voucher') then 'credited'
        else 'pending'
      end
    );

    if v_reward.type = 'points' and coalesce(v_reward.value_points, 0) > 0 then
      v_points := v_reward.value_points;
      update public.users set points_balance = points_balance + v_points where id = v_user_id;
      insert into public.transactions (user_id, type, amount, direction, description, reference_id)
      values (v_user_id, 'scratch_win_points', v_points, 'credit',
              format('Gain ticket %s', v_ticket.code), v_ticket.id);
    end if;

    -- Gains monétaires → portefeuille cash
    if coalesce(v_reward.value_amount, 0) > 0 then
      v_cash := floor(v_reward.value_amount)::integer;
      v_wallet := public._credit_wallet(
        v_user_id, v_cash, 'scratch_win',
        format('Gain loterie · %s', v_reward.name),
        'ticket', v_ticket.id,
        jsonb_build_object('reward_id', v_reward.id)
      );
    end if;

    v_reward_json := jsonb_build_object(
      'id', v_reward.id, 'campaign_id', v_reward.campaign_id, 'name', v_reward.name,
      'description', v_reward.description, 'type', v_reward.type,
      'quantity_total', v_reward.quantity_total,
      'quantity_remaining', v_reward.quantity_remaining - 1,
      'probability_weight', v_reward.probability_weight,
      'value_amount', v_reward.value_amount, 'value_points', v_reward.value_points,
      'image_url', v_reward.image_url, 'partner_name', v_reward.partner_name
    );
  end if;

  insert into public.scratch_history (
    ticket_id, user_id, campaign_id, is_winner, reward_id,
    campaign_title, reward_name, client_meta
  ) values (
    v_ticket.id, v_user_id, v_campaign.id, v_is_winner,
    case when v_is_winner then v_reward.id else null end,
    v_campaign.title,
    case when v_is_winner then v_reward.name else null end,
    coalesce(p_client_meta, '{}'::jsonb)
  );

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id, 'ticket.scratch', 'ticket', v_ticket.id,
    jsonb_build_object(
      'is_winner', v_is_winner,
      'reward_id', case when v_is_winner then v_reward.id else null end,
      'cash_credited', v_cash,
      'roll', v_roll
    )
  );

  return jsonb_build_object(
    'ticket_id', v_ticket.id,
    'is_winner', v_is_winner,
    'reward', v_reward_json,
    'points_awarded', v_points,
    'cash_awarded', v_cash,
    'wallet_balance_xof', coalesce(v_wallet, (select wallet_balance_xof from public.users where id = v_user_id)),
    'message', case
      when v_is_winner and v_cash > 0 then format('Félicitations ! %s F CFA crédités sur votre portefeuille', v_cash)
      when v_is_winner then format('Félicitations ! Vous avez gagné %s', v_reward.name)
      else 'Pas de gain cette fois — retentez votre chance !'
    end
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- request_cash_withdrawal (portefeuille → Mobile Money / banque)
-- ---------------------------------------------------------------------------
create or replace function public.request_cash_withdrawal(
  p_amount_xof integer,
  p_provider payment_provider,
  p_destination text,
  p_destination_type text default 'mobile_money' -- mobile_money | bank
)
returns public.withdrawal_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_user public.users%rowtype;
  v_min integer;
  v_max integer;
  v_kyc_required boolean;
  v_kyc_threshold integer;
  v_row public.withdrawal_requests%rowtype;
begin
  if v_user_id is null then raise exception 'NOT_AUTHENTICATED'; end if;

  v_min := public.get_setting_int('lottery.min_withdrawal_xof', 500);
  v_max := public.get_setting_int('lottery.max_withdrawal_xof', 500000);
  v_kyc_required := public.get_setting_bool('lottery.withdrawal_requires_kyc', true);
  v_kyc_threshold := public.get_setting_int('lottery.kyc_required_above_xof', 100000);

  if p_amount_xof < v_min then raise exception 'MIN_WITHDRAWAL'; end if;
  if p_amount_xof > v_max then raise exception 'MAX_WITHDRAWAL'; end if;

  select * into v_user from public.users where id = v_user_id for update;
  if v_user.account_status <> 'active' then raise exception 'ACCOUNT_RESTRICTED'; end if;

  if (v_kyc_required or p_amount_xof >= v_kyc_threshold)
     and v_user.kyc_status <> 'verified' then
    raise exception 'KYC_REQUIRED';
  end if;

  perform public._debit_wallet(
    v_user_id, p_amount_xof, 'withdrawal',
    format('Retrait %s', p_destination_type),
    'withdrawal', null,
    jsonb_build_object('provider', p_provider, 'destination', p_destination)
  );

  insert into public.withdrawal_requests (
    user_id, amount_points, amount_xof, provider, phone, status, admin_note
  ) values (
    v_user_id, p_amount_xof, p_amount_xof, p_provider, p_destination, 'pending',
    format('cash_withdrawal:%s', p_destination_type)
  )
  returning * into v_row;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id, 'wallet.withdraw_request', 'withdrawal_request', v_row.id,
    jsonb_build_object('amount', p_amount_xof, 'provider', p_provider)
  );

  return v_row;
end;
$$;

revoke all on function public.request_cash_withdrawal(integer, payment_provider, text, text) from public;
grant execute on function public.request_cash_withdrawal(integer, payment_provider, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- submit_kyc
-- ---------------------------------------------------------------------------
create or replace function public.submit_kyc(
  p_full_legal_name text,
  p_national_id_number text,
  p_date_of_birth date default null,
  p_address_line text default null,
  p_city text default null,
  p_id_document_url text default null,
  p_selfie_url text default null
)
returns public.kyc_submissions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_row public.kyc_submissions%rowtype;
begin
  if v_user_id is null then raise exception 'NOT_AUTHENTICATED'; end if;

  insert into public.kyc_submissions (
    user_id, full_legal_name, national_id_number, date_of_birth,
    address_line, city, id_document_url, selfie_url, status
  ) values (
    v_user_id, p_full_legal_name, p_national_id_number, p_date_of_birth,
    p_address_line, p_city, p_id_document_url, p_selfie_url, 'pending'
  )
  returning * into v_row;

  update public.users set kyc_status = 'pending' where id = v_user_id;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (v_user_id, 'kyc.submit', 'kyc_submission', v_row.id, '{}'::jsonb);

  return v_row;
end;
$$;

revoke all on function public.submit_kyc(text, text, date, text, text, text, text) from public;
grant execute on function public.submit_kyc(text, text, date, text, text, text, text) to authenticated;

create or replace function public.admin_review_kyc(
  p_submission_id uuid,
  p_approve boolean,
  p_note text default null
)
returns public.kyc_submissions
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin uuid := auth.uid();
  v_role text;
  v_row public.kyc_submissions%rowtype;
begin
  if v_admin is null then raise exception 'NOT_AUTHENTICATED'; end if;
  select role into v_role from public.users where id = v_admin;
  if v_role is distinct from 'admin' then raise exception 'FORBIDDEN'; end if;

  select * into v_row from public.kyc_submissions where id = p_submission_id for update;
  if not found or v_row.status <> 'pending' then raise exception 'NOT_PENDING'; end if;

  update public.kyc_submissions
  set status = case when p_approve then 'verified'::kyc_status else 'rejected'::kyc_status end,
      reviewer_id = v_admin,
      review_note = p_note,
      reviewed_at = now()
  where id = p_submission_id
  returning * into v_row;

  update public.users
  set kyc_status = v_row.status
  where id = v_row.user_id;

  return v_row;
end;
$$;

revoke all on function public.admin_review_kyc(uuid, boolean, text) from public;
grant execute on function public.admin_review_kyc(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- admin_financial_report
-- ---------------------------------------------------------------------------
create or replace function public.admin_financial_report(
  p_from timestamptz default date_trunc('month', now()),
  p_to timestamptz default now()
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin uuid := auth.uid();
  v_role text;
  v_sales bigint;
  v_wins bigint;
  v_withdrawals bigint;
  v_tickets integer;
  v_players integer;
begin
  if v_admin is null then raise exception 'NOT_AUTHENTICATED'; end if;
  select role into v_role from public.users where id = v_admin;
  if v_role is distinct from 'admin' then raise exception 'FORBIDDEN'; end if;

  select coalesce(sum(total_xof), 0) into v_sales
  from public.ticket_purchases
  where status = 'completed' and created_at between p_from and p_to;

  select coalesce(sum(amount_xof), 0) into v_wins
  from public.wallet_ledger
  where entry_type = 'scratch_win' and created_at between p_from and p_to;

  select coalesce(sum(amount_xof), 0) into v_withdrawals
  from public.withdrawal_requests
  where status in ('approved', 'paid') and created_at between p_from and p_to;

  select coalesce(sum(quantity), 0) into v_tickets
  from public.ticket_purchases
  where status = 'completed' and created_at between p_from and p_to;

  select count(distinct user_id) into v_players
  from public.ticket_purchases
  where status = 'completed' and created_at between p_from and p_to;

  return jsonb_build_object(
    'from', p_from,
    'to', p_to,
    'gross_sales_xof', v_sales,
    'prizes_paid_xof', v_wins,
    'net_hold_xof', v_sales - v_wins,
    'hold_percent', case when v_sales = 0 then 0
      else round(((v_sales - v_wins)::numeric / v_sales) * 100, 2) end,
    'withdrawals_xof', v_withdrawals,
    'tickets_sold', v_tickets,
    'active_players', v_players
  );
end;
$$;

revoke all on function public.admin_financial_report(timestamptz, timestamptz) from public;
grant execute on function public.admin_financial_report(timestamptz, timestamptz) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.lottery_games enable row level security;
alter table public.ticket_purchases enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.kyc_submissions enable row level security;
alter table public.fraud_events enable row level security;
alter table public.platform_settings enable row level security;

create policy lottery_games_public_read on public.lottery_games
  for select using (is_active = true);

create policy ticket_purchases_own on public.ticket_purchases
  for select using (auth.uid() = user_id);

create policy wallet_ledger_own on public.wallet_ledger
  for select using (auth.uid() = user_id);

create policy kyc_own on public.kyc_submissions
  for select using (
    auth.uid() = user_id
    or exists (select 1 from public.users where id = auth.uid() and role = 'admin')
  );

create policy fraud_admin_read on public.fraud_events
  for select using (
    exists (select 1 from public.users where id = auth.uid() and role = 'admin')
  );

create policy settings_public_read on public.platform_settings
  for select using (true);
