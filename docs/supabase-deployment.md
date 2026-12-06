# Supabase schema deployment

The canonical remote application schema lives in `supabase/migrations/`. Drift (schema v8) remains the canonical application-data model; do not restore the retired `spec/supabase_schema.sql`.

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
npx --yes supabase db push --dry-run
npx --yes supabase db push
```

Review the dry-run before the final push. Do not run destructive pgTAP fixtures against production.

## Deploy order: migration before the app build

Push every new migration to the real project **before** installing an app build that depends on it. The sync remote upserts whole rows, so a build that sends a column the project does not have yet gets every row of that table rejected (PostgREST: column not found). Rejected rows stay `sync_pending` on the device and go up on the next sync after the migration lands, so nothing is lost, but sync shows an error until then.

The other direction is safe: an older build that does not know a new column simply leaves it out of its upserts, and PostgREST only updates the columns it is sent, so the stored value survives.

| Migration | Needed by | Column |
| --- | --- | --- |
| `20260929000100_phase2_foundation.sql` | Drift v7 (sync/RLS) | all application tables |
| `20261206000100_subscription_icon.sql` | Drift v8 (pop-bento ticket 10) | `subscriptions.icon text null` |
