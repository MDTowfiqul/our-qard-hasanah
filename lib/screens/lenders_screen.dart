// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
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
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: lenders.length,
      itemBuilder: (context, i) {
        final person = lenders[i];
        return Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            title: Text(person.name),
            subtitle: Text(person.ordinalLabel),
            trailing: Text(
              person.totalTaka == null ? '—' : formatTaka(person.totalTaka!),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onTap: () => onOpenPerson(person),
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
      appBar: AppBar(
        backgroundColor: QardColors.teal,
        foregroundColor: Colors.white,
        title: Text(person.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _row('ঋণ প্রদানকারী', person.ordinalLabel),
                  _row('নাম', person.name),
                  _row('পিতা/স্বামীর নাম', person.fatherOrHusbandName),
                  _row('মোবাইল নম্বর', person.phone),
                  _row('সাক্ষীর নাম', person.witnessName),
                  _row('সাক্ষীর মোবাইল নম্বর', person.witnessPhone),
                  _row('বর্তমান ঠিকানা', person.presentAddress),
                  _row('স্থায়ী ঠিকানা', person.permanentAddress),
                  _row(
                    'মোট ঋণের আদান প্রদান',
                    person.totalTaka == null
                        ? '—'
                        : formatTaka(person.totalTaka!),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ঋণ প্রদান ইতিহাস',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              if (onSaveLoan != null)
                ElevatedButton.icon(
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
          const SizedBox(height: 8),
          if (given.isEmpty)
            const Card(
              child: ListTile(title: Text('কোনো ঋণ প্রদান নেই')),
            ),
          for (final loan in given)
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(loan.ordinal),
                subtitle: Text(
                  '${formatTaka(loan.amountTaka)}\n'
                  'ঋণ প্রদানের তারিখ: ${loan.date}',
                ),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('$label: ${value.isEmpty ? '—' : value}'),
    );
  }
}
