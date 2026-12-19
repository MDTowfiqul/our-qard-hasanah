// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// লেনদেনের ইতিহাস: chronological list (newest first) of events
/// derived from loans via [HistoryEvent.fromLoan]. When the
/// workspace carries imported pre-app titles ([historyTitles],
/// v1.0.2) they follow under 'আগের লেনদেন'; a brand-new workspace
/// has none, so its History is empty. Rows are HisabBoi
/// transaction rows inside one white card per section.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.persons,
    required this.loans,
    this.historyTitles = const [],
  });

  final List<Person> persons;
  final List<Loan> loans;
  final List<String> historyTitles;

  @override
  Widget build(BuildContext context) {
    final byId = {for (final p in persons) p.id: p};
    final events = <HistoryEvent>[];
    for (final loan in loans) {
      final person = byId[loan.personId];
      if (person != null) events.add(HistoryEvent.fromLoan(loan, person));
    }
    events.sort((a, b) => b.date.compareTo(a.date));
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        QardScreenHeader(
          title: t('History', 'ইতিহাস'),
          subtitle: t(
            '${events.length} transactions',
            '${bnDigits(events.length)}টি লেনদেন',
          ),
        ),
        const SizedBox(height: QardSpacing.item),
        QardSectionHeader(t('Transaction history', 'লেনদেনের ইতিহাস')),
        if (events.isEmpty)
          QardLedger(
            children: [
              QardEmptyState(
                icon: Icons.history_outlined,
                message: t('No transactions yet', 'এখনো কোনো লেনদেন নেই'),
              ),
            ],
          )
        else
          QardLedger(
            children: [
              for (final event in events)
                ListTile(
                  leading: TintedIconSquare(
                    icon: event.kind == 'repaid'
                        ? Icons.undo
                        : Icons.north_east,
                    color: event.kind == 'repaid'
                        ? QardColors.emerald
                        : QardColors.warning,
                    size: 44,
                  ),
                  title: Text(event.title),
                  subtitle: Text(event.date),
                  trailing: Text(
                    formatTaka(event.amountTaka),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: event.kind == 'repaid'
                              ? QardColors.emerald
                              : scheme.onSurface,
                        ),
                  ),
                ),
            ],
          ),
        if (historyTitles.isNotEmpty) ...[
          const SizedBox(height: QardSpacing.section),
          QardSectionHeader(t('Earlier transactions', 'আগের লেনদেন')),
          QardLedger(
            children: [
              for (final title in historyTitles)
                ListTile(
                  leading: const TintedIconSquare(
                      icon: Icons.history_outlined, size: 44),
                  title: Text(title),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
