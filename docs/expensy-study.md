# Expensy design-language study (for Qard Hasanah restyle)

Source: `~/workspace/expensy-ref` (mina-android/Expensy v1.2.6, Flutter + Dart,
Material 3, GPL-3.0). Local-first personal finance tracker. Read-only study —
no code copied; patterns below are adapted, not ported verbatim.

## 1. Color tokens

- Built on `ColorScheme.fromSeed` (Material 3), not hand-picked surfaces.
  Default seed violet `0xFF6750A4`; 29 named seeds available (teal `0xFF006874`,
  forest `0xFF1B5E20`, mint `0xFF00695C`, gold `0xFFF9A825`, …). Optional
  Material You dynamic color (Android 12+) and a pitch-black AMOLED dark mode
  (`surface: black`, containers `0xFF0A0A0A`–`0xFF222222`).
- Light/dark both derive from the same seed — one token set, two brightnesses.
- Semantic constants: success `0xFF2E7D32`, danger `0xFFC62828`,
  warning `0xFFE65100`, teal `0xFF00897B`, assets blue `0xFF1565C0`,
  gold `0xFFB8860B`. Pace tiers: ratio > 1.0 danger, ≥ 0.85 warning, else success.
- Surfaces are flat: cards use `surfaceContainerHighest` at 30% alpha, zero
  elevation, plus a hairline border (`outlineVariant` at 40% alpha). Depth comes
  from tint + border, not shadow — except dialogs (8), sheets (10), menus (6).
- Per-tab accent colors in the nav indicator: Home blue, Transactions green,
  Recurring purple, Accounts orange, Budgets pink, More teal (lighter in dark).

## 2. Typography

- Material 3 default text theme, with a user-selectable Google Font
  (Plus Jakarta Sans, DM Sans, Inter, Nunito Sans, Space Grotesk, Outfit,
  Sora, Poppins, Nunito, or system default). Bengali (`বাংলা`) is supported.
- Headings: `headlineSmall`, weight 800, letter-spacing −0.4; dialog titles
  weight 800, letter-spacing −0.3. Amounts weight 800; labels weight 700.
- Secondary text: `onSurface` at 55–65% alpha; section labels 11 px, uppercase,
  weight 700, letter-spacing 1.2; summary-chip labels 10 px uppercase, values
  14 px weight 800. Body copy in dialogs at 75% alpha, line-height 1.4.

## 3. Spacing / radius / elevation

- Screen padding: horizontal 14–16 px; list bottom padding ~110 px so the
  floating nav never covers content. Header: top = status bar + 14, sides 20/16.
- Radii: cards 20, hero card 24, dialogs 24, bottom sheets 24 (top only),
  nav bar 22, FAB squircle 20, segmented control 16 (inner pill 12), inputs 12,
  list tiles 16, snackbars 16, icon tiles = size/4 (squircle).
- Motion: 300 ms system-aware durations; add/edit forms slide up + fade
  (`easeOutCubic`, 0.06 offset); nav switches in 120 ms; segmented control 200 ms.

## 4. Shared components (`lib/widgets/`)

- `FintechHeader`: edge-to-edge, transparent AppBar, bold title + 12.5 px
  subtitle, frosted 40 px circular action buttons (`FintechCircleButton`).
- `FintechHeroCard`: gradient (accent 8% → surface), radius 24, hairline border,
  soft shadow — the single "hero" total at the top of Home.
- `FintechContainedLedger`: one rounded container (radius 22) holding grouped
  rows with hairline dividers indented 68 px — the recent-activity pattern.
- `FintechSummaryChip`: tinted container, colored border, uppercase label +
  bold value (used for They-owe-me / I-owe-them / Net).
- `FintechSegmentedControl`: pill container (radius 16) replacing TabBars;
  selected pill is solid in light, tinted in dark, with optional count badge.
- `FintechFab` (56 px squircle, gradient + glow shadow) and
  `FintechExtendedFab` (48 px pill with icon + label).
- `CategoryDot`: 44 px squircle, 15% tint, icon at 48% size, color-coded.
- `EmptyState`: 64 px icon at 20% alpha, 17 px message (w600), 13 px sub-message.
- `SectionHeader`: 11 px uppercase label. `FintechReminderToggle`: icon +
  title + switch in a tinted container, expandable child. `FintechDateField`:
  tap-to-open date picker styled as an input.
- Custom `AppNumericKeypad` with expression evaluation; system keyboard is
  suppressed on amount fields. Haptics on taps/selections.

## 5. Navigation

- `MainShell`: 6 tabs — Home, Transactions, Recurring, Accounts, Budgets, More —
  in a floating `NavigationBar` (height 64, radius 22, border + shadow,
  labels hidden, per-tab indicator tint). State kept via `FadeIndexedStack`;
  back press returns to Home first. A "More" hub groups Tools / Analytics /
  Data & Settings. Deep links (home-widget quick-add) push a slide-up form on
  top of the shell. Onboarding is a 7-step indexed stack (language → welcome/
  restore → name → currency → account → card → notifications).

## 6. How money is displayed

- `formatAmount`: `NumberFormat.currency`, symbol + space, 2 decimals;
  BDT `৳` is a first-class currency. Hide-balance toggle on Home.
- Amounts are colored by direction (green in / red out); transfers are neutral.
- Home: hero total → month in/out summary → accounts carousel + cards carousel
  (horizontal, with "+ Add" tile) → one-tap preset chips → recent 5 in a ledger.
- Transactions: date-grouped list, search + filters (all/income/expense/
  transfer, account, amount range, category family), long-press multi-select
  with selection mode, memoized filtering. Each row: category dot, name, note/
  account, amount, date.
- Accounts: two sub-tabs (Accounts / Cards); debit cards show the linked bank
  account's live balance (no double-counting); type badges beside names.
- Budgets: progress bar per category with pace-tier color, rollover envelope
  (unused allowance carries to next period), "Safe-to-Spend" daily pacer,
  over-budget count in the header. Goals tab: target vs saved progress bars.
- Lended money: people list sorted overdue-first, then by |balance| desc,
  then A–Z; 14-color avatar rotation; person detail screen with per-person
  lent/borrowed entries, due dates, reminders, settled state.

## 7. Interaction patterns

- Add/edit = modal bottom sheet (`isScrollControlled`) or full-screen slide-up
  form; never inline editing. Destructive actions = themed dialog (radius 24).
- Filters live in a sheet; search is inline at the top of lists.
- Long-press multi-select on transactions; tap a row to open its detail.
- Pull-to-refresh is not used; state is reactive (`Provider`) — lists update
  live. Notifications/reminders are opt-in per item with a time picker.

## 8. What adapts well to Qard Hasanah

- Seed-based M3 theming + AMOLED dark mode; keep Qard's teal/green identity as
  the seed instead of violet. Flat tinted cards + hairline borders (replaces
  the cream/mint look without losing warmth).
- `FintechHeroCard` for total outstanding / total lent; `FintechSummaryChip`
  trio for "They owe me / I owe them / Net" on the people screen.
- `FintechContainedLedger` for loan history and the activity feed; date-grouped
  rows with category dots (borrower avatar dot instead of category icon).
- Lended-people pattern almost 1:1: overdue-first sort, avatar color rotation,
  person detail screen, due-date reminders, settled state — this is exactly
  the borrowers/lenders + yellow/red card logic.
- Floating 6-tab nav → Qard's tabs (Home, People, Loans, Activity, Workspace/
  More); segmented control for Borrowers/Lenders and Given/Received filters.
- Bottom sheets for add-loan / add-person / record-payment; slide-up forms;
  `FintechDateField` for due dates; `FintechReminderToggle` for due reminders.
- Empty states, section headers, summary chips, and the ৳ amount formatting
  (already supports BDT). Progress bars → repayment progress per loan.
- Workspace sync status can live as a small chip in the header (like the
  hide-balance / sync indicators), not as a separate screen.

## 9. What does NOT fit (do not copy)

- Anything implying interest, fees, or profit: interest-bearing loans,
  certificates / time deposits with yield, "Safe-to-Spend" pacer, net-worth
  roll-up, savings goals, wishlist, investments, gold holdings, credit cards
  and credit limits, income/expense framing (a loan given is not an "expense",
  a repayment is not "income").
- Account/carousel model (bank/cash/wallet/card accounts) — Qard has people,
  not accounts; do not add account screens.
- Currency converter, exchange rates, Wrapped/statistics analytics, export/
  backup hub — out of scope for a loan tracker (keep only what Qard already has).
- Preset one-tap transactions and the expression keypad — loan amounts are
  entered deliberately, not as quick presets.
- Onboarding's account/card setup flow — Qard onboarding is workspace key +
  people, not bank accounts.
