# Visit: auth + privacy + public-use round (2026-12-12)

Branch: `auth-privacy` (not merged; merge word + rules publish pending).

## What changed
- Firebase Auth gate: Google (web popup / Android google_sign_in with
  real serverClientId from console setup) + email/password + reset.
  Signed out = login screen only, no data.
- Workspaces v2 by UID: personal space, group with invite key
  (inviteKeys/{key} lookup doc), join self-add, member removal,
  leave, switcher. Fresh = empty; sample/legacy data only via
  explicit import.
- Private borrower details split to persons/{id}/private/details,
  admin-only in UI and rules; public doc carries no private fields
  (rules reject them). Contact chips (call/WhatsApp/Messenger/
  Telegram) on person detail, admin-only; social fields in form.
- Own profile edit (users/{uid}), name mirrored to member entries.
- Bottom bar: কার্যকলাপ removed, + center-docked speed dial
  (হোম | ঋণগ্রহীতা | + | ঋণদাতা | ইতিহাস); activity via top-bar
  bell; theme toggle moved to settings (360px bar space).
- Activity Bengali text; 1970 dates fixed (loan-date fallback + —).
- firestore.rules rewritten: auth everywhere, member/admin checks,
  admin-only deletes + private, owner-only profiles, shape checks.
- google-services.json updated (SHA-1 + web OAuth client present).

## Verified locally
- flutter analyze clean; 55/55 tests (was 50): auth gate, setup
  routing, fresh-empty, sample import, wrong-key join, private
  split, contact normalization, nav structure, Bengali activity,
  epoch guard, rules-file checks.
- flutter build web --release --base-href /our-qard-hasanah/ OK
  in scaffold copy (logo + fonts bundled).

## Not verified (phone/console)
- Google sign-in Android + web popup; email auth against live
  project; rules enforcement after publishing; two-device sync
  under new rules; FCM delivery (still no server trigger).
- Rules must be published AFTER merge/deploy — old app cannot
  read/write under new rules.
