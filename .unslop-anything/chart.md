# Chart: Qard Hasanah (কর্যে হাসানা)

- Stack: Flutter (Android + web + Windows/iOS CI), Material 3.
- Product: interest-free (Qard Hasanah) loan ledger for one admin's
  group and for individuals/groups generally. Top tasks: see who
  owes what; add a loan; record a repayment; back up / restore.
- Brand (user-approved, do not re-flag): HisabBoi-adapted look —
  emerald on pale ground, white cards, serif Bengali headings
  (Noto Serif Bengali), Noto Sans Bengali body, কর্য logo mark,
  center-docked + speed dial, top-bar bell for activity.
- Language: English default, Bengali secondary (Round 3). Amounts
  always ৳. Stored statuses stay English; display localizes.
- Accepted exceptions:
  - `unvirtualized-list` detector hits: lists render eagerly inside
    ledger cards. Data is group-scale (dozens of borrowers; activity
    capped at 200 events; backups capped). Converting to slivers
    would break the grouped-card design for no measurable gain at
    this scale. Revisit if a workspace passes ~500 rows.
  - Material icons in tinted chips (user's useanimations rule is
    for web/React surfaces; Flutter keeps Material icons).
- Visits: on.
