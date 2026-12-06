# Supabase schema deployment

The canonical remote application schema lives in `supabase/migrations/`. Drift (schema v9) remains the canonical application-data model; do not restore the retired `spec/supabase_schema.sql`.

## Verify locally

Docker Desktop must be running, then from the repository root:

```powershell
npx --yes supabase start
npx --yes supabase db reset
npx --yes supabase test db
```

`db reset` proves the migration can build a clean local project. `test db` runs the pgTAP suite under `supabase/tests/database/`.

## Apply to the real Supabase project

Authenticate and link the repository to the intended project before pushing. Never commit an access token, database password, OAuth client secret, service-role key, or `sb_secret_...` value.

```powershell
npx --yes supabase login
npx --yes supabase link --project-ref YOUR_PROJECT_REF
npx --yes supabase db push --remote --dry-run
npx --yes supabase db push --remote
```

Review the dry-run before the final push. Do not run destructive pgTAP fixtures against production.

`--remote` is required. Since late 2026 the CLI that `npx` fetches targets the local Docker stack by default, even when the repository is linked: without the flag the command prints `Target: local stack (127.0.0.1:54322)` and, with Docker stopped, fails with `ECONNREFUSED 127.0.0.1:54322`. That failure is harmless (nothing reached the real project), but a running local stack would make a plain `db push` silently apply to local instead. Check that the `Target:` line names the real project before the final push.

## Deploy order: migration before the app build

Push every new migration to the real project **before** installing an app build that depends on it. The sync remote upserts whole rows, so a build that sends a column the project does not have yet gets every row of that table rejected (PostgREST: column not found). Rejected rows stay `sync_pending` on the device and go up on the next sync after the migration lands, so nothing is lost, but sync shows an error until then.

The other direction is safe: an older build that does not know a new column simply leaves it out of its upserts, and PostgREST only updates the columns it is sent, so the stored value survives.

| Migration | Needed by | Column |
| --- | --- | --- |
| `20260929000100_phase2_foundation.sql` | Drift v7 (sync/RLS) | all application tables |
| `20261206000100_subscription_icon.sql` | Drift v8 (pop-bento ticket 10) | `subscriptions.icon text null` |
| `20261206000200_reminders_and_last_billed.sql` | Drift v9 (notification ticket 02) | `events.reminder_minutes integer default 15` (null or 1–1440), `events.alarm boolean not null default false`, `subscriptions.reminder_days integer default 1` (null or 0–30), `subscriptions.last_billed_date date null` |
