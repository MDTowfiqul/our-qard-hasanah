// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../i18n.dart';
import '../models.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Home (HisabBoi dashboard): greeting + name in bold serif, a 2×2
/// stat-card grid, an emerald overview card, then the overdue list
/// and the principles link. Totals are display sums of loans —
/// মোট পরিশোধ is computed from repaid borrow-loans, never hardcoded.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
    this.memberName = 'Towfiqul',
    this.onOpenPrinciples,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;
  final String memberName;
  final VoidCallback? onOpenPrinciples;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final stats = homeStats(persons, loans, today);
    final overdue = <Person>[
      for (final person in persons.where((p) => p.isBorrower))
        if (CardCalculator.cardsFor(person.id, loans, today).red > 0 ||
            CardCalculator.cardsFor(person.id, loans, today).yellow > 0)
          person,
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          greetingFor(today),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface.withAlpha(166),
                fontSize: 14,
              ),
        ),
        Text(
          memberName,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontSize: 28),
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QardStatCard(
                label: t('Total given', 'মোট প্রদান'),
                value: formatTaka(stats.givenOut),
                icon: Icons.north_east,
                caption: t('Loans given by members', 'সদস্যদের দেওয়া ঋণ'),
              ),
            ),
            const SizedBox(width: QardSpacing.item),
            Expanded(
              child: QardStatCard(
                label: t('Total repaid', 'মোট পরিশোধ'),
                value: formatTaka(stats.repaid),
                icon: Icons.undo,
                caption: t('Money received back', 'ফেরত পাওয়া টাকা'),
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QardStatCard(
                label: t('Outstanding', 'বাকি আছে'),
                value: formatTaka(stats.outstanding),
                icon: Icons.account_balance_wallet_outlined,
                caption: t('Still to receive', 'এখনো পাওনা'),
                color: stats.outstanding > 0 ? QardColors.warning : null,
              ),
            ),
            const SizedBox(width: QardSpacing.item),
            Expanded(
              child: QardStatCard(
                label: t('Overdue', 'মেয়াদ পেরিয়েছে'),
                value: peopleCount(stats.overduePeople),
                icon: Icons.schedule,
                caption: t(
                  'Yellow ${stats.yellowCards}  •  Red ${stats.redCards}',
                  'হলুদ ${stats.yellowCards}  •  লাল ${stats.redCards}',
                ),
                color: stats.redCards > 0
                    ? QardColors.cardRed
                    : (stats.yellowCards > 0
                        ? QardColors.cardYellow
                        : null),
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        QardOverviewCard(
          label: t('Overview — total outstanding', 'সারসংক্ষেপ — মোট পাওনা'),
          value: formatTaka(stats.outstanding),
          sublabel: overdue.isEmpty
              ? t('No overdue loans', 'কোনো বকেয়া ঋণ নেই')
              : t(
                  '${peopleCount(overdue.length)} overdue  •  '
                      'Yellow cards ${stats.yellowCards}, red cards ${stats.redCards}',
                  '${overdue.length} জনের বকেয়া আছে  •  '
                      'হলুদ কার্ড ${stats.yellowCards}, লাল কার্ড ${stats.redCards}',
                ),
        ),
        const SizedBox(height: QardSpacing.section),
        QardSectionHeader(t('Overdue loans', 'বকেয়া ঋণ')),
        if (overdue.isEmpty)
          QardLedger(
            children: [
              QardEmptyState(
                icon: Icons.check_circle_outline,
                message: t('No overdue loans', 'কোনো বকেয়া ঋণ নেই'),
                submessage: t(
                  'Every loan was repaid on time',
                  'সব ঋণ সময়মতো পরিশোধ হয়েছে',
                ),
              ),
            ],
          )
        else
          QardLedger(
            children: [
              for (final person in overdue)
                _overdueTile(context, person, today),
            ],
          ),
        const SizedBox(height: QardSpacing.section),
        QardLedger(
          children: [
            ListTile(
              leading: const TintedIconSquare(
                  icon: Icons.menu_book_outlined, size: 44),
              title: Text(t('Our Principles', 'আমাদের মূলনীতি')),
              subtitle: Text(
                t(
                  'Rules for giving and taking loans',
                  'ঋণ প্রদান ও গ্রহণের নিয়মাবলী',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: onOpenPrinciples,
            ),
          ],
        ),
        // Bottom padding so the nav bar never covers content.
        const SizedBox(height: 96),
      ],
    );
  }

  Widget _overdueTile(BuildContext context, Person person, DateTime today) {
    final cards = CardCalculator.cardsFor(person.id, loans, today);
    final due = loans
        .where((l) =>
            l.personId == person.id && l.kind == 'borrow' && !l.isRepaid)
        .fold<int>(0, (s, l) => s + l.amountTaka);
    return ListTile(
      leading: PersonAvatar(person.name),
      title: Text(person.name),
      subtitle: Text(person.ordinalLabel),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatTaka(due),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: QardColors.danger,
                    ),
              ),
              const SizedBox(height: 2),
              CardBadges(cards: cards),
            ],
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => onOpenPerson(person),
    );
  }
}
