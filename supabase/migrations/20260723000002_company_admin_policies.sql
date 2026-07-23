-- Policies admin entreprises

create or replace function public.is_company_admin(p_company_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.companies c
    join public.users u on u.id = auth.uid()
    where c.id = p_company_id
      and (
        c.owner_user_id = auth.uid()
        or u.role in ('company_admin', 'admin')
      )
  );
$$;

create policy campaigns_admin_write on public.campaigns
  for all using (public.is_company_admin(company_id))
  with check (public.is_company_admin(company_id));

create policy rewards_admin_write on public.rewards
  for all using (
    public.is_company_admin(
      (select c.company_id from public.campaigns c where c.id = rewards.campaign_id)
    )
  )
  with check (
    public.is_company_admin(
      (select c.company_id from public.campaigns c where c.id = rewards.campaign_id)
    )
  );

create policy companies_admin_update on public.companies
  for update using (
    owner_user_id = auth.uid()
    or exists (
      select 1 from public.users where id = auth.uid() and role = 'admin'
    )
  );
