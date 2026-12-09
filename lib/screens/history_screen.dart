// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';
import '../seed.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// লেনদেনের ইতিহাস: chronological list (newest first) of events
/// derived from loans via [HistoryEvent.fromLoan], followed by the
/// recorded Notion history titles under 'আগের লেনদেন'.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({
    super.key,
    required this.persons,
    required this.loans,
  });

  final List<Person> persons;
  final List<Loan> loans;

  @override
  Widget build(BuildContext context) {
    final byId = {for (final p in persons) p.id: p};
    final events = <HistoryEvent>[];
    for (final loan in loans) {
      final person = byId[loan.personId];
      if (person != null) events.add(HistoryEvent.fromLoan(loan, person));
    }
    events.sort((a, b) => b.date.compareTo(a.date));
    final oldTitles = seedHistoryTitles();

    // One virtualized list: header + events + header + old titles.
    // itemCount: 1 header + events + 1 header + old titles.
    final itemCount = 1 + events.length + 1 + oldTitles.length;
    final scheme = Theme.of(context).colorScheme;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: itemCount,
      itemBuilder: (context, i) {
        if (i == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: QardSectionHeader('লেনদেনের ইতিহাস'),
          );
        }
        final eventIndex = i - 1;
        if (eventIndex < events.length) {
          final event = events[eventIndex];
          final repaid = event.kind == 'repaid';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (repaid ? QardColors.tickGreen : scheme.primary)
                        .withAlpha(38),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    repaid ? Icons.undo : Icons.north_east,
                    color:
                        repaid ? QardColors.tickGreen : scheme.primary,
                  ),
                ),
                title: Text(event.title),
                subtitle: Text(event.date),
                trailing: Text(
                  formatTaka(event.amountTaka),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.onSurface,
                      ),
                ),
              ),
            ),
          );
        }
        final afterEvents = eventIndex - events.length;
        if (afterEvents == 0) {
          return const Padding(
            padding: EdgeInsets.only(top: 16, bottom: 8),
            child: QardSectionHeader('আগের লেনদেন'),
          );
        }
        final title = oldTitles[afterEvents - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.history_outlined),
              title: Text(title),
            ),
          ),
        );
      },
    );
  }
}
