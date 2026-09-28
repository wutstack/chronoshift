# ChronoShift Phase 2 Foundation — Sync/RLS → Export/Import → Delete Account

**Label:** ready-for-agent

> อ่านคู่กับ `docs/spec-auth.md` (identity/ownership), `CONTEXT.md` (glossary), ADR-0001, ADR-0004 และ ADR-0005 (soft delete + LWW + server cursor)

## Problem Statement

ChronoShift now has optional Google sign-in and a User-owned local dataset, but that dataset lives on one device only. A User who loses, resets, or replaces a phone loses every Project, Task, Event, and Subscription. A User with two devices sees two unrelated datasets. The Supabase starter schema is stale compared with the Drift model and has never been deployed or verified, so there is no trustworthy server-side boundary guaranteeing that one User can never read another User's data.

Guests have no way at all to keep a copy of their data outside the app, and nobody can move data between identities except through the one-time Guest claim.

Finally, a User who created an account has no way to remove it. Once data leaves the device, the User must be able to delete the account and every remote row, which is also a platform-store requirement for apps that allow account creation.

## Solution

Signed-in Users get **Sync**: their active dataset is pushed to and pulled from Supabase automatically on app start, on resume, and shortly after local writes, plus a "ซิงก์ตอนนี้" action. Sync stays offline-first — Drift remains the source of truth for what the UI shows, the app is fully usable without network, and pending changes go up later. Conflicts resolve per row by last-write-wins on the client `updated_at`; deletions travel as tombstones (`deleted_at`) and follow the same rule. Guests never sync.

The Supabase schema is rewritten to mirror Drift exactly and is protected by Row Level Security, so each User can touch only their own rows. RLS, constraints, and the server-side LWW guard are proven by automated database tests in CI.

Any identity (Guest or User) can **Export** its whole dataset to a single versioned JSON file and **Import** such a file back, merging by id with the same LWW rule. Imported rows always belong to the active identity; for a User they then sync like any other change.

A signed-in User can **Delete Account** from Settings. After an explicit confirmation (with an offer to Export first) and while online, the account and all of its cloud data are deleted, that User's local rows are removed, and the app returns to Guest. Guest data and other Users' local data are untouched.

## User Stories

### Sync

1. As a User, I want my data uploaded to the cloud automatically, so that losing my phone does not lose my work.
2. As a User signing in on a new device, I want my cloud data to appear there, so that I can continue where I left off.
3. As a User with two devices, I want changes made on one to show up on the other after a sync, so that I work from one dataset.
4. As a User, I want the app to keep working exactly the same without internet, so that Sync never blocks me.
5. As a User who edits offline, I want those edits uploaded the next time I am online, so that offline work is not lost.
6. As a User, I want Sync to run when I open the app and when I return to it, so that I usually see fresh data without doing anything.
7. As a User, I want changes I just made to be uploaded shortly after, so that switching devices soon after editing still works.
8. As a User, I want a "ซิงก์ตอนนี้" action, so that I can force a sync before switching devices.
9. As a User, I want to see when the last successful sync happened, so that I know whether my data is safe in the cloud.
10. As a User, I want to see that a sync is running, so that I do not close the app mid-sync unknowingly.
11. As a User whose sync fails, I want a clear message and a retry action, so that I can recover without guessing.
12. As a User, I want Sync status only in Account settings, so that the Lenses stay uncluttered.
13. As a User who edits the same Task on two devices, I want the most recent edit to win, so that conflicts resolve predictably without prompts.
14. As a User who deletes a Task on one device, I want it to disappear on my other devices, so that deleted things do not come back.
15. As a User who edits a Task on one device after deleting it on another, I want whichever happened later to win, so that deletion and editing follow one consistent rule.
16. As a User who deletes a Project, I want its Tasks and Events moved to Inbox on every device, so that deleting a Project never silently destroys its contents.
17. As a User whose other device added a Task to a Project I deleted offline, I want that Task to show in Inbox, so that it is never hidden under a Project that no longer exists.
18. As a User who claims Guest data after sign-in, I want the claimed data to upload with my next sync, so that claiming and backing up are one flow.
19. As a User signing in on a device that already has my local rows and a cloud that also has rows, I want both sets merged, so that nothing from either side is lost.
20. As a User, I want duplicate-looking items (same name, different items) kept rather than guessed-merged, so that an automatic merge never deletes something I wanted.
21. As a User, I want one rejected row not to stop all other rows from syncing, so that a single bad record cannot freeze my backup.
22. As a User with a row the server rejected, I want it kept locally and reported, so that I do not lose it silently.
23. As a Guest, I want the app to never send my data anywhere, so that using ChronoShift without an account stays fully private.
24. As a User A on a shared device, I want only my own dataset synced while I am signed in, so that Guest data and User B's leftover local data never reach my cloud account.
25. As a User whose device clock is wrong, I want sync to still download every change, so that clock drift never makes rows go missing.
26. As a User signing out, I want sync to stop immediately, so that nothing uploads under the wrong identity afterwards.
27. As a User whose session is confirmed revoked, I want sync to stop and my local data to stay, consistent with the Auth spec.
28. As a User offline with a cached session, I want sync to simply wait, so that network failure is not treated as an auth failure.

### Server boundary (RLS)

29. As a User, I want the server to refuse any read or write of another User's rows, so that privacy does not depend on the app being bug-free.
30. As a User, I want unauthenticated requests to see nothing, so that the public API key cannot leak data.
31. As a User, I want the server to reject rows that violate the same rules the app enforces, so that the cloud never holds data the app cannot display.
32. As a User, I want an older write arriving late to be ignored by the server, so that a slow device cannot overwrite a newer edit.
33. As a developer, I want the remote schema versioned as migrations in the repository, so that server changes are reviewed and reproducible.
34. As a developer, I want RLS and constraints tested automatically in CI, so that a policy regression is caught before release.

### Export / Import

35. As a Guest, I want to export all my data to a file, so that I have a copy even without an account.
36. As a User, I want to export my data to a file, so that I have an offline copy independent of the cloud.
37. As a user exporting, I want to choose where the file is saved, so that I can put it in Drive, Downloads, or send it on.
38. As a user, I want the export to contain every Project, Task, Event, and Subscription of the active identity and nothing from any other identity, so that exports never leak data.
39. As a user, I want the export file not to contain account identifiers, so that sharing the file does not expose my identity.
40. As a user, I want the export to be readable JSON with a format version, so that future versions of the app can still import it.
41. As a user, I want to import a previously exported file, so that I can restore data after reinstalling.
42. As a user importing, I want imported data merged with what I already have rather than replacing it, so that importing an old file cannot wipe newer work.
43. As a user importing a file that contains items I already have, I want the newer version of each item kept, so that import follows the same rule as Sync.
44. As a user importing a file exported under a different identity, I want the items to become mine, so that I can move data from Guest to User or between devices.
45. As a User importing, I want the imported items synced to the cloud afterwards, so that restoring from file also restores my backup.
46. As a user importing an invalid or unsupported file, I want a clear error and no partial changes, so that a bad file cannot corrupt my data.
47. As a user, I want to see how many items were imported, so that I know it worked.
48. As a user cancelling the file chooser, I want nothing to happen, so that cancelling is safe.

### Delete Account

49. As a User, I want a "ลบบัญชี" action in Account settings, so that I can leave ChronoShift.
50. As a User about to delete my account, I want a clear explanation of what will be deleted, so that I understand it is permanent.
51. As a User about to delete my account, I want to be offered an Export first, so that I can keep a copy.
52. As a User, I want an explicit extra confirmation step, so that I cannot delete my account by accident.
53. As a User offline, I want Delete Account unavailable with an explanation, so that I never end up half-deleted.
54. As a User who deletes my account, I want all my cloud data removed, so that nothing of mine remains on the server.
55. As a User who deletes my account, I want my local rows on this device removed too, so that the device no longer holds my data.
56. As a User who deletes my account, I want the app to return to Guest, so that I can keep using it.
57. As a User who deletes my account, I want Guest data and other Users' data on this device left intact, so that deleting my account does not harm anyone else.
58. As a User whose deletion fails on the server, I want my local data untouched and a retry option, so that a failure never loses data.
59. As a screen-reader user, I want Sync status, Export, Import, and Delete Account controls to have meaningful semantics, so that they are usable without sight.
60. As a user with large text or reduced motion, I want the new Account controls to follow the existing accessibility rules, so that nothing regresses.

## Implementation Decisions

### Local schema (Drift)

- Project, Task, Event, and Subscription each gain `deleted_at` (nullable UTC timestamp) and `sync_pending` (bool).
- Deleting any row becomes a soft delete: set `deleted_at`, bump `updated_at`, set `sync_pending`. Guests use the same soft delete so there is one delete path.
- Every read query filters out rows with `deleted_at` set.
- Every local write (create, update, soft delete, claim, import) sets `sync_pending = true` and a new `updated_at`.
- Deleting a Project, in the same transaction, moves its non-deleted Tasks and Events to `project_id = null` with bumped `updated_at` and `sync_pending`.
- Reads treat a Task/Event whose Project is soft-deleted as Inbox, to cover a Project deleted on another device.
- Soft-deleted rows are never purged locally in this scope: a Task/Event pulled later from another device may still reference a deleted Project, and removing the Project row would break that reference.
- Claim inspection (the Guest data count and prompt) ignores soft-deleted rows, so a Guest who deleted everything is not prompted. Claim bumps `updated_at` and sets `sync_pending` on the rows it moves.
- v7 also adds a local table of pull cursors keyed by User and table, so a cursor can advance in the same transaction as the rows it pulled and be removed together with the User's rows on Delete Account.
- Schema bump to v7 follows the existing migration rules in `docs/NEXT.md` (snapshot, regenerated migration tests, data-survives test, test proven to bite). Existing rows migrate with `deleted_at = null` and `sync_pending = true` for User-owned rows, `false` for Guest rows.

### Remote schema (Supabase)

- The remote schema is rewritten under `supabase/migrations/` managed by the Supabase CLI; the stale `spec/supabase_schema.sql` is deleted.
- Drift is the canonical model. Remote tables mirror Drift columns and constraints: lengths, enum values as text with check constraints using Drift enum names, date ranges, `price` as `double precision` (Drift `real` has no scale or upper bound; a fixed-scale numeric would round or reject values the app accepts and make devices diverge), dates as `date`, day times as `time`, custom hex colors as text.
- Each table has `user_id` (not null, defaults to `auth.uid()`, references `auth.users` on delete cascade), `updated_at` (client-supplied, used for LWW), `deleted_at`, and `server_updated_at` (set by trigger on every insert/update, used only as pull cursor).
- A `before update` trigger enforces LWW on the server: an incoming row whose `updated_at` is older than or equal to the stored row is skipped, so late pushes cannot overwrite newer data. A skipped push is not an error.
- RLS is enabled on every application table with select/insert/update/delete policies restricted to `auth.uid() = user_id`. `anon` has no access to application tables. Hard delete is not granted to clients; deletion is expressed by `deleted_at`.
- Project references remain same-owner; the server rejects a Task/Event pointing to another User's Project.
- `delete_my_account()` is a `security definer` Postgres function that deletes `auth.users` where `id = auth.uid()`; application rows go with it by cascade. It is the only path that physically removes remote rows. It pins `search_path`, and execute is granted to `authenticated` only (revoked from `public` and `anon`).
- No keep-alive table in this scope.

### Sync engine

- New seam `SyncRemote` hides Supabase from the engine: `push(table, rows)` returns a per-row outcome (accepted / rejected with reason; a row the server skipped as stale counts as accepted, because pull brings the newer version); `pullSince(table, cursor)` returns rows with `server_updated_at` after the cursor, including tombstones, paginated.
- When a push batch fails as a whole, the Supabase implementation retries row by row to isolate the rejected rows.
- Pull re-reads a small overlap window before the cursor, because a transaction that commits late can carry an earlier `server_updated_at` than rows already pulled; LWW makes re-applying rows harmless.
- Sync runs only while the active owner is a User. It never reads or writes Guest rows or other Users' rows.
- One sync = push all `sync_pending` rows of the active User, then pull every table since its stored cursor. Projects are pushed and pulled before Tasks and Events.
- Push clears `sync_pending` only if the row's `updated_at` is unchanged since it was read for push; a row edited during push stays pending.
- Rejected rows stay pending and are counted; the rest of the batch continues. Sync status reports partial failure.
- Pull applies each remote row with LWW: insert if missing, replace if remote `updated_at` is newer, ignore otherwise. Applying a remote row clears `sync_pending` on that row (the local version lost). A remote row whose id exists locally under another owner (e.g. a Guest who imported the same export and declined claim) is skipped and counted, never reassigned.
- Pull cursors are stored per User per table in the local database and advance in the same transaction as the applied rows; a User with no cursor pulls everything, which is also the first-sync merge on a new device. No name-based deduplication.
- Only one sync runs at a time; triggers during a running sync coalesce into one follow-up run.
- Triggers: app start after identity resolves, successful sign-in (after the claim decision), app resume, a few seconds after the last local write (debounced), and "ซิงก์ตอนนี้". Not Realtime.
- Network errors end the sync quietly with status "failed, retry later"; they are never treated as sign-out. Sync stops when the active owner changes.

### Sync status UI

- Account section in Settings shows: last successful sync time, syncing indicator, failure message with retry, count of rows not yet synced when there are rejects, and "ซิงก์ตอนนี้".
- Nothing sync-related appears in the Lenses. Guests see no Sync controls.

### Export / Import

- Export writes one JSON document: `{format, version, exportedAt, projects, tasks, events, subscriptions}`. Rows contain domain fields, `updated_at`, and `deleted_at`; no `user_id`, no sync fields.
- Export covers the active identity only.
- Import validates the whole file first (format marker, supported version, field shapes, Drift constraints). Any failure aborts with an error and no changes.
- Import runs in one transaction, stamps every row with the active owner, merges by id with LWW on `updated_at`, and sets `sync_pending` on rows it changed. Rows whose id already exists under a different owner are skipped and counted, never reassigned. A Task/Event whose Project is neither in the file nor owned locally by the active identity is imported into Inbox.
- Import reports counts (added / updated / skipped).
- File save and pick use `file_picker` (new dependency, approved) through a thin adapter; the repository API works on JSON strings.

### Delete Account

- `AuthRepository` gains `deleteAccount()`: calls `delete_my_account()`, then clears the session locally only (a server-side sign-out would fail because the User no longer exists).
- Flow: explain what gets deleted → offer Export → explicit confirmation → requires online → call server → on success remove all local rows owned by that User (plus their sync cursors) in one transaction → active owner becomes Guest.
- Server failure leaves local data and session untouched and offers retry.
- Other devices of the deleted User later see the session as revoked and follow the Auth spec (return to Guest, local rows kept).

## Testing Decisions

- Good tests assert externally visible behavior: what a repository returns, what the remote fake holds after a sync, what the UI shows. They do not assert private calls or Supabase SDK details.
- Drift `QueryExecutor` on real in-memory SQLite is the local seam: soft delete filtering, Project-delete-moves-to-Inbox, pending flags, v6→v7 migration, Import merge/validation/atomicity, and local purge on Delete Account. Prior art: ownership, claim, and multi-user isolation tests from the Auth tickets.
- `SyncRemote` fake (in-memory, applies server LWW and per-owner filtering) is the sync seam. Two-device scenarios use two in-memory Drift databases sharing one fake remote: edit/edit conflict, edit/delete conflict, Project deleted with Task added elsewhere, first-sync merge, rejected row, edit during push, owner switch mid-sync, clock drift.
- `AuthRepository` fake gains delete-account outcomes (success, network error, server error) for cubit and widget tests.
- pgTAP tests run against local Supabase (Docker) in CI: A cannot read/write B, anon sees nothing, constraints mirror Drift, stale `updated_at` update is skipped, cross-owner Project reference rejected, `delete_my_account()` removes only the caller.
- A contract check keeps the real `SyncRemote` honest: the Supabase implementation runs the same small scenario set against local Supabase.
- Widget tests cover Sync status states, Export/Import results and errors, and the Delete Account confirmation flow, including existing accessibility rules.
- Real two-device sync, file save/pick, and Delete Account on a real Supabase project are covered by Android smoke checklists.
- The 80% coverage gate stays in force.

## Out of Scope

- Supabase Realtime and live cross-device updates.
- Sync for Guests; syncing theme or hidden-Sub device preferences.
- Name-based deduplication or manual conflict resolution UI.
- Per-row sync indicators or sync status inside Lenses.
- CSV or other export formats; scheduled/automatic file backups.
- Web URL for account deletion requests (Play policy) — handled together with Terms/Privacy before Play release.
- Distinguishing "account deleted" from "session revoked" on other devices; leftover local rows of a deleted User on those devices remain orphaned.
- Purging tombstones, locally or remotely.
- Keep-alive / anti-pause infrastructure for the Supabase free tier.
- iOS, Web, macOS, Windows.

## Further Notes

- ADR-0005 records the sync mechanism choice (soft delete, client-clock LWW, server cursor).
- Ticket order and blocking are in this folder; Export/Import can proceed in parallel with the Sync engine once the local schema ticket lands.
- LWW on client clocks means a device with a fast clock tends to win; accepted for a single-user app.
