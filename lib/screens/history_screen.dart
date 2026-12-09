// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';
import '../seed.dart';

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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'লেনদেনের ইতিহাস',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (events.isEmpty)
          const Card(
            child: ListTile(title: Text('কোনো লেনদেন নেই')),
          ),
        for (final event in events)
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              title: Text(event.title),
              subtitle: Text(
                '${event.date}  •  ${formatTaka(event.amountTaka)}',
              ),
            ),
          ),
        const SizedBox(height: 16),
        const Text(
          'আগের লেনদেন',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final title in seedHistoryTitles())
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(title: Text(title)),
          ),
      ],
    );
  }
}
