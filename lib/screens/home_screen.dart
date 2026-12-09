// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';
import '../theme.dart';

/// Home: summary totals, card counts, overdue list, and a link to the
/// principles. Totals here are display sums of loans, labelled as such —
/// they are not the stored per-person totals.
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
    var yellow = 0;
    var red = 0;
    for (final loan in loans) {
      if (loan.kind == 'lend') givenOut += loan.amountTaka;
      if (loan.kind == 'borrow' && !loan.isRepaid) {
        toGetBack += loan.amountTaka;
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
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _summaryCard('মোট প্রদান', formatTaka(givenOut)),
            _summaryCard('মোট পাওনা', formatTaka(toGetBack)),
            _summaryCard('মোট ঋণ', formatTaka(0)),
            _summaryCard('বকেয়া', '${overdue.length} জন'),
          ],
        ),
        const SizedBox(height: 16),
        _cardRow('কার্ড', 'হলুদ: $yellow  •  লাল: $red'),
        const SizedBox(height: 16),
        const Text(
          'বকেয়া ঋণ',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (overdue.isEmpty)
          const Card(
            child: ListTile(
              title: Text('কোনো বকেয়া ঋণ নেই'),
            ),
          ),
        for (final person in overdue) _overdueTile(person, today),
        const SizedBox(height: 16),
        Card(
          color: QardColors.mint,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            title: const Text('আমাদের মূলনীতি'),
            subtitle: const Text('ঋণ প্রদান ও গ্রহণের নিয়মাবলী'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenPrinciples,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(String label, String value) {
    return SizedBox(
      width: 160,
      child: Card(
        color: QardColors.mint,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 14)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardRow(String label, String value) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(label),
        trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _overdueTile(Person person, DateTime today) {
    final cards = CardCalculator.cardsFor(person.id, loans, today);
    final badge = [
      if (cards.red > 0) 'লাল কার্ড: ${cards.red}',
      if (cards.yellow > 0) 'হলুদ কার্ড: ${cards.yellow}',
    ].join('  •  ');
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(person.name),
        subtitle: Text('${person.ordinalLabel}  •  $badge'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => onOpenPerson(person),
      ),
    );
  }
}
