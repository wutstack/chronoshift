# Supabase schema deployment

The canonical remote application schema lives in `supabase/migrations/`. Drift v7 remains the canonical application-data model; do not restore the retired `spec/supabase_schema.sql`.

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
