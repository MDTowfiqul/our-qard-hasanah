// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';
import '../theme.dart';
import 'loan_form.dart';

/// Borrower detail: full profile, loan history, card status, and the
/// total-mismatch flag. The stored total is shown as recorded and is
/// never changed here, even when it differs from the sum of the loans.
class BorrowerDetailScreen extends StatelessWidget {
  const BorrowerDetailScreen({
    super.key,
    required this.person,
    required this.loans,
    required this.onSaveLoan,
    required this.onDeleteLoan,
    this.canDelete = true,
  });

  final Person person;
  final List<Loan> loans;
  final void Function(Loan) onSaveLoan;
  final void Function(Loan) onDeleteLoan;
  /// False for non-admin members (Task 22): the delete button is
  /// hidden. Local-only mode (no workspace) defaults to true.
  final bool canDelete;

  @override
  Widget build(BuildContext context) {
    final myLoans = loans
        .where((l) => l.personId == person.id && l.kind == 'borrow')
        .toList();
    final cards = CardCalculator.cardsFor(person.id, loans, DateTime.now());
    final mismatch = totalMismatch(person, loans);
    final loanSum = myLoans.fold<int>(0, (s, l) => s + l.amountTaka);
    final badge = [
      if (cards.red > 0) 'লাল কার্ড: ${cards.red} — ঋণ দেওয়া বন্ধ',
      if (cards.yellow > 0) 'হলুদ কার্ড: ${cards.yellow} — বড় ঋণ বন্ধ',
    ].join('  •  ');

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
                  _row('ঋণ গ্রহণকারী', person.ordinalLabel),
                  _row('নাম', person.name),
                  _row('অবস্থা', person.status),
                  _row('মোবাইল নম্বর', person.phone),
                  _row('পিতা/স্বামীর নাম', person.fatherOrHusbandName),
                  _row('খরচের খাত', person.expenseCategory),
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
                  if (badge.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(badge,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
            ),
          ),
          if (mismatch != null)
            Card(
              color: const Color(0xFFFEF3C7),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'মোট মিলছে না: সংরক্ষিত '
                  '${formatTaka(person.totalTaka!)}, '
                  'ঋণের যোগফল ${formatTaka(loanSum)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ঋণ ইতিহাস',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final saved = await showLoanDialog(
                    context,
                    person.id,
                    null,
                    ordinal: loanOrdinal(myLoans.length + 1),
                  );
                  if (saved != null) onSaveLoan(saved);
                },
                icon: const Icon(Icons.add),
                label: const Text('ঋণ যোগ করুন'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (myLoans.isEmpty)
            const Card(
              child: ListTile(title: Text('কোনো ঋণ নেই')),
            ),
          for (final loan in myLoans) _loanCard(context, loan),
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

  Widget _loanCard(BuildContext context, Loan loan) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: loan.isRepaid
            ? const CircleAvatar(
                backgroundColor: QardColors.tickGreen,
                child: Icon(Icons.check, color: Colors.white),
              )
            : const CircleAvatar(
                backgroundColor: QardColors.mint,
                child: Icon(Icons.schedule, color: QardColors.teal),
              ),
        title: Text(loan.ordinal),
        subtitle: Text(
          '${formatTaka(loan.amountTaka)}\n'
          'ঋণ গ্রহণের তারিখ: ${loan.date}\n'
          'ঋণ পরিশোধের ওয়াদা বন্ধ তারিখ: ${loan.promisedDate ?? '—'}\n'
          'ঋণ পরিশোধের তারিখ: ${loan.actualRepaymentDate ?? '—'}'
          '${loan.note.isEmpty ? '' : '\nমন্তব্য: ${loan.note}'}',
        ),
        isThreeLine: true,
        trailing: canDelete
            ? IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => onDeleteLoan(loan),
              )
            : null,
        onTap: () async {
          final saved = await showLoanDialog(context, person.id, loan);
          if (saved != null) onSaveLoan(saved);
        },
      ),
    );
  }
}
