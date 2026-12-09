// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';

/// Borrowers list: search by name/ordinal + Status filter chips.
/// Status is shown as `অবস্থা: <status>` (one Text widget) so the
/// filter chip labels stay the only bare `Done` / `In progress` /
/// `Not started` texts on the screen.
class BorrowersScreen extends StatefulWidget {
  const BorrowersScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;

  @override
  State<BorrowersScreen> createState() => _BorrowersScreenState();
}

class _BorrowersScreenState extends State<BorrowersScreen> {
  String _query = '';
  String _filter = 'All';

  static const _filters = ['All', 'Done', 'In progress', 'Not started'];

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final borrowers =
        widget.persons.where((p) => p.isBorrower).toList(growable: false);
    final shown = borrowers.where((p) {
      if (_filter != 'All' && p.status != _filter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.ordinalLabel.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'নাম খুঁজুন',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in _filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: shown.length,
            itemBuilder: (context, i) {
              final person = shown[i];
              final cards =
                  CardCalculator.cardsFor(person.id, widget.loans, today);
              final badge = [
                if (cards.red > 0) 'লাল কার্ড: ${cards.red}',
                if (cards.yellow > 0) 'হলুদ কার্ড: ${cards.yellow}',
              ].join('  •  ');
              return Card(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  title: Text(person.name),
                  subtitle: Text(
                    '${person.ordinalLabel}  •  অবস্থা: ${person.status}'
                    '${badge.isEmpty ? '' : '  •  $badge'}',
                  ),
                  trailing: Text(
                    person.totalTaka == null
                        ? '—'
                        : formatTaka(person.totalTaka!),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onTap: () => widget.onOpenPerson(person),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
