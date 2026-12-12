# Auth + Privacy + Public-Use Round — Implementation Plan

Date: 2026-12-12. Branch: `auth-privacy`. Shape approved by Towfiqul
("Build it like this") for his 7 asks: edit own profile; fresh app
(no baked-in seed; sample data as import file); login page so the
link alone shows nothing, borrower private details admin-only; any
group can use it; individual personal space; person contact section
(call/WhatsApp/Messenger/Telegram tap-to-contact + fields); remove
কার্যকলাপ from bottom nav, + docked center, activity to top-bar bell.
Plus screenshot fixes: 1970 activity dates, English activity text.

## Architecture

- **Auth** (`lib/auth/auth_service.dart`): `AuthService` interface
  (authState stream of `AuthUser?`, signInWithGoogle, email
  sign-in/sign-up/reset, signOut) + `FirebaseAuthService`.
  Web Google = `signInWithPopup(GoogleAuthProvider())`; Android =
  google_sign_in 7.x `authenticate()` → idToken →
  `GoogleAuthProvider.credential`. `serverClientId` const in
  `lib/auth/auth_config.dart` — PLACEHOLDER until console setup
  supplies the web OAuth client ID; flagged, never invented.
  Auth gate in main: signed out → login screen only, no data.
- **Profile** (`users/{uid}`): name, email, phone, whatsapp,
  messenger, telegram. Initials avatar. Edit from avatar tap;
  name mirrored into workspace member entry.
- **Workspaces v2** (`lib/sync/workspace.dart`,
  `lib/sync/workspace_service.dart`): `{id, name, kind:
  personal|group, inviteKey, adminUid, members: {uid: {name, role,
  joinedAt}}, memberUids: [...], createdAt}`. Discovery query:
  `memberUids array-contains uid`. Join: `inviteKeys/{key}` doc
  (authenticated get, no list) → workspaceId → self-add update
  (rules restrict to adding only self as member). Personal space =
  workspace of one, admin = self. Multiple workspaces per user;
  switcher via top-bar pill; last-used persisted per uid.
  Fresh workspace = empty. Onboarding offers import (paste JSON)
  and, if pre-auth local data exists (`qard-hasanah-v1`), importing
  that — never silent discard or auto-upload.
- **Private split**: `persons/{id}` public fields only (id,
  ordinalLabel, name, status, expenseCategory, totalTaka, roles,
  created); `persons/{id}/private/details` admin-only (phone,
  fatherOrHusbandName, addresses, witness, whatsapp, messenger,
  telegram). `Person.toPublicJson/toPrivateJson/fromSplit/
  applyPrivate`. Local cache per workspace
  (`qard-hasanah-v2-<wsId>`) holds merged persons; non-admin
  devices never receive private fields. Import/export JSON stays
  single-file v1; split/merge at the sync boundary. Non-admin
  import drops private fields (rules would deny) with a notice.
- **Rules** (`firestore.rules` rewrite): auth required everywhere;
  member/admin checks via workspace doc; deletes admin-only;
  private/details admin-only; users/{uid} owner-only;
  inviteKeys get-only for authenticated, write admin-of-target;
  shape validation retained. Publishing is a later console step.
- **Contacts** (`lib/contacts.dart`): pure normalizers —
  tel:, wa.me (BD 01… → 8801…), m.me/<user>, t.me/<user>; accept
  full URLs or bare values. Contact chip row on person detail
  (admin only; non-admin sees admin-only placeholder). Person form
  private section admin-only.
- **Nav**: BottomAppBar + CircularNotchedRectangle, speed dial
  center-docked: হোম | ঋণগ্রহীতা | + | ঋণদাতা | ইতিহাস.
  Bell in top bar opens activity page. Theme toggle moves to
  settings/profile (top-bar space at 360px).
- **Activity**: Bengali `describe()`; epoch guard (created<=0 →
  loan date for derived events, '—' in UI).
- **Untouched**: card rule, stored totals never summed, mismatch
  banner, মোট পরিশোধ, ৳, HisabBoi theme, LWW sync + offline
  queue, FCM registration (now keyed by uid), principles, history.
  `seed.dart` stays for tests/sample; never auto-loads.

## Tests

Update widget tests to inject fake auth/workspace + preloaded store
(no seed auto-load). New: auth gate (signed out → login, no data),
onboarding routing (no workspace → setup; personal create → shell),
private split merge/split round-trip, contact normalization, nav
structure (4 labels, no কার্যকলাপ, center FAB, bell opens
activity), activity Bengali + epoch guard, workspace v2 model
(admin/member by uid), rules file sanity (auth checks present).
`flutter analyze` clean, all tests pass, web release build OK.

## Phone/console-only (not verified here)

Google sign-in on Android (needs serverClientId + SHA-1 in
console) and web popup (authorized domain), Firestore rules
enforcement after publishing, FCM delivery trigger (still absent).
