-- ============================================================
--  DEMO 01 — the mistake
--  A multi-tenant schema with RLS enabled but permissive policies.
--  This is the exact shape produced by most Lovable / Bolt /
--  Replit + Supabase scaffolds.
-- ============================================================

drop schema if exists auth cascade;
drop table if exists invoices, customers, memberships, tenants cascade;

-- ---------- Supabase auth shim (same semantics as the real one) ----------
create schema auth;

create or replace function auth.jwt() returns jsonb
language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb
$$;

create or replace function auth.uid() returns uuid
language sql stable as $$
  select nullif(auth.jwt() ->> 'sub', '')::uuid
$$;

-- ---------- roles used by Supabase ----------
do $$ begin
  if not exists (select 1 from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
end $$;

-- ---------- tenant model ----------
create table tenants (
  id   uuid primary key,
  name text not null
);

create table memberships (
  user_id   uuid not null,
  tenant_id uuid not null references tenants(id) on delete cascade,
  role      text not null default 'member',
  primary key (user_id, tenant_id)
);

create table customers (
  id        uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references tenants(id) on delete cascade,
  name      text not null,
  email     text not null,
  created_at timestamptz not null default now()
);

create table invoices (
  id          uuid primary key default gen_random_uuid(),
  tenant_id   uuid not null references tenants(id) on delete cascade,
  customer_id uuid not null references customers(id) on delete cascade,
  total_cents int  not null check (total_cents >= 0),
  status      text not null default 'draft',
  created_at  timestamptz not null default now()
);

create index on customers (tenant_id);
create index on invoices (tenant_id);

-- ---------- RLS is ON ... ----------
alter table customers enable row level security;
alter table invoices  enable row level security;

-- ---------- ... but the policy is a no-op ----------
create policy "Enable all for authenticated users"
  on customers for all
  to authenticated
  using (true)
  with check (true);

create policy "Enable all for authenticated users"
  on invoices for all
  to authenticated
  using (true)
  with check (true);

-- ---------- seed: two tenants, two users ----------
insert into tenants (id, name) values
  ('11111111-1111-1111-1111-111111111111', 'Acme Studio'),
  ('22222222-2222-2222-2222-222222222222', 'Northwind Dental');

insert into memberships (user_id, tenant_id, role) values
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'owner'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '22222222-2222-2222-2222-222222222222', 'owner');

insert into customers (id, tenant_id, name, email) values
  ('c0000000-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111',
   'Acme Retail Ltd', 'billing@acme-retail.test'),
  ('c0000000-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222',
   'Northwind Patient Records', 'accounts@northwind-dental.test');

insert into invoices (tenant_id, customer_id, total_cents, status) values
  ('11111111-1111-1111-1111-111111111111', 'c0000000-0000-0000-0000-000000000001', 129900, 'paid'),
  ('22222222-2222-2222-2222-222222222222', 'c0000000-0000-0000-0000-000000000002', 480000, 'sent');


grant usage on schema public, auth to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant execute on all functions in schema auth to authenticated;
