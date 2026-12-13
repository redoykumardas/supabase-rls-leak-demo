-- ============================================================
--  DEMO 04 — the regression test
--  Run after the fix. Both tenants must see only their own rows.
--  This file is what a client can keep in CI forever.
-- ============================================================

\echo ''
\echo '=== Tenant A (Acme Studio) after fix ==='
set request.jwt.claims = '{"sub":"aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa","role":"authenticated"}';
set role authenticated;
select name, email from customers order by name;
select count(*) as visible_customers from customers;
select count(*) as visible_invoices from invoices;
reset role;

\echo ''
\echo '=== Tenant B (Northwind Dental) after fix ==='
set request.jwt.claims = '{"sub":"bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb","role":"authenticated"}';
set role authenticated;
select name, email from customers order by name;
select count(*) as visible_customers from customers;
select count(*) as visible_invoices from invoices;
reset role;

\echo ''
\echo '=== write attempt across tenants (must fail) ==='
set request.jwt.claims = '{"sub":"aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa","role":"authenticated"}';
set role authenticated;
insert into customers (tenant_id, name, email)
values ('22222222-2222-2222-2222-222222222222', 'Injected by tenant A', 'x@evil.test');
reset role;
