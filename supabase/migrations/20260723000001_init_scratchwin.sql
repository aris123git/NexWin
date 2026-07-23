-- ScratchWin — schéma initial
-- Tables: users, companies, campaigns, rewards, tickets,
--         user_rewards, transactions, scratch_history, audit_logs

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
do $$ begin
  create type ticket_status as enum (
    'available', 'assigned', 'scratched', 'expired', 'voided'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type campaign_status as enum (
    'draft', 'active', 'paused', 'ended'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type reward_type as enum (
    'points', 'airtime', 'voucher', 'discount', 'physicalGift', 'promoLot'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type user_reward_status as enum (
    'pending', 'credited', 'claimed', 'expired', 'cancelled'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type transaction_direction as enum ('credit', 'debit');
exception when duplicate_object then null; end $$;

-- ---------------------------------------------------------------------------
-- companies
-- ---------------------------------------------------------------------------
create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  logo_url text,
  country_code text not null default 'BF',
  city text,
  category text,
  description text,
  is_verified boolean not null default false,
  is_partner boolean not null default false,
  owner_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- users (profil applicatif, lié à auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  phone text not null unique,
  full_name text,
  avatar_url text,
  points_balance integer not null default 0 check (points_balance >= 0),
  tickets_available integer not null default 0 check (tickets_available >= 0),
  referral_code text unique,
  referred_by uuid references public.users(id) on delete set null,
  country_code text not null default 'BF',
  role text not null default 'user' check (role in ('user', 'company_admin', 'admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists users_phone_idx on public.users (phone);
create index if not exists users_referral_code_idx on public.users (referral_code);

-- ---------------------------------------------------------------------------
-- campaigns
-- ---------------------------------------------------------------------------
create table if not exists public.campaigns (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  title text not null,
  description text,
  cover_url text,
  total_tickets integer not null check (total_tickets > 0),
  remaining_tickets integer not null check (remaining_tickets >= 0),
  status campaign_status not null default 'draft',
  -- poids résiduel pour "pas de gain" (anti-fraude / contrôle économique)
  no_win_weight numeric(10,4) not null default 30 check (no_win_weight >= 0),
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint campaigns_remaining_lte_total
    check (remaining_tickets <= total_tickets)
);

create index if not exists campaigns_company_idx on public.campaigns (company_id);
create index if not exists campaigns_status_idx on public.campaigns (status);

-- ---------------------------------------------------------------------------
-- rewards (lots d'une campagne)
-- ---------------------------------------------------------------------------
create table if not exists public.rewards (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.campaigns(id) on delete cascade,
  name text not null,
  description text,
  type reward_type not null,
  quantity_total integer not null check (quantity_total >= 0),
  quantity_remaining integer not null check (quantity_remaining >= 0),
  probability_weight numeric(10,4) not null check (probability_weight >= 0),
  value_amount numeric(14,2),
  value_points integer,
  image_url text,
  partner_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint rewards_remaining_lte_total
    check (quantity_remaining <= quantity_total)
);

create index if not exists rewards_campaign_idx on public.rewards (campaign_id);

-- ---------------------------------------------------------------------------
-- tickets
-- ---------------------------------------------------------------------------
create table if not exists public.tickets (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.campaigns(id) on delete cascade,
  user_id uuid references public.users(id) on delete set null,
  code text not null unique,
  status ticket_status not null default 'available',
  reward_id uuid references public.rewards(id) on delete set null,
  is_winner boolean,
  -- hash de révélation pré-commitée optionnelle (commit-reveal)
  outcome_commit text,
  assigned_at timestamptz,
  scratched_at timestamptz,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint tickets_scratched_once check (
    (status = 'scratched' and scratched_at is not null)
    or (status <> 'scratched' and scratched_at is null)
  )
);

create index if not exists tickets_user_status_idx
  on public.tickets (user_id, status);
create index if not exists tickets_campaign_idx on public.tickets (campaign_id);
create unique index if not exists tickets_one_scratch_idx
  on public.tickets (id) where status = 'scratched';

-- ---------------------------------------------------------------------------
-- user_rewards
-- ---------------------------------------------------------------------------
create table if not exists public.user_rewards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  reward_id uuid not null references public.rewards(id) on delete restrict,
  ticket_id uuid references public.tickets(id) on delete set null,
  status user_reward_status not null default 'pending',
  claimed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists user_rewards_user_idx on public.user_rewards (user_id);

-- ---------------------------------------------------------------------------
-- transactions (wallet points / conversions)
-- ---------------------------------------------------------------------------
create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  type text not null,
  amount integer not null check (amount > 0),
  direction transaction_direction not null,
  description text,
  reference_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists transactions_user_idx
  on public.transactions (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- scratch_history
-- ---------------------------------------------------------------------------
create table if not exists public.scratch_history (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  campaign_id uuid not null references public.campaigns(id) on delete cascade,
  is_winner boolean not null,
  reward_id uuid references public.rewards(id) on delete set null,
  campaign_title text,
  reward_name text,
  client_meta jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists scratch_history_user_idx
  on public.scratch_history (user_id, created_at desc);

-- ---------------------------------------------------------------------------
-- audit_logs (anti-fraude)
-- ---------------------------------------------------------------------------
create table if not exists public.audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid,
  action text not null,
  entity_type text,
  entity_id uuid,
  ip inet,
  user_agent text,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists audit_logs_action_idx
  on public.audit_logs (action, created_at desc);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger users_updated_at
  before update on public.users
  for each row execute function public.set_updated_at();

create trigger companies_updated_at
  before update on public.companies
  for each row execute function public.set_updated_at();

create trigger campaigns_updated_at
  before update on public.campaigns
  for each row execute function public.set_updated_at();

create trigger rewards_updated_at
  before update on public.rewards
  for each row execute function public.set_updated_at();

create trigger tickets_updated_at
  before update on public.tickets
  for each row execute function public.set_updated_at();

-- Création auto du profil à l'inscription auth
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_phone text;
  v_code text;
begin
  v_phone := coalesce(new.phone, new.raw_user_meta_data->>'phone', '');
  v_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.users (id, phone, referral_code)
  values (new.id, nullif(v_phone, ''), v_code)
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Tirage sécurisé côté serveur (jamais côté client)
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
  v_reward_json jsonb := null;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED' using errcode = 'P0001';
  end if;

  -- Verrouillage pessimiste du ticket (anti double-grattage)
  select * into v_ticket
  from public.tickets
  where id = p_ticket_id
  for update;

  if not found then
    raise exception 'TICKET_NOT_FOUND' using errcode = 'P0002';
  end if;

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

  select * into v_campaign
  from public.campaigns
  where id = v_ticket.campaign_id
  for update;

  if v_campaign.status <> 'active' then
    raise exception 'CAMPAIGN_NOT_ACTIVE' using errcode = 'P0007';
  end if;

  -- Somme des poids des lots encore en stock + poids "pas de gain"
  select coalesce(sum(probability_weight), 0) + v_campaign.no_win_weight
    into v_total_weight
  from public.rewards
  where campaign_id = v_campaign.id
    and quantity_remaining > 0
    and probability_weight > 0;

  if v_total_weight <= 0 then
    raise exception 'NO_REWARDS_CONFIGURED' using errcode = 'P0008';
  end if;

  -- Aléa cryptographique serveur
  v_roll := (get_byte(gen_random_bytes(4), 0)::numeric
           + get_byte(gen_random_bytes(4), 1)::numeric * 256
           + get_byte(gen_random_bytes(4), 2)::numeric * 65536
           + get_byte(gen_random_bytes(4), 3)::numeric * 16777216)
           / 4294967296.0;

  -- Tirage pondéré parmi les lots disponibles
  for v_reward in
    select *
    from public.rewards
    where campaign_id = v_campaign.id
      and quantity_remaining > 0
      and probability_weight > 0
    order by id
    for update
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
    where id = v_reward.id
      and quantity_remaining > 0;

    if not found then
      -- Course rare : lot épuisé entre-temps → considéré comme perdant
      v_is_winner := false;
      v_reward := null;
    end if;
  end if;

  update public.tickets
  set
    status = 'scratched',
    scratched_at = now(),
    is_winner = v_is_winner,
    reward_id = case when v_is_winner then v_reward.id else null end
  where id = v_ticket.id
    and status in ('assigned', 'available');

  if not found then
    raise exception 'TICKET_ALREADY_SCRATCHED' using errcode = 'P0004';
  end if;

  update public.users
  set tickets_available = greatest(tickets_available - 1, 0)
  where id = v_user_id;

  update public.campaigns
  set remaining_tickets = greatest(remaining_tickets - 1, 0)
  where id = v_campaign.id;

  if v_is_winner then
    insert into public.user_rewards (user_id, reward_id, ticket_id, status)
    values (
      v_user_id,
      v_reward.id,
      v_ticket.id,
      case when v_reward.type = 'points' then 'credited' else 'pending' end
    );

    if v_reward.type = 'points' and coalesce(v_reward.value_points, 0) > 0 then
      v_points := v_reward.value_points;

      update public.users
      set points_balance = points_balance + v_points
      where id = v_user_id;

      insert into public.transactions (
        user_id, type, amount, direction, description, reference_id
      ) values (
        v_user_id,
        'scratch_win_points',
        v_points,
        'credit',
        format('Gain ticket %s', v_ticket.code),
        v_ticket.id
      );
    end if;

    v_reward_json := jsonb_build_object(
      'id', v_reward.id,
      'campaign_id', v_reward.campaign_id,
      'name', v_reward.name,
      'description', v_reward.description,
      'type', v_reward.type,
      'quantity_total', v_reward.quantity_total,
      'quantity_remaining', v_reward.quantity_remaining - 1,
      'probability_weight', v_reward.probability_weight,
      'value_amount', v_reward.value_amount,
      'value_points', v_reward.value_points,
      'image_url', v_reward.image_url,
      'partner_name', v_reward.partner_name
    );
  end if;

  insert into public.scratch_history (
    ticket_id, user_id, campaign_id, is_winner, reward_id,
    campaign_title, reward_name, client_meta
  ) values (
    v_ticket.id,
    v_user_id,
    v_campaign.id,
    v_is_winner,
    case when v_is_winner then v_reward.id else null end,
    v_campaign.title,
    case when v_is_winner then v_reward.name else null end,
    coalesce(p_client_meta, '{}'::jsonb)
  );

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id,
    'ticket.scratch',
    'ticket',
    v_ticket.id,
    jsonb_build_object(
      'is_winner', v_is_winner,
      'reward_id', case when v_is_winner then v_reward.id else null end,
      'roll', v_roll
    )
  );

  return jsonb_build_object(
    'ticket_id', v_ticket.id,
    'is_winner', v_is_winner,
    'reward', v_reward_json,
    'points_awarded', v_points,
    'message', case
      when v_is_winner then format('Félicitations ! Vous avez gagné %s', v_reward.name)
      else 'Pas de gain cette fois — retentez votre chance !'
    end
  );
end;
$$;

revoke all on function public.scratch_ticket_secure(uuid, jsonb) from public;
grant execute on function public.scratch_ticket_secure(uuid, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.users enable row level security;
alter table public.companies enable row level security;
alter table public.campaigns enable row level security;
alter table public.rewards enable row level security;
alter table public.tickets enable row level security;
alter table public.user_rewards enable row level security;
alter table public.transactions enable row level security;
alter table public.scratch_history enable row level security;
alter table public.audit_logs enable row level security;

-- users
create policy users_select_own on public.users
  for select using (auth.uid() = id);
create policy users_update_own on public.users
  for update using (auth.uid() = id);

-- companies / partners lisibles
create policy companies_public_read on public.companies
  for select using (true);

-- campagnes actives lisibles
create policy campaigns_public_read on public.campaigns
  for select using (status = 'active' or true);

-- lots lisibles (sans exposer le stock restant côté admin via vue dédiée si besoin)
create policy rewards_public_read on public.rewards
  for select using (true);

-- tickets : uniquement les siens
create policy tickets_select_own on public.tickets
  for select using (auth.uid() = user_id);
-- pas d'insert/update client direct — tout passe par RPC sécurisée / service role

-- user_rewards
create policy user_rewards_select_own on public.user_rewards
  for select using (auth.uid() = user_id);

-- transactions
create policy transactions_select_own on public.transactions
  for select using (auth.uid() = user_id);

-- scratch_history
create policy scratch_history_select_own on public.scratch_history
  for select using (auth.uid() = user_id);

-- audit_logs : admin only (pas de policy user = inaccessible)
