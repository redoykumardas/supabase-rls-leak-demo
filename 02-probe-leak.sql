-- ============================================================
--  DEMO 02 — the proof
--  Log in as the owner of tenant A and count what is visible.
--  Expected BEFORE the fix: 2 customers, 2 invoices (one of them
--  belongs to a different company).
-- ============================================================

\echo '=== Identity: user of Acme Studio (tenant A) ==='
set request.jwt.claims = '{"sub":"aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa","role":"authenticated"}';
set role authenticated;

select tenant_id, name, email
from customers
order by name;

select count(*) as visible_customers from customers;
select count(*) as visible_invoices  from invoices;

\echo '=== Cross-tenant rows returned above? If yes, the app is leaking. ==='
reset role;
