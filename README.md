# Cross-tenant leak demo (Postgres / Supabase RLS)

A runnable reproduction of the most common multi-tenant bug in AI-generated apps:
**RLS enabled, policies permissive, tenants separated only in the UI.**

Run it, watch tenant A read tenant B's customers, apply the fix, watch it stop.

## Requirements

- Docker
- `psql` (the Postgres client)

## Run

```bash
./run.sh
```

It starts a throwaway `postgres:16-alpine` container on port 55432, applies the schema, runs the probe, applies the fix, and re-runs the probe. The container is removed on exit.

## What you should see

**Before the fix** — logged in as the owner of Acme Studio (tenant A):

```
              tenant_id               |           name            |             email
--------------------------------------+---------------------------+--------------------------------
 11111111-1111-1111-1111-111111111111 | Acme Retail Ltd           | billing@acme-retail.test
 22222222-2222-2222-2222-222222222222 | Northwind Patient Records | accounts@northwind-dental.test
(2 rows)

 visible_customers | visible_invoices
-------------------+------------------
                 2 |                2
```

Northwind Dental is a different company. Tenant A can read its customer list.

**After the fix** — same user, same query:

```
       name       |          email
------------------+--------------------------
 Acme Retail Ltd | billing@acme-retail.test
(1 row)

 visible_customers | visible_invoices
-------------------+------------------
                 1 |                1
```

And a cross-tenant write is rejected by the database:

```
ERROR: new row violates row-level security policy for table "customers"
```

## Files

| File | Purpose |
|---|---|
| `01-schema-and-leak.sql` | Supabase-style schema, `auth.jwt()` shim, permissive `using (true)` policy, two seeded tenants |
| `02-probe-leak.sql` | Logs in as tenant A and counts what is visible |
| `03-fix.sql` | Replaces the permissive policy with membership-scoped policies for select/insert/update/delete |
| `04-verify.sql` | Regression test: both tenants isolated, cross-tenant insert blocked |
| `proof-output.txt` | Captured output of a real run |

## Why this is faithful to Supabase

`auth.jwt()` and `auth.uid()` read `request.jwt.claims`, exactly as Supabase does. The `authenticated` role and grants mirror the platform. Nothing about the behaviour is simulated — the leak and the fix are enforced by Postgres RLS itself.

## Reuse it in a real project

1. Copy `03-fix.sql` into `supabase/migrations/`.
2. Rename `app_current_tenants()` to match your membership table.
3. Run `04-verify.sql` against staging; wire it into CI so a future policy change cannot silently re-open the leak.
