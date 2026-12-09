# কর্যে হাসানা / Qard Hasanah — Design

Date: 2026-12-09
Status: Approved by the user ("Build it like this", 2026-12-09)
Source of truth: Notion page সুদ মুক্ত ঋণ, reviewed 2026-12-09 —
https://towfiqulos.notion.site/e1394134ab7e47919898120d1c532ca5
UI reference: ListKori APK sent by the user (`ListKori_13_rf5f.apk`) — look only, not code/assets
Base code: existing Our OS Flutter code at `~/workspace/our-os-build`
  (single `lib/main.dart`, SharedPreferences JSON storage, seed data, JSON backup,
  GitHub Actions CI for web + Android APK)

## Intent and the why

Towfiqul runs a small, close-group, interest-free loan system in Notion
called সুদ মুক্ত ঋণ (Qard Hasanah). The borrower repays only what was
borrowed — no interest, no extra money. The Notion version works but is
three disconnected tables, manual totals, and no live sharing: several
management members add data, and they need to see each other's updates
immediately. This app replaces Notion with a dedicated app in the same
shape as the Notion system, in ListKori's look, with live sync as a
second phase.

The one-sentence test: a management member opens the app, sees who owes
what, who is overdue, and who just added or repaid a loan — in Taka,
in Bengali, with no interest anywhere.

## Goals

- Reproduce the Notion system faithfully: borrowers, lenders, each
  person's loan history, registration fields, principles, transaction
  history — same Bengali labels, same fields.
- Make the loan the first-class record: amount, taken date, promised
  repayment date, actual repayment date, note — not a generic title/status
  item as in Our OS.
- Enforce the card rule visibly: miss a deadline = 1 yellow card,
  2 yellows = 1 red card; yellow stops large loans, red stops all loans.
- Look and feel like ListKori: cream background, deep teal green,
  orange accent, mint cards, rounded cards, green tick circles, bottom
  navigation + big Add button, search, flat-illustration onboarding.
- Phase 1: local-first, offline, JSON backup, CI-built web + Android APK.
- Phase 2: one shared workspace, live sync across management members'
  apps, access key to join, instant notification + in-app activity feed
  on every add / repayment / edit (who did what).

## Non-goals

- No interest, fee, penalty, or extra-charge calculation of any kind.
- No public sign-up, no public discovery of borrowers/lenders.
- No bank / bKash / payment integration, no money movement in the app.
- No auto-sum of a person's total from their loans (see Constraints).
- No copying of ListKori code, images, fonts, or Firebase config.
- Phase 1 has no push notifications and no cloud account (see Phases).

## Anti-goals (what would make this a failure even if it works)

- Silently "fixing" Notion totals by summing loans — that would rewrite
  history the user has not verified.
- Showing amounts in `$` as Notion does — the money is Taka, the app
  must show `৳`.
- A sync that loses an offline repayment, or duplicates a loan when a
  member retries a save.
- A borrower appearing as two different people because they are in both
  the borrower list and the lender list (Tamim, Zahidul Islam, Nadim do).

## Constraints

- Bengali labels exactly as in Notion (see Data model below).
- Amounts in `৳`, stored as integer Taka. No decimals, no `$`.
- No interest anywhere in UI, copy, or code.
- Totals are a **stored field** (`totalTaka`), copied from Notion as-is.
  The app computes the sum of a person's loans only to **flag a
  mismatch** against the stored total; it never overwrites the stored
  total. Known example: borrower ১ম ব্যক্তি — stored total 3,500,
  nested loans sum to 5,500. That mismatch must be visible, not hidden.
- Offline-first in Phase 1. No login in Phase 1. In Phase 2 the only
  login is the workspace access key.
- One proper person ID links borrowers, lenders, loans, and history.
  Notion has no relations/rollups — linking there is by name only.
  The app must not repeat that.
- Seed fixtures in code/docs list names and Status only. Phone numbers
  from Notion are **not** reproduced in docs or seed fixtures; the
  phone fields exist in the model and start empty in seed data, and
  members fill them in the app.
- ListKori look only: cream, deep teal, orange, mint, rounded cards,
  green ticks, bottom nav + Add button. All illustrations, icons, and
  copy are original.

## Approaches considered

1. **Flutter, forked from Our OS (chosen).** One codebase, web + Android
   APK from the existing GitHub Actions pattern, SharedPreferences JSON
   storage, seed data, JSON backup. The team already ships this way for
   Our OS and Our Days. Phase 2 adds Firebase to the same codebase.
2. **Native Kotlin/Compose, cloning ListKori's stack.** Closest visual
   match to the reference APK, but a new stack, no existing CI, and the
   user would lose the Our OS reuse. Rejected.
3. **Single-file web app first, Flutter later.** Fastest demo, but the
   user asked for an app like ListKori (Android APK) and sync needs a
   real app shell. Rejected — Flutter from the start, web build included.
4. **Firebase-first (sync in Phase 1).** Would delay a usable local app
   until a Firebase project, `google-services.json`, and push setup
   exist. They do not exist yet. Rejected — Phase 1 local, Phase 2 sync.

## What the Notion system is (verified 2026-12-09)

The link is a **single system**, not the My OS hub. Top to bottom:

- Intro: welfare-oriented, interest-free, close-group loan system.
  Cover carries Al-Baqarah 282 (write down a loan for a fixed term).
- Sub-pages under প্রয়োজনীয় পেজ: আমাদের মূলনীতি, রেজিস্ট্রেশন ফর্ম,
  লেনদেনের ইতিহাস.
- ঋণ গ্রহণকারীদের তালিকা: 24 borrowers.
- ঋণ প্রদানকারীদের তালিকা: 4 lenders.

### Borrowers (24)

Status: Done 6, In progress 5, Not started 13.
Fields: ঋণ গ্রহণকারী (title, `১ম ব্যক্তি` … `২৪তম ব্যক্তি`),
ঋণ গ্রহণকারীর নাম, Status, ঋণ গ্রহণকারীর মোবাইল নম্বর,
মোট ঋণের আদান প্রদান, পিতা/স্বামীর নাম, খরচের খাত,
সাক্ষীর নাম, সাক্ষীর মোবাইল নম্বর, plus বর্তমান ঠিকানা and
স্থায়ী ঠিকানা on each person page.

Names and Status (seed fixture — no phone numbers here):
1. তানভীর রবিন — Done
2. কাউসার আহমেদ — Done
3. কুলসুম খালা — Done
4. অন্তর নাথ — In progress
5. অলি আহমেদ — Done
6. খালেদ ইমতিয়াজ — Done
7. মামুন — Done
8. ইকরাম — In progress
9. পলাশ — In progress
10. জহিরুল ইসলাম — In progress
11. হৃদয় — In progress
12. তৌহিদ — Not started
13. রবিন মামা — Not started
14. রানা — Not started
15. মুক্তার — Not started
16. সালাউদ্দিন — Not started
17. কামাল — Not started
18. তানজিলা — Not started
19. মনি — Not started
20. নাহিয়ান — Not started
21. তানভীর আহমেদ — Not started
22. তামিম (নিজ) — Not started
23. জাহিদুল ইসলাম (নিজ) — Not started
24. নাদিম (নিজ) — Not started

Rows 12–24 are placeholders in Notion (title + Not started only).

### Each borrower page — nested loan table

Columns: ঋণ (`১ম বার`, `২য় বার`, `৩য় বার`), ঋণের পরিমাণ,
ঋণ গ্রহণের তারিখ, ঋণ পরিশোধের ওয়াদা বন্ধ তারিখ (promised),
ঋণ পরিশোধের তারিখ (actual), মন্তব্য.
Examples verified: ১ম ব্যক্তি — 2,500 (taken 2022-08-26, promised
2023-08-26), 1,000 (2022-09-04), 2,000 (2025-09-14); ২য় ব্যক্তি —
5,000 (2022-08-31, promised 2023-01-01); ৪র্থ ব্যক্তি — 2,000
(2022-11-12, promised 2022-11-19), 1,500 (2023-01-29, promised
2023-03-29), 1,000 (2025-12-09, promised 2026-02-09).
Caution: one earlier load showed different dates for ১ম ব্যক্তি —
treat those dates as needing re-verification in the app, not as truth.

Each borrower page also has a collapsed কার্ড এর নিয়ম toggle
(card rule, see above) and the করযে হাসানা সংগঠন definition.

### Lenders (4)

মোঃ তৌফিকুল ইসলাম, তামিম, মোঃ জাহিদুল ইসলাম,
আশরাফুল ইসলাম নাদিম — the same 4 people as the member list in
আমাদের মূলনীতি.
Fields: নাম, পিতা/স্বামীর নাম, বর্তমান ঠিকানা, স্থায়ী ঠিকানা,
মোট ঋণের আদান প্রদান, মোবাইল নম্বর, সাক্ষীর নাম,
সাক্ষীর মোবাইল নম্বর. No Status column.
Their nested table is only: ঋণ প্রদান, ঋণের পরিমাণ,
ঋণ প্রদানের তারিখ (10 pre-made rows, `১ম বার` … `১০ম বার`).
Example: lender ১ম ব্যক্তি — 10,000 (2022-08-22), 1,000 (2023-04-24);
stored total 11,000, which does equal the sum here.

### আমাদের মূলনীতি (8 sections)

1. আমাদের উদ্দেশ্য — help members in need, interest-free, for Allah's pleasure
2. মূলনীতিসমূহ: ঋণ প্রদান ও গ্রহণের নিয়মাবলী
3. ঋণদান নীতি — verify need/purpose before lending; no new loan from
   another member while a loan is running; no interest or extra money
4. পরিচালনা নীতি
5. ঋণ প্রদানকারী/দাতা নীতি
6. ঋণ গ্রহণকারী নীতি — discuss with members before borrowing; repay
   within the promised time; inform members if unable to repay on time
7. সাক্ষী নীতি — witness must be present/aware
8. হিসাব রক্ষণ ও সংরক্ষণ নীতি — record-keeping
Closing: rules apply to all members; breach is dealt with by
collective member decision. Member list: the same 4 lenders above.

### রেজিস্ট্রেশন ফর্ম (11 blank fields)

Not a database, not submittable — 11 blank labelled lines:
নাম; পিতা/স্বামীর নাম; সাক্ষীর নাম; সাক্ষীর মোবাইল নম্বর;
বর্তমান ঠিকানা; স্থায়ী ঠিকানা; খরচের খাত; ঋণের পরিমাণ;
ঋণ গ্রহনের তারিখ; ঋণ পরিশোধের তারিখ; ঋণ গ্রহনকারীর মোবাইল নম্বর.
In the app this becomes the real Add Borrower / Add Loan form.

### লেনদেনের ইতিহাস (timeline)

Database `ইতিহাস`, Timeline view, properties Date / Assign / Status,
25+ events from Jan 2022. First event: করযে হাসানা সংগঠনের যাত্রা শুরু
(2022-01-01–2022-01-02, Assign Towfiqul Islam). Then, in order:
১ম ব্যক্তিকে ২৫০০ টাকা ঋণ প্রদান; ২য় ব্যক্তিকে ৫০০০ টাকা ঋণ প্রদান;
৪র্থ ব্যক্তিকে ২০০০ টাকা ঋণ প্রদান; ৪র্থ ব্যক্তিকে ১৫০০ টাকা ঋণ প্রদান;
১ম ব্যক্তির ১০০০ টাকা ঋণ প্রদান; ৫ম ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান;
৬ষ্ঠ ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান; ১ম ব্যক্তিকে ১০০০ টাকা ফেরত প্রদান;
৪র্থ ব্যক্তিকে ১০০০ টাকা ফেরত প্রদান; ১ম ব্যক্তিকে ২৫০০ টাকা ফেরত প্রদান;
১ম ব্যক্তিকে ২০০০ টাকা ঋণ প্রদান; ৪র্থ ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান;
৩য় ব্যক্তিকে ৫০০০ টাকা ঋণ প্রদান; ৩য় ব্যক্তিকে ১০০০০ টাকা ঋণ প্রদান;
৩য় ব্যক্তিকে ৫০০০ টাকা ঋণ প্রদান; ৩য় ব্যক্তিকে ৫০০০ টাকা ফেরত প্রদান;
৩য় ব্যক্তিকে ৫০০০ টাকা ফেরত প্রদান; ৪র্থ ব্যক্তিকে ৩০০০ টাকা ঋণ প্রদান;
৫ম ব্যক্তিকে ৫০০ টাকা ঋণ প্রদান; ৭ম ব্যক্তিকে ৫০০ টাকা ঋণ প্রদান;
৮ম ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান; ৯ম ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান;
১০ম ব্যক্তিকে ১০০০ টাকা ঋণ প্রদান; ১১তম ব্যক্তিকে ২০০০ টাকা ঋণ প্রদান.
A "Load more" button indicates more exist. No amounts/dates are
visible on the timeline itself; the app's history is derived from
loan records, not copied as free text.

## Approved screens (Phase 1)

1. **Home** — totals (total given out, total to get back, total I owe,
   overdue), yellow/red card counts, overdue list. ListKori-style
   summary cards.
2. **Borrowers list** — Status filter (All / Done / In progress /
   Not started) + search by name. Card per borrower: name, ordinal
   label, status, stored total in ৳, card badge if any.
3. **Borrower detail** — all profile fields above + loan history table
   (১ম বার …) + card status + mismatch flag if stored total differs
   from the sum of loans.
4. **Lenders list + detail** — 4 lenders, their given history
   (amount + given date only), stored total in ৳.
5. **Add Borrower / Add Loan** — real form using the 11 registration
   fields (see Data model: the form collects borrower profile fields
   plus first-loan fields).
6. **History timeline** — chronological লেনদেনের ইতিহাস, derived from
   loan given/repaid events.
7. **Principles** — আমাদের মূলনীতি in-app, 8 sections (headings as
   above; full body text to be supplied — see Gaps).
8. **Settings** — light / dark / system theme, JSON backup
   (export / import, same dialog pattern as Our OS), about + no-interest
   note. No account settings in Phase 1.

## Data model (decisions locked here)

- `Person`: `id` (stable, e.g. `b01`…`b24`, `l01`…`l04` for seed;
  a person who is both borrower and lender is **one** `Person` with
  `roles: {borrower, lender}`), `ordinalLabel` (`১ম ব্যক্তি`),
  `name`, `status` (`Done` / `In progress` / `Not started`, borrowers
  only), `phone`, `fatherOrHusbandName`, `expenseCategory`
  (খরচের খাত), `witnessName`, `witnessPhone`, `presentAddress`,
  `permanentAddress`, `totalTaka` (stored, nullable — never computed),
  `created`.
- `Loan`: `id`, `personId` (the link Notion lacks), `kind`
  (`borrow` | `lend`), `ordinal` (`১ম বার`), `amountTaka` (int, > 0),
  `takenDate` / `givenDate` (one date field, `date`, plus kind),
  `promisedDate` (borrow only, nullable), `actualRepaymentDate`
  (borrow only, nullable), `note` (মন্তব্য), `created`.
  A loan is repaid when `actualRepaymentDate` is set; it is overdue
  when `promisedDate` is before today and `actualRepaymentDate` is null.
- `HistoryEvent`: derived, not stored separately in Phase 1 —
  `{id, date, personId, kind: given | repaid, amountTaka, title}`.
  Title format follows Notion: `১ম ব্যক্তিকে ২৫০০ টাকা ঋণ প্রদান`.
- Card rule (locked interpretation, see Gaps): per person, count
  overdue unpaid borrow-loans. Each overdue loan = 1 yellow card.
  2 yellows = 1 red card (so 2 overdue loans = 1 red, 3 = 1 red + 1
  yellow). Yellow badge = "large loans stopped"; red badge = "all
  loans stopped". Cards are computed, never stored.
- Storage (Phase 1): one JSON document under SharedPreferences key
  `qard-hasanah-v1`, shape `{version: 1, persons: [...], loans: [...]}`
  — same pattern as Our OS `myos-v1` (`{version, systems, items}`).
  No server, no account.
- Theme (ListKori look, approximate tokens — original, not extracted):
  cream background, deep teal primary, orange accent, mint cards,
  rounded cards (12dp), green tick circles. Light / dark / system.

## Phases

- **Phase 1 (this plan, Tasks 1–16):** local-first Flutter app, all
  8 screens, seed data from Notion, offline, JSON backup, CI APK.
  No push notifications. No cloud. Shippable on its own.
- **Phase 2 (Tasks 17–24):** cloud sync — Firebase Firestore +
  FCM push, workspace invite/access-key, roles, activity feed.
  Phase 2 does not start until Phase 1 is merged **and** the user
  supplies a Firebase project (see "What Phase 2 needs from the user").
  Phase 2 keeps Phase 1's local store as the offline cache; it adds a
  sync layer, it does not replace the models.

## What Phase 2 needs from the user (nothing invented)

- A Firebase project (created by the user in Firebase Console), with
  Firestore enabled.
- `google-services.json` (Android) and `GoogleService-Info.plist`
  (iOS, only if iOS sync is wanted) for that project, placed in the
  repo by the user — the plan never invents these files or their values.
- FCM enabled for that project, for push notifications.
- A decision on access-key format (proposed: 6-character code like
  ListKori, but not decided) and on who is admin vs member.
- The 4 management members' display names for the activity feed
  (who did what must show a name, not an anonymous key).

## Spec gaps (found while writing the design)

1. Card counting: Notion says "miss the deadline = 1 yellow, 2 yellows
   = 1 red" but not whether cards are per loan, per person, or
   cumulative over time, nor whether a repaid-late loan clears its card.
   Plan assumes per-person count of currently overdue unpaid loans.
   User to confirm.
2. Borrower ১ম ব্যক্তি dates differ between two loads of the Notion
   page — seed dates are the latest re-read, flagged as unverified.
3. Principles body text: only section headings were captured; full
   Bengali body text was not. The app ships headings + the short
   summaries in this design until the user supplies the full text.
4. Registration form: ambiguous whether it registers a new borrower
   or records a new loan for an existing borrower. Plan treats it as
   both — Add Borrower collects profile fields, Add Loan collects
   loan fields, and the 11 fields are split across the two forms.
5. History Assign/Status: mostly empty in Notion; the app derives
   Assign from the loan's person and the acting member (Phase 2).
6. Access-key format, admin/member roles, and whether a member can
   delete (not just add) — not decided. Phase 2 tasks are written so
   they block on these decisions rather than guessing them.
7. Onboarding illustrations: ListKori has flat illustrations (list,
   memo, analytics, family). No original illustrations exist yet;
   Phase 1 ships a text/colour onboarding placeholder, not copied art.
