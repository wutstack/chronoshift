# ChronoShift Auth / Account — Guest-first Google sign-in with Supabase Auth

## Problem Statement

ChronoShift v1 intentionally works without an account and keeps all Project, Task, Event, and Subscription data on the device. That makes the app fast and offline-first, but it has no identity boundary: there is no way to associate local data with a real User, show account information, restore an authenticated session, or prepare ownership for later Supabase sync and RLS.

Adding authentication must not break the core v1 promise. A network outage, expired provider session, or decision not to sign in must not prevent someone from opening the app and using their local data. At the same time, once multiple Users have used one device, their datasets must never leak into each other, and pre-auth Guest data must be claimed deliberately rather than silently attached to the wrong account.

## Solution

Add optional Google sign-in backed by Supabase Auth while keeping Guest mode as a first-class state. Drift remains the source of truth for Project, Task, Event, and Subscription data in this scope. Every local row gains an owner: `null` means Guest-owned data; a Supabase User id means User-owned data. The active identity determines which local dataset is visible.

A Guest can continue using ChronoShift normally and can explicitly open Account from Settings to sign in. On the first successful sign-in to a User on a device that still has Guest-owned data, ChronoShift asks whether to connect that Guest data to the User. Claiming is atomic and only changes rows that are still Guest-owned. Declining leaves Guest data intact and activates the User's own dataset instead.

Signed-in Users see read-only Google profile information in Settings and can sign out with confirmation. Signing out clears the Supabase session but never deletes local data; the app returns to the Guest dataset. Previously used User datasets remain isolated on the device and become visible again only when that same User signs in.

This spec establishes identity, session handling, local ownership, and account UI only. It deliberately does not upload or download Project, Task, Event, or Subscription data. Remote sync, RLS rollout for application data, Realtime, conflict resolution, and remote deletion are separate follow-up work.

## User Stories

1. As a Guest, I want to open ChronoShift without signing in, so that account setup never blocks me from using the app.
2. As a Guest, I want to create and edit Project, Task, Event, and Subscription data offline, so that Guest mode remains fully useful.
3. As a Guest, I want to open an Account entry point from Settings, so that signing in is explicit rather than forced during startup.
4. As a Guest, I want to sign in with Google, so that I can associate ChronoShift with a real identity.
5. As a User, I want Supabase Auth to represent my identity, so that the same identity can later be used by Supabase RLS and sync.
6. As a User, I want the app to restore my authenticated session after restart, so that I do not have to sign in every time.
7. As a User who opens the app without internet, I want to keep using my existing local dataset, so that authentication does not undermine offline-first behavior.
8. As a User whose token cannot be refreshed because the network is unavailable, I want the app to keep my local identity active, so that a temporary connectivity failure does not switch datasets underneath me.
9. As a User whose session is confirmed revoked while online, I want the app to stop exposing my User-owned dataset until I sign in again, so that identity boundaries remain trustworthy.
10. As a User whose session is confirmed revoked, I want my local data to remain on the device, so that session expiry never destroys my work.
11. As a Guest with existing local data, I want to be asked before that data is attached to a newly signed-in User, so that I cannot accidentally claim it with the wrong account.
12. As a Guest choosing to connect my data, I want all Guest-owned Project, Task, Event, and Subscription rows to move to my User atomically, so that I never end up with a partially claimed dataset.
13. As a User claiming Guest data, I want only rows that are still Guest-owned to be changed, so that data already owned by another User can never be stolen.
14. As a User claiming Guest data, I want Project relationships to remain valid, so that Tasks and Events continue pointing only to Projects owned by the same identity.
15. As a User whose local claim fails, I want my current Guest dataset to remain active and unchanged, so that a database failure cannot strand me between identities.
16. As a User whose local claim fails, I want to retry the claim or continue into the account without connecting Guest data, so that I can recover without reinstalling the app.
17. As a User who declines the claim prompt, I want the Guest data to stay untouched, so that I can return to it after signing out.
18. As a User who declined claim, I want to see only my User-owned dataset while signed in, so that Guest and User data never mix implicitly.
19. As User A on a shared device, I want my data hidden when User B signs in, so that local account switching cannot expose another person's information.
20. As User A returning to a device I used before, I want my previous local dataset to reappear when I sign in again, so that logout does not erase local state.
21. As a Guest after User A signs out, I want to see only Guest-owned data, so that User A's rows remain private.
22. As a Guest who creates more data after another User has signed out, I want that new data to remain Guest-owned, so that a later User can decide whether to claim only that Guest dataset.
23. As User B signing in after User A used the device, I want the claim prompt to apply only to currently Guest-owned rows, so that User A's rows remain untouched.
24. As a User, I want my Google avatar, display name, and email shown in Settings, so that I can confirm which account is active.
25. As a User whose avatar cannot be loaded, I want a stable fallback avatar, so that Account UI still works offline or with a broken image URL.
26. As a User whose Google profile omits a display name, I want the UI to fall back gracefully to email or a neutral label, so that the profile header never breaks.
27. As a User, I want profile information to be read-only in this scope, so that ChronoShift does not imply it can edit Google identity data.
28. As a User, I want to sign out from Settings, so that I can return the app to Guest mode or use another account.
29. As a User, I want sign-out confirmation, so that I do not accidentally switch away from the dataset I am viewing.
30. As a User signing out, I want only the auth session cleared, so that my local User-owned data remains available for my next sign-in.
31. As a Guest or User, I want theme and hidden-Sub preferences to remain device preferences, so that account switching does not unexpectedly change the device UI.
32. As a User starting Google sign-in, I want a clear busy state, so that I know the app is processing the request and cannot accidentally start duplicate flows.
33. As a User who cancels Google's account chooser, I want to return to Account/Login without changing data ownership, so that cancellation has no side effects.
34. As a User whose Google sign-in fails, I want an actionable error and retry path, so that authentication errors are recoverable.
35. As a User who has no internet before starting sign-in, I want the app to explain that sign-in needs connectivity while leaving Guest mode usable, so that failure does not feel destructive.
36. As a screen-reader user, I want Account, sign-in, claim, retry, and sign-out controls to have meaningful semantics, so that authentication is usable without relying on visual cues.
37. As a user with large system text, I want Account and Login UI to remain readable without overflow, so that accessibility support from v1 continues through Auth.
38. As a user with reduced motion enabled, I want nonessential auth transitions reduced or skipped, so that Account flows respect the same accessibility rules as the rest of the app.
39. As a developer, I want Supabase URL and publishable/anon key supplied by build-time environment values, so that environment configuration is not hardcoded into source.
40. As a tester receiving an Android build through Firebase App Distribution, I want the distribution build to receive the same Supabase configuration, so that Google sign-in can be tested on a real device.
41. As a developer, I want auth/session behavior testable without opening a real Google flow, so that the automated suite stays deterministic.
42. As a developer, I want ownership migration tested from historical Drift schemas, so that adding identity cannot destroy existing v1 data.
43. As a developer, I want Guest claim tested as one transaction, so that regression tests prove all-or-nothing ownership changes.
44. As a developer, I want repository queries tested against different active owners, so that cross-account leakage is caught before release.
45. As a developer, I want Android real-provider sign-in covered by a manual smoke test, so that provider configuration is verified without making CI depend on Google UI.

## Implementation Decisions

### Identity and terminology

- Supabase Auth is the identity provider for ChronoShift. Google OAuth is the only sign-in method in this scope.
- Firebase may continue to serve distribution and analytics roles, but Firebase Auth is not used and Firebase UID is not introduced as a second identity namespace.
- `User` is the signed-in identity. `Guest` is someone using the app without a signed-in identity. `Account` is UI language for sign-in/profile/sign-out and is not a domain entity.
- The Subscription payment-account field remains a separate concept and must not be conflated with Auth Account.

### Guest-first startup and routing

- Authentication is optional. The app does not add a route guard that forces Login before Space.
- Splash remains the startup route and resolves the locally known auth/session state before continuing to the shell.
- With no session, the app enters Guest mode and opens Space.
- With a cached User session, the app restores that User identity and opens Space.
- If a cached session cannot be refreshed because connectivity is unavailable, the last locally established User identity remains active for local data access.
- A User is demoted out of the User dataset only when revocation/invalid-session status is known rather than merely suspected from a network failure.
- Account/Login is opened explicitly from Settings. It is not the default startup destination.

### Local ownership model

- Project, Task, Event, and Subscription each gain a nullable owner id matching the Supabase User id namespace.
- `owner/user_id = null` means Guest-owned data. A non-null value means User-owned data.
- Existing v1 rows migrate to Guest ownership. The migration is additive and must not drop/recreate user data.
- Every read of application data is scoped to the active owner. Guest sees only Guest rows; a User sees only rows with that User id.
- Writes stamp the active owner automatically. UI does not choose or edit owner ids.
- Task and Event relationships may point only to a Project with the same owner. This invariant is enforced at the domain/repository boundary in addition to ordinary foreign-key integrity.
- Device settings such as Theme and hidden-Sub preference remain device-scoped SharedPreferences and are not partitioned by identity.

### Claiming Guest data

- After successful sign-in, if Guest-owned application data exists and the User has not already claimed it, ChronoShift asks whether to connect the Guest data to the signed-in User.
- Claiming is explicit; there is no silent automatic claim.
- Claiming updates Project, Task, Event, and Subscription ownership in one local database transaction.
- Claiming changes only rows whose owner is still Guest/null at transaction time.
- If the transaction fails, no ownership changes persist and the previously visible Guest dataset remains active.
- After claim failure, the user can retry or continue into the signed-in User dataset without claiming.
- Declining claim activates the User dataset and leaves Guest rows intact.
- A later User can only be offered the Guest rows that still remain Guest-owned. Rows owned by prior Users never participate in another claim.

### Multiple Users on one device

- Local datasets for previously signed-in Users remain stored after logout.
- Logging out returns the app to the Guest dataset.
- Signing in again as a previously used User immediately selects that User's local dataset.
- There is no dedicated account-switcher UI in this scope. Switching accounts is sign out followed by sign in.
- Local User data is not deleted automatically during logout or confirmed session revocation.

### Supabase session boundary

- Supabase SDK owns access-token and refresh-token persistence/refresh behavior. Application tables do not store auth tokens.
- A temporary refresh failure caused by offline state is not treated as logout.
- A confirmed invalid/revoked session clears the active authenticated identity but preserves that User's local rows.
- Auth state is exposed through one repository abstraction so presentation and routing do not depend directly on Supabase SDK types.

### Account and Login UI

- The existing prototype is the visual reference for the Google sign-in screen and profile header, but its forced-login startup behavior is superseded by this spec.
- Google sign-in shows a busy state and prevents duplicate submissions.
- Cancelled and failed OAuth attempts do not alter ownership or active dataset.
- Settings shows avatar, display name, and email for a signed-in User. Profile data is read-only.
- Avatar falls back to an initial or person icon when unavailable.
- Settings provides sign out only when a User is signed in; sign out requires confirmation.
- Guest Settings exposes the Account/sign-in entry point without fake profile data.
- Terms-of-service and privacy-policy links are not shown until real policy destinations exist; placeholder links are not acceptable.
- Existing theme, layout, semantics, large-text, and reduced-motion rules remain in force.

### Configuration and platform scope

- Supabase URL and publishable/anon key are build-time environment configuration supplied through Dart environment values rather than hardcoded source constants.
- CI/distribution builds that need real Auth receive the same configuration from repository secrets/variables.
- No dotenv-style runtime dependency is introduced for this purpose.
- Google Auth is implemented and verified on Android first. iOS, Web, macOS, and Windows provider configuration is out of scope.

### Relationship to later sync

- Drift remains the source of truth for Project, Task, Event, and Subscription in this spec.
- No remote application-data upload/download occurs here.
- No Realtime subscription, last-write-wins resolution, remote tombstone/deletion propagation, or application-data RLS rollout is implemented here.
- The local User id deliberately matches Supabase Auth id so the next sync spec can attach RLS ownership without introducing another identity mapping.
- The Supabase application schema must be reconciled with the current Drift model before sync work begins, but that reconciliation is not bundled into Auth unless required specifically for Auth provider setup.

## Testing Decisions

- Good tests assert externally observable identity and data-isolation behavior rather than private method calls or Supabase SDK implementation details.
- `AuthRepository` is the principal seam for presentation, session, and routing tests. Tests provide a fake repository that can emit Guest, User, offline-restored, revoked, cancelled, and error states deterministically.
- Drift `QueryExecutor` remains the persistence seam. Ownership, migration, claim transactions, and owner-scoped queries run against real in-memory SQLite rather than mocked DAOs.
- Historical Drift migration tests must cover upgrading v1-v5 data into the ownership-aware schema and prove every existing row survives as Guest-owned.
- Claim tests must prove all-or-nothing behavior across all four application tables, retry safety, decline behavior, and the rule that already-owned rows cannot be reassigned.
- Repository/data tests must prove Guest cannot read User rows, User A cannot read User B rows, writes receive the active owner, and Task/Event cannot cross-reference another owner's Project.
- Bloc/router/widget tests must cover startup as Guest, restored User startup, offline cached User behavior, confirmed revocation, sign-in busy/cancel/error states, claim prompt decisions, Settings profile rendering, and sign-out confirmation.
- Existing accessibility tests remain applicable and are extended for Account controls, large text, and reduced motion.
- Real Google/Supabase provider integration is verified with an Android device smoke test. CI does not automate Google's account chooser.
- The existing project coverage gate remains in force; Auth work must not lower measured coverage below 80%.

## Out of Scope

- Uploading or downloading Project, Task, Event, or Subscription data.
- Supabase Realtime for application data.
- Last-write-wins/conflict-resolution logic for local versus cloud data.
- Full application-data RLS deployment and verification beyond what is necessary to configure Supabase Auth itself.
- Remote deletion propagation or tombstones.
- Delete Account and deletion of a User's remote/local data.
- Editing Google profile name, email, or avatar from ChronoShift.
- Email/password, magic-link, phone, anonymous Supabase auth, Apple sign-in, or other identity providers.
- Dedicated account-switcher UI or simultaneous multi-account sessions.
- Account linking/merging between identity providers.
- Syncing Theme or hidden-Sub preferences between devices or Users.
- Terms of Service and Privacy Policy pages/links until real destinations exist.
- Google Auth configuration for iOS, Web, macOS, or Windows.
- Firebase Auth.

## Further Notes

- This spec advances the phase-2 Auth portion that v1 intentionally deferred in the no-auth ADR; it does not invalidate the historical statement that v1 itself had no User concept.
- The existing prototype contains a Login page and profile-enabled Settings sheet. Their visual treatment is useful reference, but this spec replaces the prototype's forced-login startup with Guest-first behavior.
- The existing Supabase starter schema already uses `auth.uid()` ownership and RLS, which is compatible with choosing Supabase Auth as the identity namespace. Its application-table shape is stale compared with the current Drift schema and must be reconciled as part of later sync planning.
- Data claim is intentionally a local ownership operation, not a sync operation. This keeps Auth independently deliverable and makes the later cloud-sync boundary explicit.
