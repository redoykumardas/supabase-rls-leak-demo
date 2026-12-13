-- ============================================================
--  DEMO 03 — the fix
--  Replace the permissive policy with membership-scoped policies.
--  No application code changes required: the database enforces it.
-- ============================================================

drop policy if exists "Enable all for authenticated users" on customers;
drop policy if exists "Enable all for authenticated users" on invoices;

-- memberships should not be readable across tenants either
alter table memberships enable row level security;

drop policy if exists memberships_self on memberships;
create policy memberships_self on memberships
  for select to authenticated
  using (user_id = auth.uid());

-- helper: tenants the current user belongs to
create or replace function app_current_tenants()
returns setof uuid
language sql stable security definer set search_path = public as $$
  select tenant_id from memberships where user_id = auth.uid()
$$;

grant execute on function app_current_tenants() to authenticated;

-- ---------- customers ----------
create policy customers_select on customers
  for select to authenticated
  using (tenant_id in (select app_current_tenants()));

create policy customers_insert on customers
  for insert to authenticated
  with check (tenant_id in (select app_current_tenants()));

create policy customers_update on customers
  for update to authenticated
  using (tenant_id in (select app_current_tenants()))
  with check (tenant_id in (select app_current_tenants()));

create policy customers_delete on customers
  for delete to authenticated
  using (tenant_id in (select app_current_tenants()));

-- ---------- invoices ----------
create policy invoices_select on invoices
  for select to authenticated
  using (tenant_id in (select app_current_tenants()));

create policy invoices_insert on invoices
  for insert to authenticated
  with check (tenant_id in (select app_current_tenants()));

create policy invoices_update on invoices
  for update to authenticated
  using (tenant_id in (select app_current_tenants()))
  with check (tenant_id in (select app_current_tenants()));

create policy invoices_delete on invoices
  for delete to authenticated
  using (tenant_id in (select app_current_tenants()));
