-- ScratchWin launch-ready: tickets, rewards marketplace, withdrawals,
-- payments, referrals, push, QR claims, leaderboard helpers

-- ---------------------------------------------------------------------------
-- reward_catalog (marketplace conversion points → lots)
-- ---------------------------------------------------------------------------
create table if not exists public.reward_catalog (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  type reward_type not null default 'voucher',
  points_cost integer not null check (points_cost > 0),
  value_amount numeric(14,2),
  partner_name text,
  image_url text,
  stock integer not null default 100 check (stock >= 0),
  is_active boolean not null default true,
  country_code text not null default 'BF',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create trigger reward_catalog_updated_at
  before update on public.reward_catalog
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- withdrawal_requests (retraits Mobile Money / validation admin)
-- ---------------------------------------------------------------------------
do $$ begin
  create type withdrawal_status as enum (
    'pending', 'approved', 'rejected', 'paid', 'cancelled'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type payment_provider as enum (
    'orange_money', 'moov_money', 'wave', 'points', 'manual'
  );
exception when duplicate_object then null; end $$;

create table if not exists public.withdrawal_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  amount_points integer not null check (amount_points > 0),
  amount_xof integer not null check (amount_xof > 0),
  provider payment_provider not null,
  phone text not null,
  status withdrawal_status not null default 'pending',
  admin_note text,
  reviewed_by uuid references public.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists withdrawal_requests_user_idx
  on public.withdrawal_requests (user_id, created_at desc);
create index if not exists withdrawal_requests_status_idx
  on public.withdrawal_requests (status);

create trigger withdrawal_requests_updated_at
  before update on public.withdrawal_requests
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- payment_intents (Orange Money / Moov / Wave)
-- ---------------------------------------------------------------------------
do $$ begin
  create type payment_status as enum (
    'created', 'pending', 'succeeded', 'failed', 'cancelled'
  );
exception when duplicate_object then null; end $$;

create table if not exists public.payment_intents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  provider payment_provider not null,
  purpose text not null, -- ticket_pack | withdrawal | marketplace
  amount_xof integer not null check (amount_xof > 0),
  phone text,
  status payment_status not null default 'created',
  external_ref text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists payment_intents_user_idx
  on public.payment_intents (user_id, created_at desc);

create trigger payment_intents_updated_at
  before update on public.payment_intents
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- referrals
-- ---------------------------------------------------------------------------
create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  referrer_id uuid not null references public.users(id) on delete cascade,
  referred_id uuid not null references public.users(id) on delete cascade,
  reward_points integer not null default 50,
  tickets_awarded integer not null default 1,
  created_at timestamptz not null default now(),
  unique (referred_id)
);

create index if not exists referrals_referrer_idx on public.referrals (referrer_id);

-- ---------------------------------------------------------------------------
-- push_tokens
-- ---------------------------------------------------------------------------
create table if not exists public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  token text not null,
  platform text not null check (platform in ('android', 'ios', 'web')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

create trigger push_tokens_updated_at
  before update on public.push_tokens
  for each row execute function public.set_updated_at();

-- ---------------------------------------------------------------------------
-- store_qr_codes (QR magasin → tickets)
-- ---------------------------------------------------------------------------
create table if not exists public.store_qr_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  campaign_id uuid not null references public.campaigns(id) on delete cascade,
  company_id uuid not null references public.companies(id) on delete cascade,
  label text,
  tickets_per_scan integer not null default 1 check (tickets_per_scan > 0),
  max_redemptions integer,
  redemption_count integer not null default 0,
  is_active boolean not null default true,
  expires_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.qr_redemptions (
  id uuid primary key default gen_random_uuid(),
  qr_id uuid not null references public.store_qr_codes(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  tickets_granted integer not null,
  created_at timestamptz not null default now(),
  unique (qr_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Amélioration handle_new_user (profil auto + téléphone)
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_phone text;
  v_code text;
  v_name text;
begin
  v_phone := coalesce(new.phone, new.raw_user_meta_data->>'phone', '');
  v_name := new.raw_user_meta_data->>'full_name';
  v_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.users (id, phone, full_name, referral_code, country_code)
  values (
    new.id,
    nullif(v_phone, ''),
    v_name,
    v_code,
    coalesce(new.raw_user_meta_data->>'country_code', 'BF')
  )
  on conflict (id) do update
    set phone = coalesce(excluded.phone, public.users.phone),
        full_name = coalesce(excluded.full_name, public.users.full_name),
        updated_at = now();

  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- ensure_user_profile (appelable côté client après OTP)
-- ---------------------------------------------------------------------------
create or replace function public.ensure_user_profile(
  p_phone text default null,
  p_full_name text default null,
  p_referral_code text default null
)
returns public.users
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_row public.users%rowtype;
  v_code text;
  v_referrer uuid;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  v_code := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 8));

  insert into public.users (id, phone, full_name, referral_code)
  values (
    v_user_id,
    coalesce(p_phone, ''),
    p_full_name,
    v_code
  )
  on conflict (id) do update
    set phone = case
          when excluded.phone is not null and excluded.phone <> '' then excluded.phone
          else public.users.phone
        end,
        full_name = coalesce(excluded.full_name, public.users.full_name),
        updated_at = now()
  returning * into v_row;

  -- Parrainage à l'inscription (une seule fois)
  if p_referral_code is not null and length(trim(p_referral_code)) > 0 then
    select id into v_referrer
    from public.users
    where upper(referral_code) = upper(trim(p_referral_code))
      and id <> v_user_id
    limit 1;

    if v_referrer is not null and v_row.referred_by is null then
      update public.users
      set referred_by = v_referrer
      where id = v_user_id and referred_by is null;

      insert into public.referrals (referrer_id, referred_id, reward_points, tickets_awarded)
      values (v_referrer, v_user_id, 50, 1)
      on conflict (referred_id) do nothing;

      if found then
        update public.users
        set points_balance = points_balance + 50,
            tickets_available = tickets_available + 1
        where id = v_referrer;

        insert into public.transactions (user_id, type, amount, direction, description)
        values (v_referrer, 'referral_bonus', 50, 'credit', 'Bonus parrainage');
      end if;
    end if;
  end if;

  select * into v_row from public.users where id = v_user_id;
  return v_row;
end;
$$;

revoke all on function public.ensure_user_profile(text, text, text) from public;
grant execute on function public.ensure_user_profile(text, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- claim_campaign_ticket — attribue 1 ticket d'une campagne active
-- ---------------------------------------------------------------------------
create or replace function public.claim_campaign_ticket(p_campaign_id uuid)
returns public.tickets
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_campaign public.campaigns%rowtype;
  v_ticket public.tickets%rowtype;
  v_code text;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  select * into v_campaign
  from public.campaigns
  where id = p_campaign_id
  for update;

  if not found or v_campaign.status <> 'active' then
    raise exception 'CAMPAIGN_NOT_ACTIVE';
  end if;

  if v_campaign.remaining_tickets <= 0 then
    raise exception 'NO_TICKETS_LEFT';
  end if;

  if v_campaign.ends_at is not null and v_campaign.ends_at < now() then
    raise exception 'CAMPAIGN_ENDED';
  end if;

  update public.campaigns
  set remaining_tickets = remaining_tickets - 1
  where id = p_campaign_id
    and remaining_tickets > 0;

  if not found then
    raise exception 'NO_TICKETS_LEFT';
  end if;

  -- Réutiliser un ticket available non assigné, sinon en créer un
  select * into v_ticket
  from public.tickets
  where campaign_id = p_campaign_id
    and status = 'available'
    and user_id is null
  order by created_at
  limit 1
  for update skip locked;

  v_code := 'SW-' || upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 8));

  if found then
    update public.tickets
    set user_id = v_user_id,
        status = 'assigned',
        assigned_at = now(),
        expires_at = now() + interval '7 days',
        code = coalesce(code, v_code)
    where id = v_ticket.id
    returning * into v_ticket;
  else
    insert into public.tickets (
      campaign_id, user_id, code, status, assigned_at, expires_at
    ) values (
      p_campaign_id, v_user_id, v_code, 'assigned', now(), now() + interval '7 days'
    )
    returning * into v_ticket;
  end if;

  update public.users
  set tickets_available = tickets_available + 1
  where id = v_user_id;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id, 'ticket.claim', 'ticket', v_ticket.id,
    jsonb_build_object('campaign_id', p_campaign_id)
  );

  return v_ticket;
end;
$$;

revoke all on function public.claim_campaign_ticket(uuid) from public;
grant execute on function public.claim_campaign_ticket(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- redeem_store_qr — tickets via QR magasin
-- ---------------------------------------------------------------------------
create or replace function public.redeem_store_qr(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_qr public.store_qr_codes%rowtype;
  v_granted integer := 0;
  v_i integer;
  v_ticket public.tickets%rowtype;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  select * into v_qr
  from public.store_qr_codes
  where upper(code) = upper(trim(p_code))
  for update;

  if not found or not v_qr.is_active then
    raise exception 'QR_INVALID';
  end if;

  if v_qr.expires_at is not null and v_qr.expires_at < now() then
    raise exception 'QR_EXPIRED';
  end if;

  if v_qr.max_redemptions is not null
     and v_qr.redemption_count >= v_qr.max_redemptions then
    raise exception 'QR_EXHAUSTED';
  end if;

  if exists (
    select 1 from public.qr_redemptions
    where qr_id = v_qr.id and user_id = v_user_id
  ) then
    raise exception 'QR_ALREADY_USED';
  end if;

  for v_i in 1..v_qr.tickets_per_scan loop
    v_ticket := public.claim_campaign_ticket(v_qr.campaign_id);
    v_granted := v_granted + 1;
  end loop;

  update public.store_qr_codes
  set redemption_count = redemption_count + 1
  where id = v_qr.id;

  insert into public.qr_redemptions (qr_id, user_id, tickets_granted)
  values (v_qr.id, v_user_id, v_granted);

  return jsonb_build_object(
    'tickets_granted', v_granted,
    'campaign_id', v_qr.campaign_id,
    'label', v_qr.label
  );
end;
$$;

revoke all on function public.redeem_store_qr(text) from public;
grant execute on function public.redeem_store_qr(text) to authenticated;

-- ---------------------------------------------------------------------------
-- convert_catalog_item — échange points contre lot catalogue
-- ---------------------------------------------------------------------------
create or replace function public.convert_catalog_item(p_catalog_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_item public.reward_catalog%rowtype;
  v_user public.users%rowtype;
  v_ur_id uuid;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  select * into v_item from public.reward_catalog where id = p_catalog_id for update;
  if not found or not v_item.is_active then
    raise exception 'CATALOG_ITEM_UNAVAILABLE';
  end if;
  if v_item.stock <= 0 then
    raise exception 'OUT_OF_STOCK';
  end if;

  select * into v_user from public.users where id = v_user_id for update;
  if v_user.points_balance < v_item.points_cost then
    raise exception 'INSUFFICIENT_POINTS';
  end if;

  update public.users
  set points_balance = points_balance - v_item.points_cost
  where id = v_user_id;

  update public.reward_catalog
  set stock = stock - 1
  where id = v_item.id;

  insert into public.transactions (
    user_id, type, amount, direction, description, reference_id, metadata
  ) values (
    v_user_id, 'catalog_convert', v_item.points_cost, 'debit',
    format('Conversion · %s', v_item.name), v_item.id,
    jsonb_build_object('catalog_id', v_item.id)
  );

  -- user_rewards nécessite reward_id de campagne ; on logue via metadata transaction
  -- et une entrée withdrawal-like pending pour livraison physique/voucher
  insert into public.withdrawal_requests (
    user_id, amount_points, amount_xof, provider, phone, status, admin_note
  ) values (
    v_user_id,
    v_item.points_cost,
    coalesce(v_item.value_amount, 0)::integer,
    'points',
    v_user.phone,
    'pending',
    format('Conversion catalogue: %s', v_item.name)
  )
  returning id into v_ur_id;

  return jsonb_build_object(
    'ok', true,
    'catalog_id', v_item.id,
    'name', v_item.name,
    'points_spent', v_item.points_cost,
    'request_id', v_ur_id
  );
end;
$$;

revoke all on function public.convert_catalog_item(uuid) from public;
grant execute on function public.convert_catalog_item(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- request_withdrawal — demande de retrait Mobile Money
-- ---------------------------------------------------------------------------
create or replace function public.request_withdrawal(
  p_amount_points integer,
  p_provider payment_provider,
  p_phone text
)
returns public.withdrawal_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_user public.users%rowtype;
  v_xof integer;
  v_row public.withdrawal_requests%rowtype;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;
  if p_amount_points < 100 then
    raise exception 'MIN_WITHDRAWAL_100_POINTS';
  end if;
  if p_provider not in ('orange_money', 'moov_money', 'wave') then
    raise exception 'INVALID_PROVIDER';
  end if;

  select * into v_user from public.users where id = v_user_id for update;
  if v_user.points_balance < p_amount_points then
    raise exception 'INSUFFICIENT_POINTS';
  end if;

  -- Taux : 1 point = 1 XOF (configurable plus tard)
  v_xof := p_amount_points;

  update public.users
  set points_balance = points_balance - p_amount_points
  where id = v_user_id;

  insert into public.transactions (
    user_id, type, amount, direction, description, metadata
  ) values (
    v_user_id, 'withdrawal_hold', p_amount_points, 'debit',
    'Demande de retrait Mobile Money',
    jsonb_build_object('provider', p_provider, 'phone', p_phone)
  );

  insert into public.withdrawal_requests (
    user_id, amount_points, amount_xof, provider, phone, status
  ) values (
    v_user_id, p_amount_points, v_xof, p_provider, p_phone, 'pending'
  )
  returning * into v_row;

  return v_row;
end;
$$;

revoke all on function public.request_withdrawal(integer, payment_provider, text) from public;
grant execute on function public.request_withdrawal(integer, payment_provider, text) to authenticated;

-- ---------------------------------------------------------------------------
-- admin_review_withdrawal
-- ---------------------------------------------------------------------------
create or replace function public.admin_review_withdrawal(
  p_request_id uuid,
  p_approve boolean,
  p_note text default null
)
returns public.withdrawal_requests
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin uuid := auth.uid();
  v_admin_role text;
  v_req public.withdrawal_requests%rowtype;
begin
  if v_admin is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  select role into v_admin_role from public.users where id = v_admin;
  if v_admin_role is distinct from 'admin' then
    raise exception 'FORBIDDEN';
  end if;

  select * into v_req from public.withdrawal_requests where id = p_request_id for update;
  if not found or v_req.status <> 'pending' then
    raise exception 'REQUEST_NOT_PENDING';
  end if;

  if p_approve then
    update public.withdrawal_requests
    set status = 'approved',
        admin_note = p_note,
        reviewed_by = v_admin,
        reviewed_at = now()
    where id = p_request_id
    returning * into v_req;
  else
    update public.users
    set points_balance = points_balance + v_req.amount_points
    where id = v_req.user_id;

    insert into public.transactions (
      user_id, type, amount, direction, description, reference_id
    ) values (
      v_req.user_id, 'withdrawal_refund', v_req.amount_points, 'credit',
      'Retrait refusé — points restitués', v_req.id
    );

    update public.withdrawal_requests
    set status = 'rejected',
        admin_note = p_note,
        reviewed_by = v_admin,
        reviewed_at = now()
    where id = p_request_id
    returning * into v_req;
  end if;

  return v_req;
end;
$$;

revoke all on function public.admin_review_withdrawal(uuid, boolean, text) from public;
grant execute on function public.admin_review_withdrawal(uuid, boolean, text) to authenticated;

-- ---------------------------------------------------------------------------
-- create_payment_intent (stub providers)
-- ---------------------------------------------------------------------------
create or replace function public.create_payment_intent(
  p_provider payment_provider,
  p_purpose text,
  p_amount_xof integer,
  p_phone text default null,
  p_metadata jsonb default '{}'::jsonb
)
returns public.payment_intents
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_row public.payment_intents%rowtype;
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;
  if p_amount_xof <= 0 then
    raise exception 'INVALID_AMOUNT';
  end if;

  insert into public.payment_intents (
    user_id, provider, purpose, amount_xof, phone, status, external_ref, metadata
  ) values (
    v_user_id, p_provider, p_purpose, p_amount_xof, p_phone, 'pending',
    'SWPAY-' || upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 10)),
    coalesce(p_metadata, '{}'::jsonb)
  )
  returning * into v_row;

  insert into public.audit_logs (actor_id, action, entity_type, entity_id, payload)
  values (
    v_user_id, 'payment.create', 'payment_intent', v_row.id,
    jsonb_build_object('provider', p_provider, 'amount', p_amount_xof)
  );

  return v_row;
end;
$$;

revoke all on function public.create_payment_intent(payment_provider, text, integer, text, jsonb) from public;
grant execute on function public.create_payment_intent(payment_provider, text, integer, text, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- company: create campaign + reward + stats
-- ---------------------------------------------------------------------------
create or replace function public.company_create_campaign(
  p_company_id uuid,
  p_title text,
  p_description text,
  p_total_tickets integer,
  p_no_win_weight numeric default 30,
  p_starts_at timestamptz default now(),
  p_ends_at timestamptz default null
)
returns public.campaigns
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.campaigns%rowtype;
begin
  if not public.is_company_admin(p_company_id) then
    raise exception 'FORBIDDEN';
  end if;

  insert into public.campaigns (
    company_id, title, description, total_tickets, remaining_tickets,
    status, no_win_weight, starts_at, ends_at
  ) values (
    p_company_id, p_title, p_description, p_total_tickets, p_total_tickets,
    'draft', p_no_win_weight, p_starts_at, p_ends_at
  )
  returning * into v_row;

  return v_row;
end;
$$;

revoke all on function public.company_create_campaign(uuid, text, text, integer, numeric, timestamptz, timestamptz) from public;
grant execute on function public.company_create_campaign(uuid, text, text, integer, numeric, timestamptz, timestamptz) to authenticated;

create or replace function public.company_add_reward(
  p_campaign_id uuid,
  p_name text,
  p_type reward_type,
  p_quantity integer,
  p_weight numeric,
  p_value_amount numeric default null,
  p_value_points integer default null,
  p_partner_name text default null
)
returns public.rewards
language plpgsql
security definer
set search_path = public
as $$
declare
  v_company uuid;
  v_row public.rewards%rowtype;
begin
  select company_id into v_company from public.campaigns where id = p_campaign_id;
  if v_company is null or not public.is_company_admin(v_company) then
    raise exception 'FORBIDDEN';
  end if;

  insert into public.rewards (
    campaign_id, name, type, quantity_total, quantity_remaining,
    probability_weight, value_amount, value_points, partner_name
  ) values (
    p_campaign_id, p_name, p_type, p_quantity, p_quantity,
    p_weight, p_value_amount, p_value_points, p_partner_name
  )
  returning * into v_row;

  return v_row;
end;
$$;

revoke all on function public.company_add_reward(uuid, text, reward_type, integer, numeric, numeric, integer, text) from public;
grant execute on function public.company_add_reward(uuid, text, reward_type, integer, numeric, numeric, integer, text) to authenticated;

create or replace function public.company_campaign_stats(p_campaign_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_company uuid;
  v_total integer;
  v_scratched integer;
  v_wins integer;
  v_remaining integer;
begin
  select company_id, remaining_tickets into v_company, v_remaining
  from public.campaigns where id = p_campaign_id;

  if v_company is null or not public.is_company_admin(v_company) then
    raise exception 'FORBIDDEN';
  end if;

  select count(*) into v_total from public.tickets where campaign_id = p_campaign_id;
  select count(*) into v_scratched
  from public.tickets where campaign_id = p_campaign_id and status = 'scratched';
  select count(*) into v_wins
  from public.tickets
  where campaign_id = p_campaign_id and status = 'scratched' and is_winner = true;

  return jsonb_build_object(
    'campaign_id', p_campaign_id,
    'tickets_total', v_total,
    'tickets_scratched', v_scratched,
    'tickets_won', v_wins,
    'win_rate', case when v_scratched = 0 then 0
                     else round((v_wins::numeric / v_scratched) * 100, 2) end,
    'remaining_tickets', v_remaining
  );
end;
$$;

revoke all on function public.company_campaign_stats(uuid) from public;
grant execute on function public.company_campaign_stats(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- leaderboard view
-- ---------------------------------------------------------------------------
create or replace view public.leaderboard as
select
  id,
  coalesce(full_name, phone) as display_name,
  points_balance,
  rank() over (order by points_balance desc, created_at asc) as rank
from public.users
where points_balance > 0
order by points_balance desc
limit 100;

grant select on public.leaderboard to authenticated, anon;

-- ---------------------------------------------------------------------------
-- RLS nouvelles tables
-- ---------------------------------------------------------------------------
alter table public.reward_catalog enable row level security;
alter table public.withdrawal_requests enable row level security;
alter table public.payment_intents enable row level security;
alter table public.referrals enable row level security;
alter table public.push_tokens enable row level security;
alter table public.store_qr_codes enable row level security;
alter table public.qr_redemptions enable row level security;

create policy reward_catalog_public_read on public.reward_catalog
  for select using (is_active = true);

create policy withdrawal_select_own on public.withdrawal_requests
  for select using (
    auth.uid() = user_id
    or exists (select 1 from public.users where id = auth.uid() and role = 'admin')
  );

create policy payment_select_own on public.payment_intents
  for select using (auth.uid() = user_id);

create policy referrals_select_own on public.referrals
  for select using (auth.uid() = referrer_id or auth.uid() = referred_id);

create policy push_tokens_own on public.push_tokens
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy store_qr_public_read on public.store_qr_codes
  for select using (is_active = true);

create policy qr_redemptions_own on public.qr_redemptions
  for select using (auth.uid() = user_id);

-- remaining_tickets est décrémenté à l'attribution (claim), plus au scratch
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

  -- NOTE: remaining_tickets décrémenté à l'attribution, pas ici

  if v_is_winner then
    insert into public.user_rewards (user_id, reward_id, ticket_id, status)
    values (
      v_user_id, v_reward.id, v_ticket.id,
      case when v_reward.type = 'points' then 'credited' else 'pending' end
    );

    if v_reward.type = 'points' and coalesce(v_reward.value_points, 0) > 0 then
      v_points := v_reward.value_points;
      update public.users set points_balance = points_balance + v_points where id = v_user_id;
      insert into public.transactions (user_id, type, amount, direction, description, reference_id)
      values (v_user_id, 'scratch_win_points', v_points, 'credit',
              format('Gain ticket %s', v_ticket.code), v_ticket.id);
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
    jsonb_build_object('is_winner', v_is_winner,
      'reward_id', case when v_is_winner then v_reward.id else null end, 'roll', v_roll)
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
