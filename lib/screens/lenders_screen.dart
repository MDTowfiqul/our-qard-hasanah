// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';
import 'loan_form.dart';

/// Lenders list: the 4 members. No Status filter — Notion lenders
/// have no Status column.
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
    final scheme = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: lenders.length,
      itemBuilder: (context, i) {
        final person = lenders[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: PersonAvatar(person.name),
              title: Text(person.name),
              subtitle: Text(person.ordinalLabel),
              trailing: Text(
                person.totalTaka == null
                    ? '—'
                    : formatTaka(person.totalTaka!),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: scheme.onSurface,
                    ),
              ),
              onTap: () => onOpenPerson(person),
            ),
          ),
        );
      },
    );
  }
}

/// Lender detail: profile + given history (amount + given date only,
/// per Notion's 3-column lender table — no promised/actual dates).
class LenderDetailScreen extends StatelessWidget {
  const LenderDetailScreen({
    super.key,
    required this.person,
    required this.loans,
    this.onSaveLoan,
  });

  final Person person;
  final List<Loan> loans;
  final void Function(Loan)? onSaveLoan;

  @override
  Widget build(BuildContext context) {
    final given = loans
        .where((l) => l.personId == person.id && l.kind == 'lend')
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(person.name)),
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
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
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
                  ProfileRow(label: 'ঋণ প্রদানকারী', value: person.ordinalLabel),
                  ProfileRow(label: 'নাম', value: person.name),
                  ProfileRow(
                      label: 'পিতা/স্বামীর নাম',
                      value: person.fatherOrHusbandName),
                  ProfileRow(label: 'মোবাইল নম্বর', value: person.phone),
                  ProfileRow(label: 'সাক্ষীর নাম', value: person.witnessName),
                  ProfileRow(
                      label: 'সাক্ষীর মোবাইল নম্বর', value: person.witnessPhone),
                  ProfileRow(label: 'বর্তমান ঠিকানা', value: person.presentAddress),
                  ProfileRow(label: 'স্থায়ী ঠিকানা', value: person.permanentAddress),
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
          const SizedBox(height: QardSpacing.section),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ঋণ প্রদান ইতিহাস',
                style: Theme.of(context).textTheme.titleLarge,
              ),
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
                  icon: const Icon(Icons.add),
                  label: const Text('ঋণ প্রদান যোগ করুন'),
                ),
            ],
          ),
          const SizedBox(height: QardSpacing.item),
          if (given.isEmpty)
            const QardEmptyState(
              icon: Icons.volunteer_activism_outlined,
              message: 'কোনো ঋণ প্রদান নেই',
              submessage: 'প্রথম প্রদানটি যোগ করুন',
            )
          else
            QardLedger(
              children: [
                for (final loan in given)
                  ListTile(
                    leading: PersonAvatar(person.name),
                    title: Text(loan.ordinal),
                    subtitle: Text(
                      '${formatTaka(loan.amountTaka)}\n'
                      'ঋণ প্রদানের তারিখ: ${loan.date}',
                    ),
                    isThreeLine: true,
                  ),
              ],
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
