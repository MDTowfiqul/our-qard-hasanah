// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';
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
                      '${person.ordinalLabel}  •  অবস্থা: ${person.status}',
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
              CardBadges(cards: cards),
            ],
          ),
          const SizedBox(height: QardSpacing.item),
          if (cards.red > 0 || cards.yellow > 0)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (cards.red > 0
                        ? QardColors.cardRed
                        : QardColors.cardYellow)
                    .withAlpha(26),
                borderRadius: BorderRadius.circular(QardRadii.card),
                border: Border.all(
                  color: (cards.red > 0
                          ? QardColors.cardRed
                          : QardColors.cardYellow)
                      .withAlpha(102),
                ),
              ),
              child: Text(
                cards.red > 0
                    ? 'লাল কার্ড: ${cards.red} — ঋণ দেওয়া বন্ধ'
                    : 'হলুদ কার্ড: ${cards.yellow} — বড় ঋণ বন্ধ',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          if (cards.red > 0 || cards.yellow > 0)
            const SizedBox(height: QardSpacing.item),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileRow(label: 'ঋণ গ্রহণকারী', value: person.ordinalLabel),
                  ProfileRow(label: 'নাম', value: person.name),
                  ProfileRow(label: 'অবস্থা', value: person.status),
                  ProfileRow(label: 'মোবাইল নম্বর', value: person.phone),
                  ProfileRow(
                      label: 'পিতা/স্বামীর নাম',
                      value: person.fatherOrHusbandName),
                  ProfileRow(label: 'খরচের খাত', value: person.expenseCategory),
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
          if (mismatch != null) ...[
            const SizedBox(height: QardSpacing.item),
            MismatchBanner(
              text: 'মোট মিলছে না: সংরক্ষিত '
                  '${formatTaka(person.totalTaka!)}, '
                  'ঋণের যোগফল ${formatTaka(loanSum)}',
            ),
          ],
          const SizedBox(height: QardSpacing.section),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ঋণ ইতিহাস',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              FilledButton.icon(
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
          const SizedBox(height: QardSpacing.item),
          if (myLoans.isEmpty)
            const QardEmptyState(
              icon: Icons.receipt_long_outlined,
              message: 'কোনো ঋণ নেই',
              submessage: 'প্রথম ঋণটি যোগ করুন',
            )
          else
            QardLedger(
              children: [
                for (final loan in myLoans) _loanTile(context, loan),
              ],
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _loanTile(BuildContext context, Loan loan) {
    final scheme = Theme.of(context).colorScheme;
    final lines = <String>[
      formatTaka(loan.amountTaka),
      'ঋণ গ্রহণের তারিখ: ${loan.date}',
      'ঋণ পরিশোধের ওয়াদা বন্ধ তারিখ: ${loan.promisedDate ?? '—'}',
      'ঋণ পরিশোধের তারিখ: ${loan.actualRepaymentDate ?? '—'}',
      if (loan.note.isNotEmpty) 'মন্তব্য: ${loan.note}',
    ];
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: (loan.isRepaid ? QardColors.tickGreen : scheme.primary)
              .withAlpha(38),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          loan.isRepaid ? Icons.check : Icons.schedule,
          color: loan.isRepaid ? QardColors.tickGreen : scheme.primary,
        ),
      ),
      title: Text(loan.ordinal),
      subtitle: Text(lines.join('\n')),
      isThreeLine: true,
      trailing: canDelete
          ? IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => onDeleteLoan(loan),
            )
          : null,
      onTap: () async {
        final saved = await showLoanDialog(context, person.id, loan);
        if (saved != null) onSaveLoan(saved);
      },
    );
  }
}
