// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../i18n.dart';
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
    this.onAddLender,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;
  final VoidCallback? onAddLender;

  @override
  Widget build(BuildContext context) {
    final lenders = persons.where((p) => p.isLender).toList(growable: false);
    final summary = lenderSummary(persons, loans);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        QardScreenHeader(
          title: t('Lenders', 'ঋণদাতা'),
          subtitle: t(
            '${lenders.length} management members',
            '${bnDigits(lenders.length)} জন সদস্য',
          ),
          actionLabel: t('Add', 'যোগ করুন'),
          onAction: onAddLender,
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QardSummaryCard(
                label: t('Total given', 'মোট প্রদান'),
                value: formatTaka(summary.givenOut),
                icon: Icons.north_east,
                color: QardColors.emerald,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: t('Members', 'সদস্য'),
                value: peopleCount(summary.memberCount),
                icon: Icons.group_outlined,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: t('Loans', 'ঋণের সংখ্যা'),
                value: t('${summary.loanCount} times', '${bnDigits(summary.loanCount)} বার'),
                icon: Icons.receipt_long_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        QardLedger(
          children: [
            if (lenders.isEmpty)
              QardEmptyState(
                icon: Icons.handshake_outlined,
                message: t('No lenders yet', 'এখনো কোনো ঋণদাতা নেই'),
                submessage: t('Add the first lender', 'প্রথম ঋণদাতা যোগ করুন'),
              ),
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
              tooltip: t('Edit', 'সম্পাদনা'),
              onPressed: () async {
                final saved = await showBorrowerDialog(
                  context,
                  person,
                  isAdmin: isAdmin,
                  forLender: true,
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
                    label: t('Lender', 'ঋণদাতা'),
                    value: person.ordinalLabel,
                  ),
                  ProfileRow(label: t('Name', 'নাম'), value: person.name),
                  if (isAdmin) ...[
                    ProfileRow(
                      label: t('Father / husband name', 'পিতা/স্বামীর নাম'),
                      value: person.fatherOrHusbandName,
                    ),
                    ProfileRow(
                      label: t('Mobile number', 'মোবাইল নম্বর'),
                      value: person.phone,
                    ),
                    ProfileRow(
                      label: t('Witness name', 'সাক্ষীর নাম'),
                      value: person.witnessName,
                    ),
                    ProfileRow(
                      label: t('Witness mobile', 'সাক্ষীর মোবাইল নম্বর'),
                      value: person.witnessPhone,
                    ),
                    ProfileRow(
                      label: t('Present address', 'বর্তমান ঠিকানা'),
                      value: person.presentAddress,
                    ),
                    ProfileRow(
                      label: t('Permanent address', 'স্থায়ী ঠিকানা'),
                      value: person.permanentAddress,
                    ),
                  ],
                  ProfileRow(
                    label: t('Total loan transactions', 'মোট লেনদেন'),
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
              QardSectionHeader(t('Lending history', 'ঋণ প্রদানের ইতিহাস')),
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
                  label: Text(t('Add', 'যোগ করুন')),
                ),
            ],
          ),
          const SizedBox(height: QardSpacing.tight),
          if (given.isEmpty)
            QardLedger(
              children: [
                QardEmptyState(
                  icon: Icons.volunteer_activism_outlined,
                  message: t('No loans given yet', 'এখনো কোনো ঋণ দেওয়া হয়নি'),
                  submessage: t('Add the first one', 'প্রথম ঋণটি যোগ করুন'),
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
                    subtitle: Text('${t('Date given', 'ঋণ প্রদানের তারিখ')}: ${loan.date}'),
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
