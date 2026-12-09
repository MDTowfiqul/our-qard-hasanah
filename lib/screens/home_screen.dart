// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Home: hero outstanding total, summary tiles, overdue list, and a
/// link to the principles. Totals here are display sums of loans,
/// labelled as such — they are not the stored per-person totals.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
    this.onOpenPrinciples,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;
  final VoidCallback? onOpenPrinciples;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    var givenOut = 0;
    var toGetBack = 0;
    var repaid = 0;
    var yellow = 0;
    var red = 0;
    for (final loan in loans) {
      if (loan.kind == 'lend') givenOut += loan.amountTaka;
      if (loan.kind == 'borrow') {
        if (loan.isRepaid) {
          repaid += loan.amountTaka;
        } else {
          toGetBack += loan.amountTaka;
        }
      }
    }
    final overdue = <Person>[];
    for (final person in persons.where((p) => p.isBorrower)) {
      final cards = CardCalculator.cardsFor(person.id, loans, today);
      yellow += cards.yellow;
      red += cards.red;
      if (cards.yellow > 0 || cards.red > 0) overdue.add(person);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        QardHeroCard(
          label: 'মোট পাওনা',
          value: formatTaka(toGetBack),
          sublabel: overdue.isEmpty
              ? 'কোনো বকেয়া ঋণ নেই'
              : '${overdue.length} জনের বকেয়া আছে',
          icon: Icons.account_balance_wallet_outlined,
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          children: [
            Expanded(
              child: QardStatTile(label: 'মোট প্রদান', value: formatTaka(givenOut)),
            ),
            const SizedBox(width: QardSpacing.item),
            Expanded(
              child: QardStatTile(label: 'মোট পরিশোধ', value: formatTaka(repaid)),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          children: [
            Expanded(
              child: QardStatTile(
                label: 'বকেয়া',
                value: '${overdue.length} জন',
                color: overdue.isEmpty ? null : QardColors.warning,
              ),
            ),
            const SizedBox(width: QardSpacing.item),
            Expanded(
              child: QardStatTile(
                label: 'কার্ড',
                value: 'হলুদ $yellow  •  লাল $red',
                color: red > 0
                    ? QardColors.cardRed
                    : (yellow > 0 ? QardColors.cardYellow : null),
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('বকেয়া ঋণ'),
        if (overdue.isEmpty)
          QardLedger(
            children: [
              QardEmptyState(
                icon: Icons.check_circle_outline,
                message: 'কোনো বকেয়া ঋণ নেই',
                submessage: 'সব ঋণ সময়মতো পরিশোধ হয়েছে',
              ),
            ],
          )
        else
          QardLedger(
            children: [
              for (final person in overdue) _overdueTile(context, person, today),
            ],
          ),
        const SizedBox(height: QardSpacing.section),
        QardLedger(
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('আমাদের মূলনীতি'),
              subtitle: const Text('ঋণ প্রদান ও গ্রহণের নিয়মাবলী'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenPrinciples,
            ),
          ],
        ),
        // Bottom padding so the floating nav never covers content.
        const SizedBox(height: 96),
      ],
    );
  }

  Widget _overdueTile(BuildContext context, Person person, DateTime today) {
    final cards = CardCalculator.cardsFor(person.id, loans, today);
    return ListTile(
      leading: PersonAvatar(person.name),
      title: Text(person.name),
      subtitle: Text(person.ordinalLabel),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CardBadges(cards: cards),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => onOpenPerson(person),
    );
  }
}
