# Ticket 02 — Android smoke / manual verification

Ticket: `02-supabase-schema-rls-pgtap.md`

**Test date:** 2026-09-29

## Result summary

| Verification | Mode | Result |
| --- | --- | --- |
| Scenario A — Android startup regression sanity | Manual, physical Android | **[x] PASS** |
| Scenario B — Existing real Google sign-in regression sanity | Manual, physical Android | **[x] PASS** |
| Scenario C — Ticket 02 database acceptance | Local Supabase / automated pgTAP, manually invoked | **[x] PASS — 40/40** |
| RLS/LWW/FK/RPC boundary regressions | Automated-only; Android manual N/A in Ticket 02 | **[x] PASS** |
| Destructive fault injection on production device/project | Manual N/A — must not be performed | **[x] N/A** |

## Scope decision

Ticket 02 is a server-foundation ticket. At this point in the ticket sequence the Android app does **not** have `SyncRemote`, direct application-table Supabase reads/writes, the "ซิงก์ตอนนี้" flow, or Delete Account UI/RPC wiring. Those arrive in later tickets (03/04 and 09).

Therefore there is **no Android tap-through smoke test that can prove Ticket 02's schema, RLS, LWW, cross-owner FK, or `delete_my_account()` behavior through the app UI**. Creating/editing data in the current Android app still exercises local Drift, not the remote application tables. Do not mark Ticket 02 failed because a Project created on Android does not appear in Supabase yet; cloud sync is not implemented in this ticket.

Ticket 02 manual verification is consequently split into:
1. a short Android regression sanity check for the already-existing Auth/config path, and
2. database acceptance checks that must be run against local Supabase and are already automated by pgTAP.

Full real-device cloud smoke is deferred to Ticket 03/04 (sync) and Ticket 09 (Delete Account).

## Prerequisites / configuration

For the Android sanity check:

- A physical Android device supported by the existing Auth ticket.
- A ChronoShift Android build using the same Auth configuration that already passed the Auth smoke test:
  - `SUPABASE_URL`
  - `SUPABASE_PUBLISHABLE_KEY`
  - `GOOGLE_WEB_CLIENT_ID`
- Supabase Google provider and Android Google OAuth configuration must already be valid per the Auth smoke checklist. Ticket 02 adds no new Android OAuth configuration.
- Network connectivity is required only for the Google sign-in sanity scenario.
- Use a disposable/test Google account. Do not use a production account whose data matters.

For Ticket 02 database acceptance:

- Docker Desktop running only while local Supabase tests are executed.
- Supabase CLI compatible with the repository configuration.
- Run from the repository root.
- Canonical migration: `supabase/migrations/20260929000100_phase2_foundation.sql`.
- pgTAP suite: `supabase/tests/database/phase2_foundation.test.sql`.

Do **not** point destructive/fault-injection commands at a production Supabase project.

## Scenario A — Android startup regression sanity — [x] PASS

### Prepare

1. Install the current Android build configured with the existing Supabase/Auth values.
2. Start from a device state where ChronoShift can open normally. Either Guest or an existing test User session is acceptable.
3. No local Supabase/Docker setup is required on the phone for this scenario.

### Steps on the physical Android device

1. Launch ChronoShift.
2. Wait for startup/session resolution to finish.
3. Navigate to Settings.
4. Confirm the Account area renders.
5. Navigate back to the normal app shell/Space.
6. Open at least one existing data surface (for example Projects/Tasks as available in the current UI).

### Expected result

- App starts without a crash caused by Ticket 02 changes.
- Guest-first/session-restored behavior remains as defined by the Auth implementation.
- Settings Account area renders.
- Existing local Drift-backed screens remain usable.
- There is no requirement for a "ซิงก์ตอนนี้" control in Ticket 02.

### PASS / FAIL

PASS if startup, Settings Account, navigation, and existing local data UI work without a new crash or blocking error.

FAIL if Ticket 02 changes cause startup/config initialization to fail, Account UI can no longer open, or ordinary local screens become unusable.

A Project/Task/Event/Subscription not appearing in Supabase is **not** a Ticket 02 failure because the Android sync path has not been implemented yet.

## Scenario B — Existing real Google sign-in regression sanity — [x] PASS

This does not prove Ticket 02 RLS. Its purpose is only to catch accidental regression to the existing Supabase Auth/config path.

### Prepare

1. Use a disposable Google test account that is allowed by the configured OAuth consent setup.
2. Ensure the phone has internet access.
3. Start ChronoShift as Guest. If currently signed in, use the existing sign-out flow and confirm sign-out first.

### Steps on the physical Android device

1. Open Settings.
2. Open Account/Login.
3. Tap the existing Google sign-in action once.
4. Select the disposable Google test account in Google's account chooser.
5. Wait for ChronoShift to return from the provider.
6. Return to Settings if necessary.

### Expected result

- Google account chooser opens.
- ChronoShift returns from Google without crashing.
- The signed-in Account UI shows the selected User using the existing Auth behavior.
- Existing local ownership behavior remains unchanged.
- No remote application-data upload/download is expected from Ticket 02.

### PASS / FAIL

PASS if the existing real-provider sign-in completes and the signed-in Account UI is usable.

FAIL if Ticket 02 changes cause provider return/config initialization to break or the app crashes.

Do not use this scenario to claim that application-table RLS passed; the current Android app does not call those remote tables.

## Scenario C — Ticket 02 database acceptance (required; not an Android tap test) — [x] PASS

### Prepare

1. Close/stop unrelated Docker workloads if RAM is limited.
2. Start Docker Desktop.
3. From repository root run local Supabase only; never target production.

### Steps

1. Run `npx --yes supabase start`.
2. Run `npx --yes supabase db reset`.
3. Confirm migration `20260929000100_phase2_foundation.sql` applies successfully.
4. Run `npx --yes supabase test db`.
5. After verification run `npx --yes supabase stop`.
6. If Docker Desktop/WSL memory is no longer needed, quit Docker Desktop and shut down its WSL VM separately.

### Expected result

- Database reset succeeds from a clean local database.
- pgTAP reports all tests successful. At the time this checklist was written the suite contains 40 tests.
- The suite covers schema types/constraints, owner isolation, anon denial, cross-owner Task/Event Project references, server timestamp maintenance, stale/equal LWW skips, hard-delete privilege denial, delete policies, `delete_my_account()`, and account-row cascade.
- Project physical deletion clears Task `project_id` while preserving Task ownership; this is the regression case that exposed interaction between FK referential actions and the LWW trigger during code review.

### PASS / FAIL

PASS only if migration reset and the complete pgTAP suite pass.

FAIL on any migration error, any pgTAP failure, or a plan-count mismatch. Do not waive a red database test because Android UI appears normal.

## Regression scenarios that Android UI cannot prove yet — [x] PASS (automated-only; manual N/A)

The following are important Ticket 02 regressions, but forcing them through the current Android app would be invalid because the required sync/delete-account client paths are not implemented yet:

- User A cannot read/update User B rows.
- Anonymous requests cannot read/write application tables.
- Authenticated clients cannot hard-delete application rows.
- Task/Event cannot reference another User's Project.
- Older **and equal** `updated_at` writes are skipped without becoming an error.
- `server_updated_at` is server-maintained on update.
- Project FK cleanup (`ON DELETE SET NULL`) is not cancelled by the LWW trigger.
- `delete_my_account()` deletes only the caller and cascades only that User's rows.
- The test suite must actually detect a missing critical RLS policy/LWW trigger.

These are acceptance-critical but are correctly verified at the database boundary until Tickets 03/04/09 expose them through real Android flows.

## Fault injection — [x] N/A for production manual smoke

Do **not** drop an RLS policy, drop the LWW trigger, forge another User's `user_id`, or physically delete production rows merely to perform a manual smoke test.

The pgTAP suite is the required proof for those boundaries. During Ticket 02 verification, mutation testing was also performed against **local Supabase only**: removing a critical `projects_select_own` policy made the database suite fail, and resetting the local database restored the migration and a green suite. Earlier verification also demonstrated that removing the LWW trigger makes the stale-update regression fail.

The Project-FK/LWW interaction found during review now has a pgTAP regression assertion: physical Project deletion in the privileged test setup must clear the child Task's `project_id` without clearing its `user_id`, while direct equal-timestamp client updates remain skipped.

## Manual smoke completion rule

Ticket 02 manual smoke completed on **2026-09-29**:

- [x] Scenario A passed on a physical Android device.
- [x] Scenario B real Google/Auth smoke passed on a physical Android device.
- [x] Scenario C passed against local Supabase: migration reset succeeded and pgTAP reported **40/40 PASS**.
- [x] Automated-only RLS/LWW/FK/RPC regression coverage passed; no Android manual path exists for these boundaries in Ticket 02.
- [x] Production fault injection was not performed and is **manual N/A** by design.

When Ticket 03/04 lands, add real-device sync smoke for cloud push/pull, RLS-visible behavior, cross-device LWW, and Project-to-Inbox behavior there. When Ticket 09 lands, test the real Android Delete Account flow there.
