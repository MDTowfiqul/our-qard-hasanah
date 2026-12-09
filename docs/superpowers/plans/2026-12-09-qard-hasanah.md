# কর্যে হাসানা / Qard Hasanah Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the কর্যে হাসানা / Qard Hasanah app as a local-first Flutter app in Phase 1 (all Notion screens, ListKori look, seed data from Notion, offline, JSON backup, CI APK), then add live multi-member sync in Phase 2.

**Architecture:** Flutter + Dart, Material 3, forked from the existing Our OS code (`~/workspace/our-os-build`: single `lib/main.dart`, SharedPreferences JSON storage, seed data, JSON backup, GitHub Actions CI). Phase 1 keeps that pattern with richer models (`Person`, `Loan`) and a proper person-ID link Notion lacks. Phase 2 adds a Firebase Firestore + FCM sync layer on top of the same local store, which stays the offline cache.

**Tech Stack:** Flutter (stable, Dart SDK ^3.13.7 as in Our OS `pubspec.yaml`), `shared_preferences: ^2.2.0`, `flutter_test`, `flutter_lints`. Phase 2 only: `firebase_core`, `cloud_firestore`, `firebase_messaging` — added in Phase 2, not Phase 1.

**Spec:** `docs/superpowers/specs/2026-12-09-qard-hasanah-design.md`

## Global Constraints

- Bengali labels exactly as in Notion — ঋণ গ্রহণকারী, ঋণ প্রদানকারী, মোট ঋণের আদান প্রদান, খরচের খাত, সাক্ষীর নাম, ঋণ গ্রহণের তারিখ, ঋণ পরিশোধের ওয়াদা বন্ধ তারিখ, ঋণ পরিশোধের তারিখ, মন্তব্য, আমাদের মূলনীতি, রেজিস্ট্রেশন ফর্ম, লেনদেনের ইতিহাস.
- Amounts in ৳, stored as integer Taka. No `$` anywhere in UI, copy, or code. No interest anywhere.
- Totals are a stored field (`totalTaka`), never computed. Compute the loan sum only to flag a mismatch; never overwrite the stored total.
- Offline-first in Phase 1. No login in Phase 1. In Phase 2 the only login is the workspace access key.
- Do NOT copy ListKori code, images, fonts, or Firebase config. Copy its look only: cream background, deep teal, orange accent, mint cards, rounded cards, green tick circles, bottom navigation + big Add button, search.
- Seed fixtures list names and Status only. No phone numbers in docs or seed fixtures; phone fields exist in the model and start empty in seed data.
- App name: কর্যে হাসানা / Qard Hasanah. Proposed repo: `our-qard-hasanah`, Flutter package `qard_hasanah`.
- Every task: failing test first (TDD), then minimal implementation, then run tests, then commit.

## Review Focus

- An amount typed as `0`, `-500`, `2,500.50`, or `$3,500` is not a valid loan — a reasonable person expects the form to reject it and keep showing ৳, not to save a zero/negative/decimal loan. Test pinned in Task 11.
- A promised repayment date before the taken date, or an actual repayment date before the taken date, is not a valid loan — a reasonable person expects a validation error, not a loan that is overdue on the day it was taken. Test pinned in Task 11.
- A stored total that does not equal the sum of a person's loans (e.g. ১ম ব্যক্তি: stored 3,500, loans sum 5,500) is a mismatch to flag, not an error to silently fix — a reasonable person expects to see the flag and keep the stored total. Test pinned in Task 3.
- Tamim, Zahidul Islam, and Nadim are in both the borrower list and the lender list — a reasonable person expects one person record, not two people with the same name. Test pinned in Task 5.
- Saving the same loan twice (offline retry, double-tap on Save) must not create two loans — a reasonable person expects one loan, not a duplicate. Test pinned in Task 20 (Phase 2) and Task 4 (Phase 1, same-ID upsert).

---

## File Structure

Copy `~/workspace/our-os-build` as the starting point, then split the
single `lib/main.dart` (Our OS) into focused files — the Qard Hasanah
models are richer than `OsSystem`/`OsItem`, so a single file would be
unwieldy. Files that change together live together.

- `pubspec.yaml` — package `qard_hasanah`, version `1.0.0+1`, deps as in Tech Stack
- `lib/main.dart` — app entry, `QardHasanahApp`, theme wiring, storage key
- `lib/models.dart` — `Person`, `Loan`, `HistoryEvent`, `CardResult`
- `lib/cards.dart` — `CardCalculator.cardsFor`, `totalMismatch`
- `lib/seed.dart` — `seedPersons()`, `seedLoans()`, `seedHistoryTitles()`
- `lib/store.dart` — `QardStore.load()`, `QardStore.save()`, upsert/delete, JSON backup helpers
- `lib/theme.dart` — `QardTheme.light()`, `QardTheme.dark()`, colour tokens
- `lib/screens/home_screen.dart` — `HomeScreen`
- `lib/screens/borrowers_screen.dart` — `BorrowersScreen`
- `lib/screens/borrower_detail_screen.dart` — `BorrowerDetailScreen`
- `lib/screens/lenders_screen.dart` — `LendersScreen`, `LenderDetailScreen`
- `lib/screens/loan_form.dart` — `showBorrowerDialog`, `showLoanDialog`
- `lib/screens/history_screen.dart` — `HistoryScreen`
- `lib/screens/principles_screen.dart` — `PrinciplesScreen`
- `lib/screens/settings_screen.dart` — `SettingsScreen`, backup dialog
- `lib/screens/onboarding_screen.dart` — `OnboardingScreen` (placeholder art)
- `lib/sync/` (Phase 2 only) — `sync_service.dart`, `workspace.dart`, `activity.dart`
- `test/models_test.dart`, `test/cards_test.dart`, `test/store_test.dart`, `test/seed_test.dart`, `test/widget_test.dart`, `test/sync_test.dart` (Phase 2)
- `.github/workflows/build.yml` — copied from Our OS, renamed to Qard Hasanah

---

### Task 1: Scaffold the repo from Our OS

**Files:**
- Create: `pubspec.yaml`, `lib/main.dart` (scaffold only), `.github/workflows/build.yml`, `README.md`, `LICENSE.md`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: Our OS code at `~/workspace/our-os-build` (copy, do not modify the original)
- Produces: Flutter package `qard_hasanah`, `void main() => runApp(const QardHasanahApp())`, app title `কর্যে হাসানা`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('Qard Hasanah loads the home screen', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  expect(find.text('কর্যে হাসানা'), findsOneWidget);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — `QardHasanahApp` not defined

- [ ] **Step 3: Implement the scaffold in `lib/main.dart`**

Copy `~/workspace/our-os-build` to the new repo `our-qard-hasanah`, rename
package `our_os` to `qard_hasanah` in `pubspec.yaml` (name, description
`Qard Hasanah - interest-free loan tracker`), delete the Our OS
`OsSystem`/`OsItem` code, and leave a minimal `QardHasanahApp` that
shows the title `কর্যে হাসানা`. Copy `.github/workflows/build.yml`
from the Our OS zip, rename job to `Build Qard Hasanah` and artifacts
to `qard-hasanah-web` / `qard-hasanah-apk`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml lib/main.dart test/widget_test.dart .github/workflows/build.yml README.md LICENSE.md
git commit -m "feat: scaffold qard_hasanah from Our OS"
```

### Task 2: Models — Person, Loan, HistoryEvent

**Files:**
- Create: `lib/models.dart`
- Test: `test/models_test.dart`

**Interfaces:**
- Consumes: nothing
- Produces: `Person.fromJson(Map<String, dynamic>)`, `Person.toJson()`, `Loan.fromJson(Map<String, dynamic>)`, `Loan.toJson()`, `HistoryEvent.fromLoan(Loan loan, Person person)`, `String formatTaka(int amountTaka)` returning e.g. `৳3,500`

- [ ] **Step 1: Write the failing test**

```dart
test('Person round-trips through JSON with all Notion fields', () {
  final p = Person(id: 'b01', ordinalLabel: '১ম ব্যক্তি', name: 'তানভীর রবিন', status: 'Done', phone: '', fatherOrHusbandName: '', expenseCategory: 'ব্যক্তিগত', witnessName: 'MD. Towfiqul Islam', witnessPhone: '', presentAddress: '', permanentAddress: '', totalTaka: 3500, roles: {'borrower'}, created: 0);
  expect(Person.fromJson(p.toJson()).name, 'তানভীর রবিন');
  expect(Person.fromJson(p.toJson()).totalTaka, 3500);
});
test('Loan round-trips; repaid means actualRepaymentDate is set', () {
  final l = Loan(id: 'l1', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: '2023-08-26', actualRepaymentDate: null, note: '', created: 0);
  expect(Loan.fromJson(l.toJson()).amountTaka, 2500);
  expect(l.isRepaid, isFalse);
});
test('formatTaka uses Taka, never dollars', () {
  expect(formatTaka(3500), '৳3,500');
  expect(formatTaka(3500).contains('\$'), isFalse);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models_test.dart`
Expected: FAIL — `Person` / `Loan` / `formatTaka` not defined

- [ ] **Step 3: Implement `Person`, `Loan`, `HistoryEvent`, `formatTaka` in `lib/models.dart`**

`Person` fields, in order: `id`, `ordinalLabel`, `name`, `status`
(`Done` | `In progress` | `Not started` | `''` for lenders),
`phone`, `fatherOrHusbandName`, `expenseCategory`, `witnessName`,
`witnessPhone`, `presentAddress`, `permanentAddress`,
`totalTaka` (`int?`, stored, nullable), `roles` (`Set<String>` of
`borrower`/`lender`), `created` (int ms). `Loan` fields: `id`,
`personId`, `kind` (`borrow` | `lend`), `ordinal` (`১ম বার`),
`amountTaka` (int), `date` (`yyyy-MM-dd`), `promisedDate` (`String?`),
`actualRepaymentDate` (`String?`), `note`, `created`.
`isRepaid` is `actualRepaymentDate != null`. `HistoryEvent.fromLoan`
builds the Notion-style title, e.g. `১ম ব্যক্তিকে ২৫০০ টাকা ঋণ প্রদান`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/models.dart test/models_test.dart
git commit -m "feat: add Person, Loan, HistoryEvent models"
```

### Task 3: Card calculator and total-mismatch flag

**Files:**
- Create: `lib/cards.dart`
- Test: `test/cards_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan` from Task 2
- Produces: `CardResult CardCalculator.cardsFor(String personId, List<Loan> loans, DateTime today)`, `int? totalMismatch(Person person, List<Loan> loans)`

- [ ] **Step 1: Write the failing test**

```dart
test('overdue unpaid loans give yellow cards; 2 yellows give 1 red', () {
  final loans = [Loan(id: 'a', personId: 'b04', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2000, date: '2022-11-12', promisedDate: '2022-11-19', actualRepaymentDate: null, note: '', created: 0), Loan(id: 'b', personId: 'b04', kind: 'borrow', ordinal: '২য় বার', amountTaka: 1500, date: '2023-01-29', promisedDate: '2023-03-29', actualRepaymentDate: null, note: '', created: 0)];
  final r = CardCalculator.cardsFor('b04', loans, DateTime(2026, 12, 9));
  expect(r.yellow, 0); expect(r.red, 1); expect(r.loansStopped, isTrue);
});
test('a repaid loan gives no card, even if it was late', () {
  final loans = [Loan(id: 'a', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: '2023-08-26', actualRepaymentDate: '2023-09-01', note: '', created: 0)];
  expect(CardCalculator.cardsFor('b01', loans, DateTime(2026, 12, 9)).yellow, 0);
});
test('stored total mismatch is flagged, never overwritten', () {
  final p = Person(id: 'b01', ordinalLabel: '১ম ব্যক্তি', name: 'তানভীর রবিন', status: 'Done', phone: '', fatherOrHusbandName: '', expenseCategory: '', witnessName: '', witnessPhone: '', presentAddress: '', permanentAddress: '', totalTaka: 3500, roles: {'borrower'}, created: 0);
  final loans = [Loan(id: 'a', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: '2023-08-26', actualRepaymentDate: null, note: '', created: 0), Loan(id: 'b', personId: 'b01', kind: 'borrow', ordinal: '২য় বার', amountTaka: 1000, date: '2022-09-04', promisedDate: '2023-08-26', actualRepaymentDate: null, note: '', created: 0), Loan(id: 'c', personId: 'b01', kind: 'borrow', ordinal: '৩য় বার', amountTaka: 2000, date: '2025-09-14', promisedDate: null, actualRepaymentDate: null, note: '', created: 0)];
  expect(totalMismatch(p, loans), 2000); // 5500 - 3500
  expect(p.totalTaka, 3500); // stored total unchanged
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/cards_test.dart`
Expected: FAIL — `CardCalculator` / `totalMismatch` not defined

- [ ] **Step 3: Implement `CardResult`, `CardCalculator.cardsFor`, `totalMismatch` in `lib/cards.dart`**

`CardResult` fields: `yellow` (int), `red` (int), `largeLoansStopped`
(`yellow > 0`), `loansStopped` (`red > 0`). Count overdue unpaid
borrow-loans for the person (`promisedDate` before `today`,
`actualRepaymentDate` null); each = 1 yellow; `red = yellow ~/ 2`,
`yellow = yellow % 2`. `totalMismatch` returns
`(sum of the person's borrow-loan amounts) - person.totalTaka`, or
`null` when `totalTaka` is null or the sums match.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/cards_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/cards.dart test/cards_test.dart
git commit -m "feat: add card calculator and total-mismatch flag"
```

### Task 4: Local store — SharedPreferences JSON, upsert, backup helpers

**Files:**
- Create: `lib/store.dart`
- Test: `test/store_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan` from Task 2
- Produces: `Future<QardStore> QardStore.load()`, `Future<void> QardStore.save()`, `void QardStore.upsertPerson(Person p)`, `void QardStore.upsertLoan(Loan l)`, `void QardStore.deleteLoan(String id)`, `String QardStore.exportJson()`, `bool QardStore.importJson(String json)`, storage key `qard-hasanah-v1`

- [ ] **Step 1: Write the failing test**

```dart
test('save then load round-trips persons and loans', () async {
  SharedPreferences.setMockInitialValues({});
  final s = await QardStore.load();
  s.upsertPerson(Person(id: 'b01', ordinalLabel: '১ম ব্যক্তি', name: 'তানভীর রবিন', status: 'Done', phone: '', fatherOrHusbandName: '', expenseCategory: '', witnessName: '', witnessPhone: '', presentAddress: '', permanentAddress: '', totalTaka: 3500, roles: {'borrower'}, created: 0));
  await s.save();
  final s2 = await QardStore.load();
  expect(s2.persons.length, 1); expect(s2.persons.first.name, 'তানভীর রবিন');
});
test('upserting the same loan id twice keeps one loan', () async {
  SharedPreferences.setMockInitialValues({});
  final s = await QardStore.load();
  final l = Loan(id: 'x1', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: null, actualRepaymentDate: null, note: '', created: 0);
  s.upsertLoan(l); s.upsertLoan(l); await s.save();
  expect((await QardStore.load()).loans.length, 1);
});
test('import rejects bad JSON and keeps existing data', () async {
  SharedPreferences.setMockInitialValues({});
  final s = await QardStore.load();
  expect(s.importJson('not json'), isFalse);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/store_test.dart`
Expected: FAIL — `QardStore` not defined

- [ ] **Step 3: Implement `QardStore` in `lib/store.dart`**

Same pattern as Our OS `_load` / `_save` (`myos-v1`): one JSON
document `{version: 1, persons: [...], loans: [...]}` under key
`qard-hasanah-v1`. On corrupt JSON, fall back to empty lists (do not
crash). `upsertPerson` / `upsertLoan` replace by `id`, else append —
this is the idempotency that prevents double-save duplicates.
`exportJson` returns the document JSON; `importJson` parses, validates
`version == 1` and list types, replaces state on success, returns
`false` on failure without touching existing state.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/store_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/store.dart test/store_test.dart
git commit -m "feat: add local SharedPreferences store"
```

### Task 5: Seed data from Notion

**Files:**
- Create: `lib/seed.dart`
- Test: `test/seed_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan` from Task 2
- Produces: `List<Person> seedPersons()`, `List<Loan> seedLoans()`, `List<String> seedHistoryTitles()`

- [ ] **Step 1: Write the failing test**

```dart
test('seed has 24 borrowers and 4 lenders, with exact Notion counts', () {
  final persons = seedPersons();
  expect(persons.where((p) => p.roles.contains('borrower')).length, 24);
  expect(persons.where((p) => p.roles.contains('lender')).length, 4);
  expect(persons.where((p) => p.status == 'Done').length, 6);
  expect(persons.where((p) => p.status == 'In progress').length, 5);
  expect(persons.where((p) => p.status == 'Not started').length, 13);
  expect(persons.map((p) => p.name), containsAll(['তানভীর রবিন', 'কাউসার আহমেদ', 'অন্তর নাথ', 'মোঃ তৌফিকুল ইসলাম', 'তামিম', 'মোঃ জাহিদুল ইসলাম', 'আশরাফুল ইসলাম নাদিম']));
});
test('a person in both lists is one Person with both roles', () {
  final tamim = seedPersons().where((p) => p.name == 'তামিম').toList();
  expect(tamim.length, 1);
  expect(tamim.first.roles, containsAll(['borrower', 'lender']));
});
test('seed loans include the verified Notion examples', () {
  final loans = seedLoans();
  expect(loans.where((l) => l.personId == 'b01').map((l) => l.amountTaka), containsAll([2500, 1000, 2000]));
  expect(loans.where((l) => l.personId == 'l01').map((l) => l.amountTaka), containsAll([10000, 1000]));
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/seed_test.dart`
Expected: FAIL — `seedPersons` not defined

- [ ] **Step 3: Implement `seedPersons`, `seedLoans`, `seedHistoryTitles` in `lib/seed.dart`**

Borrowers `b01`…`b24` with the names and Status from the design doc,
ordinal labels `১ম ব্যক্তি`…`২৪তম ব্যক্তি`, `phone: ''`,
`totalTaka` only where Notion verified it (borrower ১ম ব্যক্তি 3500,
২য় ব্যক্তি 5000, ৪র্থ ব্যক্তি 2000; lender ১ম ব্যক্তি 11000 — all
others `null`), `expenseCategory: 'ব্যক্তিগত'` where Notion showed it
for the checked borrowers. Lenders `l01`…`l04` are the same 4 names;
Tamim (`b22`/`l02`), Zahidul Islam (`b23`/`l03`), and Nadim
(`b24`/`l04`) are **one** `Person` each with `roles: {'borrower',
'lender'}` — do not create duplicate records. `seedLoans` includes
the verified examples from the design doc (borrower ১ম, ২য়, ৪র্থ;
lender ১ম). `seedHistoryTitles` returns the 25 history titles from
the design doc in order, starting with
`করযে হাসানা সংগঠনের যাত্রা শুরু`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/seed_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/seed.dart test/seed_test.dart
git commit -m "feat: add Notion seed data"
```

### Task 6: Theme — ListKori look

**Files:**
- Create: `lib/theme.dart`
- Modify: `lib/main.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: nothing
- Produces: `ThemeData QardTheme.light()`, `ThemeData QardTheme.dark()`, colour tokens `QardColors.cream`, `QardColors.teal`, `QardColors.orange`, `QardColors.mint`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('home uses the cream/teal theme, not Our OS dark green', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
  expect(scaffold.backgroundColor, QardColors.cream);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — `QardColors` not defined

- [ ] **Step 3: Implement `QardColors` and `QardTheme` in `lib/theme.dart`**

Cream background, deep teal primary, orange accent, mint card
colour, rounded cards (12dp, via `CardTheme`), green tick colour.
Wire `QardHasanahApp` in `lib/main.dart` to `QardTheme.light()`,
`QardTheme.dark()`, `ThemeMode.system`. All tokens are original
approximations of the ListKori look — no ListKori assets.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/theme.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add ListKori-style cream/teal theme"
```

### Task 7: Home screen — totals, overdue, cards

**Files:**
- Create: `lib/screens/home_screen.dart`
- Modify: `lib/main.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `QardStore`, `CardCalculator.cardsFor`, `formatTaka` from Tasks 2–4
- Produces: `HomeScreen({required List<Person> persons, required List<Loan> loans, required void Function(Person) onOpenPerson})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('home shows totals in Taka and the overdue list', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  expect(find.textContaining('৳'), findsWidgets);
  expect(find.textContaining('\$'), findsNothing);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — home shows no totals

- [ ] **Step 3: Implement `HomeScreen` in `lib/screens/home_screen.dart`**

Summary cards: total given out (sum of `lend` loans), total to get
back (sum of unpaid `borrow` loans), total I owe (not applicable in
Phase 1 seed — show `৳0` with label `মোট ঋণ`), overdue count, and
yellow/red card counts. Overdue list: borrowers with an overdue unpaid
loan, each with card badge. Wire it as the `home` of
`QardHasanahApp`. Totals on this screen are **display sums of loans**,
labelled as such — they are not the stored per-person totals.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/home_screen.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add home screen with totals and overdue list"
```

### Task 8: Borrowers list — Status filter + search

**Files:**
- Create: `lib/screens/borrowers_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `QardStore`, `CardCalculator.cardsFor` from Tasks 3–4
- Produces: `BorrowersScreen({required List<Person> persons, required List<Loan> loans, required void Function(Person) onOpenPerson})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('borrowers list filters by Status and searches by name', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('ঋণ গ্রহণকারী'));
  await tester.pumpAndSettle();
  expect(find.text('তানভীর রবিন'), findsOneWidget);
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
  expect(find.text('তানভীর রবিন'), findsOneWidget);
  expect(find.text('অন্তর নাথ'), findsNothing);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no borrowers screen

- [ ] **Step 3: Implement `BorrowersScreen` in `lib/screens/borrowers_screen.dart`**

List of borrower-role persons, search field (name + ordinal label),
`ChoiceChip` filters `All` / `Done` / `In progress` / `Not started`
(same pattern as Our OS `SystemScreen` chips). Each card: name,
ordinal label, status, stored total via `formatTaka` (or `—` when
`totalTaka` is null), card badge from `CardCalculator.cardsFor`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/borrowers_screen.dart test/widget_test.dart
git commit -m "feat: add borrowers list with Status filter and search"
```

### Task 9: Borrower detail — profile + loan history + mismatch flag

**Files:**
- Create: `lib/screens/borrower_detail_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan`, `CardCalculator.cardsFor`, `totalMismatch` from Tasks 2–3
- Produces: `BorrowerDetailScreen({required Person person, required List<Loan> loans, required void Function(Loan) onSaveLoan, required void Function(Loan) onDeleteLoan})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('borrower detail shows profile, loans, and the total-mismatch flag', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('ঋণ গ্রহণকারী'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('তানভীর রবিন'));
  await tester.pumpAndSettle();
  expect(find.text('১ম বার'), findsOneWidget);
  expect(find.textContaining('মোট'), findsWidgets);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no detail screen

- [ ] **Step 3: Implement `BorrowerDetailScreen` in `lib/screens/borrower_detail_screen.dart`**

Profile section with every field from Task 2 (name, father/husband,
phone, both addresses, খরচের খাত, witness name/phone, stored total).
Loan history table: one card per loan, `১ম বার` …, amount in ৳,
taken date, promised date, actual repayment date (or `—`), মন্তব্য,
green tick circle when repaid. Card badge from Task 3. If
`totalMismatch(person, loans)` is non-null, show a visible flag
(e.g. `মোট মিলছে না: সংরক্ষিত ৳3,500, ঋণের যোগফল ৳5,500`) and
**do not** change `person.totalTaka`.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/borrower_detail_screen.dart test/widget_test.dart
git commit -m "feat: add borrower detail with loan history"
```

### Task 10: Lenders list + detail

**Files:**
- Create: `lib/screens/lenders_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan`, `formatTaka` from Task 2
- Produces: `LendersScreen({required List<Person> persons, required List<Loan> loans, required void Function(Person) onOpenPerson})`, `LenderDetailScreen({required Person person, required List<Loan> loans})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('lenders list shows the 4 members', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('ঋণ প্রদানকারী'));
  await tester.pumpAndSettle();
  expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
  expect(find.text('তামিম'), findsOneWidget);
  expect(find.text('মোঃ জাহিদুল ইসলাম'), findsOneWidget);
  expect(find.text('আশরাফুল ইসলাম নাদিম'), findsOneWidget);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no lenders screen

- [ ] **Step 3: Implement `LendersScreen` and `LenderDetailScreen` in `lib/screens/lenders_screen.dart`**

List of lender-role persons (no Status filter — Notion lenders have
no Status column). Detail shows the same profile fields as Task 9
and the given history: amount in ৳ + given date only, per Notion's
3-column lender table. No promised/actual dates on lender loans.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/lenders_screen.dart test/widget_test.dart
git commit -m "feat: add lenders list and detail"
```

### Task 11: Add Borrower / Add Loan forms (11 registration fields)

**Files:**
- Create: `lib/screens/loan_form.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan`, `QardStore.upsertPerson`, `QardStore.upsertLoan` from Tasks 2, 4
- Produces: `Future<Person?> showBorrowerDialog(BuildContext context, Person? existing)`, `Future<Loan?> showLoanDialog(BuildContext context, String personId, Loan? existing)`, `String? validateAmount(String input)`, `String? validateLoanDates(String taken, String? promised, String? actual)`

- [ ] **Step 1: Write the failing test**

```dart
test('validateAmount rejects zero, negative, decimal, dollar, and comma input', () {
  expect(validateAmount('0'), isNotNull);
  expect(validateAmount('-500'), isNotNull);
  expect(validateAmount('2500.50'), isNotNull);
  expect(validateAmount('\$3,500'), isNotNull);
  expect(validateAmount('2,500'), isNotNull);
  expect(validateAmount('2500'), isNull);
});
test('validateLoanDates rejects a promised or actual date before the taken date', () {
  expect(validateLoanDates('2022-08-26', '2022-08-01', null), isNotNull);
  expect(validateLoanDates('2022-08-26', null, '2022-08-01'), isNotNull);
  expect(validateLoanDates('2022-08-26', '2023-08-26', null), isNull);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no loan form

- [ ] **Step 3: Implement `showBorrowerDialog` and `showLoanDialog` in `lib/screens/loan_form.dart`**

`showBorrowerDialog` collects the profile half of the 11 registration
fields: নাম, পিতা/স্বামীর নাম, সাক্ষীর নাম, সাক্ষীর মোবাইল নম্বর,
বর্তমান ঠিকানা, স্থায়ী ঠিকানা, খরচের খাত, ঋণ গ্রহনকারীর মোবাইল নম্বর.
`showLoanDialog` collects the loan half: ঋণের পরিমাণ, ঋণ গ্রহনের
তারিখ, ঋণ পরিশোধের তারিখ (promised), plus মন্তব্য and actual
repayment date when editing. Validation (both forms): name required;
amount must be a positive integer in Taka — `validateAmount` returns
an error string (non-null) for `0`, negative, decimal, `$`, or
comma-formatted input, and `null` for a valid integer; the dialog
shows that error and does not save. `validateLoanDates` returns an
error when the promised or actual date is before the taken date.
Date fields use `showDatePicker` (same pattern as Our OS
`showItemDialog`). Saving uses `QardStore.upsertLoan` (same-ID
upsert — see Task 4).

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/loan_form.dart test/widget_test.dart
git commit -m "feat: add borrower and loan forms with validation"
```

### Task 12: History timeline

**Files:**
- Create: `lib/screens/history_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `HistoryEvent.fromLoan` from Task 2, `seedHistoryTitles` from Task 5
- Produces: `HistoryScreen({required List<Person> persons, required List<Loan> loans})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('history shows loan events newest first', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('লেনদেনের ইতিহাস'));
  await tester.pumpAndSettle();
  expect(find.textContaining('ঋণ প্রদান'), findsWidgets);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no history screen

- [ ] **Step 3: Implement `HistoryScreen` in `lib/screens/history_screen.dart`**

Chronological list (newest first) of events derived from loans via
`HistoryEvent.fromLoan`: given events and repaid events, each with
date, person name, amount in ৳, and the Notion-style title. Seed
titles from `seedHistoryTitles` are shown only as the initial
history for seed loans that predate the app; new events are derived
from loans added in the app.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/history_screen.dart test/widget_test.dart
git commit -m "feat: add history timeline"
```

### Task 13: Principles screen

**Files:**
- Create: `lib/screens/principles_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: nothing (static content from the design doc)
- Produces: `PrinciplesScreen()`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('principles shows the 8 sections and the 4 members', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('আমাদের মূলনীতি'));
  await tester.pumpAndSettle();
  expect(find.textContaining('আমাদের উদ্দেশ্য'), findsOneWidget);
  expect(find.textContaining('সাক্ষী নীতি'), findsOneWidget);
  expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsWidgets);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no principles screen

- [ ] **Step 3: Implement `PrinciplesScreen` in `lib/screens/principles_screen.dart`**

The 8 sections from the design doc, each with its heading and the
short summary given there, plus the member list (the 4 lenders).
Full Bengali body text was not captured from Notion — ship the
headings + summaries, and leave a clearly marked constant at the top
of the file (`principlesBodyText`) for the user to supply the full
text later. Do not invent body text.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/principles_screen.dart test/widget_test.dart
git commit -m "feat: add principles screen"
```

### Task 14: Settings — theme + JSON backup

**Files:**
- Create: `lib/screens/settings_screen.dart`
- Modify: `lib/main.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `QardStore.exportJson`, `QardStore.importJson` from Task 4
- Produces: `SettingsScreen({required void Function(ThemeMode) onThemeChanged, required QardStore store})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('settings offers light, dark, and system theme', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('সেটিংস'));
  await tester.pumpAndSettle();
  expect(find.textContaining('Light'), findsOneWidget);
  expect(find.textContaining('Dark'), findsOneWidget);
  expect(find.textContaining('System'), findsOneWidget);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no settings screen

- [ ] **Step 3: Implement `SettingsScreen` in `lib/screens/settings_screen.dart`**

Theme picker (Light / Dark / System, persisted in SharedPreferences
under key `qard-hasanah-theme`), JSON backup dialog copied from Our
OS `showBackupDialog` (export: copy JSON; import: paste JSON, restore
via `QardStore.importJson`, show an error snackbar on invalid JSON),
and an about section stating the app is interest-free and data stays
on the device in Phase 1. No account settings in Phase 1.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/settings_screen.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add settings with theme and JSON backup"
```

### Task 15: Navigation shell — bottom nav + big Add button + onboarding

**Files:**
- Create: `lib/screens/onboarding_screen.dart`
- Modify: `lib/main.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: all screens from Tasks 7–14
- Produces: bottom navigation with tabs Home / ঋণ গ্রহণকারী / ঋণ প্রদানকারী / লেনদেনের ইতিহাস / সেটিংস, a central Add button opening `showBorrowerDialog` / `showLoanDialog`, `OnboardingScreen()` shown once

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('bottom nav switches between home, borrowers, lenders, history, settings', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('ঋণ গ্রহণকারী'));
  await tester.pumpAndSettle();
  expect(find.text('তানভীর রবিন'), findsOneWidget);
  await tester.tap(find.text('ঋণ প্রদানকারী'));
  await tester.pumpAndSettle();
  expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no bottom navigation

- [ ] **Step 3: Implement the navigation shell in `lib/main.dart` and `OnboardingScreen` in `lib/screens/onboarding_screen.dart`**

Bottom navigation (ListKori-style) with the 5 tabs above and a big
central Add button. Principles is reachable from Home and Settings.
Onboarding shows once (flag in SharedPreferences): three flat-colour
placeholder panels (loan, history, sync-coming) with original copy —
no copied ListKori illustrations. Tapping Add opens a choice:
Add Borrower / Add Loan.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/onboarding_screen.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add bottom navigation and onboarding"
```

### Task 16: Phase 1 verification — analyze, test, build web + APK

**Files:**
- Modify: `.github/workflows/build.yml` (if the build fails in CI)
- Test: all tests under `test/`

**Interfaces:**
- Consumes: everything in Tasks 1–15
- Produces: green CI, `flutter build web --release`, `flutter build apk --release`

- [ ] **Step 1: Write the failing check**

Run: `flutter analyze`
Expected: no issues (this is the check that must pass; if it fails, the task is the fix)

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`
Expected: all tests PASS, including the seed counts (24 borrowers, 4 lenders, 6/5/13 Status split) and the mismatch test (১ম ব্যক্তি: stored 3,500, loans sum 5,500, flag shown, stored total unchanged)

- [ ] **Step 3: Build web and APK locally**

Run: `flutter build web --release` then `flutter build apk --release`
Expected: both succeed; APK at `build/app/outputs/flutter-apk/app-release.apk`

- [ ] **Step 4: Push and verify CI**

Run: `git push origin main`
Expected: GitHub Actions job `Build Qard Hasanah` green, with
`qard-hasanah-web` and `qard-hasanah-apk` artifacts. If CI fails,
fix in this task only (workflow or build config), then re-push.

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "chore: verify Phase 1 build and CI"
```

**Phase 1 is done when Tasks 1–16 are green and the APK installs with
the 24 borrowers, 4 lenders, and the 8 screens working offline.
Do not start Phase 2 until Phase 1 is merged.**

---

## Phase 2 — Live sync (starts only after Phase 1 is merged AND the user supplies the Firebase inputs)

Phase 2 keeps the Phase 1 local store as the offline cache and adds a
sync layer. It does **not** replace `Person`, `Loan`, or `QardStore`.
No push notification works until the Firebase inputs below exist.
Do not invent credentials, project IDs, or `google-services.json`.

**What Phase 2 needs from the user, before Task 19:**
- A Firebase project created by the user in Firebase Console, Firestore enabled.
- `google-services.json` (Android) and `GoogleService-Info.plist` (iOS, only if wanted) for that project, placed in the repo by the user.
- FCM enabled for that project.
- A decision on access-key format (proposed: 6-character code like ListKori — not decided) and on admin vs member roles (can a member delete, or only add?).
- The 4 management members' display names for the activity feed.

### Task 17: Sync data model + local activity feed (no Firebase yet)

**Files:**
- Create: `lib/sync/activity.dart`
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `Person`, `Loan` from Task 2
- Produces: `ActivityEvent({required String id, required String actorName, required String action, required String personId, required int amountTaka, required DateTime at})`, `String ActivityEvent.describe()` e.g. `Towfiqul added a ৳2,500 loan for ১ম ব্যক্তি`, `List<ActivityEvent> activityFromLoans(List<Loan> loans)`

- [ ] **Step 1: Write the failing test**

```dart
test('activity describes who did what, in Taka', () {
  final e = ActivityEvent(id: 'e1', actorName: 'Towfiqul', action: 'added loan', personId: 'b01', amountTaka: 2500, at: DateTime(2026, 12, 9));
  expect(e.describe(), contains('Towfiqul'));
  expect(e.describe(), contains('৳2,500'));
  expect(e.describe().contains('\$'), isFalse);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `ActivityEvent` not defined

- [ ] **Step 3: Implement `ActivityEvent` in `lib/sync/activity.dart`**

Local-only feed: every add / repayment / edit in Phase 1 appends an
`ActivityEvent` (actor = `You` in Phase 1, replaced by the member's
display name in Phase 2). Store events in the same JSON document
under key `activity` (cap at 200 events, oldest dropped).

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/sync/activity.dart test/sync_test.dart
git commit -m "feat: add local activity feed model"
```

### Task 18: Workspace + access key (local stub, join flow UI)

**Files:**
- Create: `lib/sync/workspace.dart`
- Modify: `lib/screens/settings_screen.dart`
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `ActivityEvent` from Task 17
- Produces: `Workspace({required String id, required String name, required String accessKey, required List<String> memberNames})`, `Future<Workspace?> joinWorkspace(String accessKey)`, `String generateAccessKey()` (6 characters, A–Z/0–9, excluding 0/O/1/I)

- [ ] **Step 1: Write the failing test**

```dart
test('access key is 6 unambiguous characters', () {
  final key = generateAccessKey();
  expect(key.length, 6);
  expect(key.contains(RegExp(r'[0O1I]')), isFalse);
});
test('joining with a wrong key returns null', () async {
  expect(await joinWorkspace('WRONG!'), isNull);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `generateAccessKey` / `joinWorkspace` not defined

- [ ] **Step 3: Implement the workspace stub in `lib/sync/workspace.dart`**

Local stub only: `generateAccessKey` returns a 6-character code;
`joinWorkspace` validates format and returns `null` for now, with a
`TODO(Phase 2, Task 19)` where the Firestore lookup goes. Add a
Settings section "Workspace" with Join / Create workspace UI that
calls these functions and shows "Sync coming — Phase 2" until Task 19
lands. Do not claim sync works in this task.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/sync/workspace.dart lib/screens/settings_screen.dart test/sync_test.dart
git commit -m "feat: add workspace and access-key stub"
```

### Task 19: Firestore sync layer (GATED — needs the user's Firebase project)

**Files:**
- Create: `lib/sync/sync_service.dart`
- Modify: `pubspec.yaml`, `lib/main.dart`, `android/app/google-services.json` (user-supplied, do not invent)
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `QardStore`, `Workspace`, `ActivityEvent` from Tasks 4, 17, 18
- Produces: `Future<void> SyncService.init()`, `Stream<List<Person>> SyncService.personsStream(String workspaceId)`, `Stream<List<Loan>> SyncService.loansStream(String workspaceId)`, `Future<void> SyncService.pushLoan(String workspaceId, Loan loan)`, `Future<void> SyncService.pushPerson(String workspaceId, Person person)`

- [ ] **Step 1: Confirm the gate before writing any code**

Check: Firebase project exists, Firestore enabled, and
`android/app/google-services.json` is present in the repo (placed by
the user). If any is missing, stop this task and report the missing
item to the user — do not invent it, do not proceed to Step 2.

- [ ] **Step 2: Write the failing test**

```dart
test('sync service is initialised only when Firebase config is present', () async {
  // With google-services.json present, SyncService.init() completes.
  // Without it, it throws a clear error naming the missing file.
  expect(() async => SyncService.init(), returnsNormally);
});
```

- [ ] **Step 3: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `SyncService` not defined

- [ ] **Step 4: Implement `SyncService` in `lib/sync/sync_service.dart`**

Add `firebase_core` and `cloud_firestore` to `pubspec.yaml` (versions
pinned at implementation time, latest stable that resolves).
Firestore layout: `workspaces/{workspaceId}/persons/{personId}`,
`workspaces/{workspaceId}/loans/{loanId}`,
`workspaces/{workspaceId}/activity/{eventId}`. `personsStream` /
`loansStream` are Firestore snapshots mapped through
`Person.fromJson` / `Loan.fromJson`. `pushLoan` / `pushPerson` write
by document ID (same ID as local — this is what makes retries
idempotent). Initialise Firebase in `lib/main.dart` before
`runApp`, only when the config file is present.

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 6: Commit**

```bash
git add lib/sync/sync_service.dart pubspec.yaml lib/main.dart test/sync_test.dart
git commit -m "feat: add Firestore sync layer"
```

### Task 20: Offline queue + conflict handling + idempotency

**Files:**
- Create: `lib/sync/sync_service.dart` (modify — queue section)
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `SyncService.pushLoan`, `QardStore.upsertLoan` from Tasks 4, 19
- Produces: `Future<void> SyncService.queueLoan(Loan loan)`, `Future<void> SyncService.flushQueue()`, `Loan resolveConflict(Loan local, Loan remote)`

- [ ] **Step 1: Write the failing test**

```dart
test('flushing the same queued loan twice writes it once', () async {
  final s = await QardStore.load();
  final l = Loan(id: 'q1', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: null, actualRepaymentDate: null, note: '', created: 0);
  await SyncService.queueLoan(l); await SyncService.queueLoan(l);
  await SyncService.flushQueue();
  expect((await QardStore.load()).loans.where((x) => x.id == 'q1').length, 1);
});
test('last write wins on the same loan id', () {
  final older = Loan(id: 'q1', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 2500, date: '2022-08-26', promisedDate: null, actualRepaymentDate: null, note: 'first', created: 1000);
  final newer = Loan(id: 'q1', personId: 'b01', kind: 'borrow', ordinal: '১ম বার', amountTaka: 3000, date: '2022-08-26', promisedDate: null, actualRepaymentDate: null, note: 'second', created: 2000);
  expect(resolveConflict(older, newer).amountTaka, 3000);
  expect(resolveConflict(newer, older).amountTaka, 3000);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `queueLoan` / `flushQueue` not defined

- [ ] **Step 3: Implement the offline queue in `lib/sync/sync_service.dart`**

Queue pending writes (by loan/person ID) in SharedPreferences under
`qard-hasanah-queue-v1`. `flushQueue` pushes them in order when
online, then clears them. Conflict rule (locked here): `resolveConflict`
returns the loan with the larger `created` timestamp on the same
document ID; the losing edit is not silently dropped — it is appended
to the activity feed as an edit event. No merge of field-level edits.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/sync/sync_service.dart test/sync_test.dart
git commit -m "feat: add offline queue and last-write-wins sync"
```

### Task 21: Push notifications via FCM (GATED — needs FCM enabled)

**Files:**
- Modify: `pubspec.yaml`, `lib/main.dart`, `lib/sync/sync_service.dart`
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `ActivityEvent` from Task 17, `SyncService` from Task 19
- Produces: `Future<void> SyncService.registerForPush(String workspaceId, String memberName)`

- [ ] **Step 1: Confirm the gate before writing any code**

Check: FCM is enabled for the user's Firebase project. If not, stop
this task and report it — do not promise push works, do not proceed.

- [ ] **Step 2: Write the failing test**

```dart
test('a new loan in the workspace creates a push payload with actor and amount', () {
  final payload = pushPayloadFor(ActivityEvent(id: 'e1', actorName: 'Tamim', action: 'added loan', personId: 'b01', amountTaka: 2500, at: DateTime(2026, 12, 9)));
  expect(payload['title'], contains('Tamim'));
  expect(payload['body'], contains('৳2,500'));
});
```

- [ ] **Step 3: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `pushPayloadFor` not defined

- [ ] **Step 4: Implement FCM registration and payload in `lib/sync/sync_service.dart`**

Add `firebase_messaging` to `pubspec.yaml`. `registerForPush`
requests permission, gets the FCM token, and stores it under
`workspaces/{workspaceId}/members/{memberName}`. `pushPayloadFor`
builds the notification title/body from an `ActivityEvent`
(ListKori-style: `[Workspace] Tamim added a ৳2,500 loan for
১ম ব্যক্তি`). Note in code: actual delivery is by FCM / Cloud
Functions or Firestore triggers — the app only registers the token
and builds the payload; the server-side trigger is out of scope for
this task and must be listed as a follow-up, not assumed to exist.

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 6: Commit**

```bash
git add lib/sync/sync_service.dart pubspec.yaml lib/main.dart test/sync_test.dart
git commit -m "feat: add FCM push registration"
```

### Task 22: Roles — admin vs member (GATED — needs the user's decision)

**Files:**
- Modify: `lib/sync/workspace.dart`, `lib/sync/sync_service.dart`
- Test: `test/sync_test.dart`

**Interfaces:**
- Consumes: `Workspace` from Task 18
- Produces: `bool Workspace.canDelete(String memberName)`, `bool Workspace.canAdd(String memberName)`

- [ ] **Step 1: Confirm the decision before writing any code**

Ask the user: can a member delete, or only add? Who is admin?
If unanswered, implement the safe default below and mark it in the
commit message as a default to confirm — do not guess silently.

- [ ] **Step 2: Write the failing test**

```dart
test('members can add but cannot delete by default', () {
  final w = Workspace(id: 'w1', name: 'Qard Hasanah', accessKey: 'ABC123', memberNames: ['Towfiqul', 'Tamim']);
  expect(w.canAdd('Tamim'), isTrue);
  expect(w.canDelete('Tamim'), isFalse);
});
```

- [ ] **Step 3: Run test to verify it fails**

Run: `flutter test test/sync_test.dart`
Expected: FAIL — `canDelete` / `canAdd` not defined

- [ ] **Step 4: Implement roles in `lib/sync/workspace.dart`**

Default (until the user decides otherwise): the workspace creator is
admin and can delete; other members can add and edit, but cannot
delete a person or a loan. Enforce in the UI (hide/disable Delete for
non-admins) and in Firestore rules (added in this task as a
`firestore.rules` file — rules are the enforcement, UI hiding is not).

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/sync_test.dart`
Expected: PASS

- [ ] **Step 6: Commit**

```bash
git add lib/sync/workspace.dart lib/sync/sync_service.dart firestore.rules test/sync_test.dart
git commit -m "feat: add admin/member roles (default: members cannot delete)"
```

### Task 23: Activity feed UI + notifications screen

**Files:**
- Create: `lib/screens/activity_screen.dart`
- Modify: `lib/main.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `ActivityEvent.describe` from Task 17, `SyncService` streams from Task 19
- Produces: `ActivityScreen({required List<ActivityEvent> events})`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('activity feed shows who added what, newest first', (tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(const QardHasanahApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Activity'));
  await tester.pumpAndSettle();
  expect(find.textContaining('added'), findsWidgets);
});
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/widget_test.dart`
Expected: FAIL — no activity screen

- [ ] **Step 3: Implement `ActivityScreen` in `lib/screens/activity_screen.dart`**

Newest-first list of `ActivityEvent.describe()` entries, with actor
name, amount in ৳, and time. In Phase 2, events come from the
Firestore activity collection; in Phase 1 they come from the local
feed (Task 17). Add an `Activity` tab to the bottom navigation.
Push notifications received via FCM (Task 21) open this screen.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/widget_test.dart`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add lib/screens/activity_screen.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add activity feed screen"
```

### Task 24: Phase 2 verification — migration, sync test, CI

**Files:**
- Modify: `.github/workflows/build.yml` (if the build fails in CI)
- Test: all tests under `test/`

**Interfaces:**
- Consumes: everything in Tasks 17–23
- Produces: green CI, Phase 1 data migrated to Firestore, two-device sync verified by the user on their phone

- [ ] **Step 1: Run the full test suite**

Run: `flutter test`
Expected: all tests PASS, including the idempotency test (Task 20)
and the roles test (Task 22)

- [ ] **Step 2: Verify migration from Phase 1 data**

Run: install the Phase 1 APK, add a loan offline, then install the
Phase 2 build and join the workspace with the access key.
Expected: the offline loan appears in Firestore once (not duplicated),
and the stored per-person totals are unchanged (no auto-sum on
migration).

- [ ] **Step 3: Verify two-device sync**

On two devices (or web + Android), add a loan on one and check the
other shows it live, with an activity entry and (if FCM is enabled)
a push notification naming the actor and the amount in ৳.
Expected: live update within seconds; no duplicate; no `$`.

- [ ] **Step 4: Build and push**

Run: `flutter analyze && flutter build web --release && flutter build apk --release && git push origin main`
Expected: CI green, `qard-hasanah-web` and `qard-hasanah-apk`
artifacts uploaded.

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "chore: verify Phase 2 sync and CI"
```

---

## Self-review (run against the design doc before implementation)

1. **Spec coverage:** Home (Task 7), Borrowers list (8), Borrower detail (9), Lenders (10), Add forms with the 11 registration fields (11), History (12), Principles (13), Settings/theme/backup (14), bottom nav + Add + onboarding (15), CI (16). Sync: activity model (17), workspace/access key (18), Firestore (19), offline queue/conflicts (20), FCM push (21), roles (22), activity UI (23), Phase 2 verification (24). Card rule (Task 3), no auto-sum (Tasks 3, 9, 24), ৳ (Tasks 2, 7–11), Bengali labels (Tasks 2, 8–13). All covered.
2. **Step scan:** each step is one action with a checkable result; test steps carry exact names/assertions with spec values (3,500 vs 5,500; 24/4/6/5/13 counts; 10,000 + 1,000 = 11,000). No step carries more than one decision.
3. **Type consistency:** `Person`/`Loan` fields defined once in Task 2 and reused verbatim in Tasks 3–5, 9–11, 19–20. `CardCalculator.cardsFor` / `totalMismatch` / `QardStore` / `formatTaka` / `seedPersons` / `seedLoans` / `validateAmount` / `validateLoanDates` / `resolveConflict` keep the same names and signatures throughout. `ActivityEvent.describe` / `pushPayloadFor` / `Workspace.canAdd` / `canDelete` are defined where first used.
4. **Review Focus:** all five failure modes have a test pinned to the owning task (amount validation → Task 11; date validation → Task 11; total mismatch → Task 3; one person, two roles → Task 5; duplicate save → Tasks 4 and 20).
5. **Proportion:** the plan is longer than the design doc's data tables because it must pin the 24-borrower seed, the card rule, and the Phase 1/Phase 2 split — but it contains signatures, test names, and assertions, not implementation bodies. No task writes the code for the implementer.
