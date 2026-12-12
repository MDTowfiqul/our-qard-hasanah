// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';
import 'loan_form.dart';

/// Lenders list (HisabBoi Transactions layout): serif header, three
/// summary cards, then ONE white card with divider rows. No Status
/// filter — Notion lenders have no Status column.
class LendersScreen extends StatelessWidget {
  const LendersScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;

  @override
  Widget build(BuildContext context) {
    final lenders = persons.where((p) => p.isLender).toList(growable: false);
    final summary = lenderSummary(persons, loans);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        QardScreenHeader(
          title: 'ঋণদাতা',
          subtitle: '${lenders.length} জন পরিচালনা সদস্য',
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QardSummaryCard(
                label: 'মোট প্রদান',
                value: formatTaka(summary.givenOut),
                icon: Icons.north_east,
                color: QardColors.emerald,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: 'সদস্য',
                value: '${summary.memberCount} জন',
                icon: Icons.group_outlined,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: 'ঋণ সংখ্যা',
                value: '${summary.loanCount} বার',
                icon: Icons.receipt_long_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        QardLedger(
          children: [
            for (final person in lenders)
              ListTile(
                leading: PersonAvatar(person.name),
                title: Text(person.name, overflow: TextOverflow.ellipsis),
                subtitle: Text(person.ordinalLabel),
                trailing: Text(
                  person.totalTaka == null
                      ? '—'
                      : formatTaka(person.totalTaka!),
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: scheme.onSurface),
                ),
                onTap: () => onOpenPerson(person),
              ),
          ],
        ),
      ],
    );
  }
}

/// Lender detail: profile + given history (amount + given date only,
/// per Notion's 3-column lender table — no promised/actual dates).
/// History rows are HisabBoi transaction rows: tinted icon square,
/// ordinal title, date line, colored amount on the right.
class LenderDetailScreen extends StatelessWidget {
  const LenderDetailScreen({
    super.key,
    required this.person,
    required this.loans,
    this.onSaveLoan,
    this.isAdmin = true,
    this.onSavePerson,
  });

  final Person person;
  final List<Loan> loans;
  final void Function(Loan)? onSaveLoan;

  /// Private details + contact section are admin-only.
  final bool isAdmin;
  final void Function(Person)? onSavePerson;

  @override
  Widget build(BuildContext context) {
    final given = loans
        .where((l) => l.personId == person.id && l.kind == 'lend')
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          if (onSavePerson != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'সম্পাদনা',
              onPressed: () async {
                final saved = await showBorrowerDialog(
                  context,
                  person,
                  isAdmin: isAdmin,
                );
                if (saved != null) onSavePerson!(saved);
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              PersonAvatar(person.name, size: 56),
              const SizedBox(width: QardSpacing.item),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      person.ordinalLabel,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface
                            .withAlpha(153),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: QardSpacing.item),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileRow(
                    label: 'ঋণ প্রদানকারী',
                    value: person.ordinalLabel,
                  ),
                  ProfileRow(label: 'নাম', value: person.name),
                  if (isAdmin) ...[
                    ProfileRow(
                      label: 'পিতা/স্বামীর নাম',
                      value: person.fatherOrHusbandName,
                    ),
                    ProfileRow(label: 'মোবাইল নম্বর', value: person.phone),
                    ProfileRow(label: 'সাক্ষীর নাম', value: person.witnessName),
                    ProfileRow(
                      label: 'সাক্ষীর মোবাইল নম্বর',
                      value: person.witnessPhone,
                    ),
                    ProfileRow(
                      label: 'বর্তমান ঠিকানা',
                      value: person.presentAddress,
                    ),
                    ProfileRow(
                      label: 'স্থায়ী ঠিকানা',
                      value: person.permanentAddress,
                    ),
                  ],
                  ProfileRow(
                    label: 'মোট ঋণের আদান প্রদান',
                    value: person.totalTaka == null
                        ? '—'
                        : formatTaka(person.totalTaka!),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QardSpacing.item),
          if (isAdmin) ContactChips(person: person) else const AdminOnlyNote(),
          const SizedBox(height: QardSpacing.section),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const QardSectionHeader('ঋণ প্রদান ইতিহাস'),
              if (onSaveLoan != null)
                FilledButton.icon(
                  onPressed: () async {
                    final saved = await showLoanDialog(
                      context,
                      person.id,
                      null,
                      kind: 'lend',
                      ordinal: loanOrdinal(given.length + 1),
                    );
                    if (saved != null) onSaveLoan!(saved);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('যোগ করুন'),
                ),
            ],
          ),
          const SizedBox(height: QardSpacing.tight),
          if (given.isEmpty)
            const QardLedger(
              children: [
                QardEmptyState(
                  icon: Icons.volunteer_activism_outlined,
                  message: 'কোনো ঋণ প্রদান নেই',
                  submessage: 'প্রথম প্রদানটি যোগ করুন',
                ),
              ],
            )
          else
            QardLedger(
              children: [
                for (final loan in given)
                  ListTile(
                    leading: const TintedIconSquare(
                      icon: Icons.north_east,
                      size: 44,
                    ),
                    title: Text(loan.ordinal),
                    subtitle: Text('ঋণ প্রদানের তারিখ: ${loan.date}'),
                    trailing: Text(
                      formatTaka(loan.amountTaka),
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: QardColors.emerald),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
